#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
append=0
artifact=''
artifact_record=''
gate=''
gate_seen=0
output_update=''
output_snapshot=''
raw_output=''
sanitized_output=''
record=''
sanitized_command=''
versions_raw=''
versions_sanitized=''
summary_body=''
snapshot_fd_open=0

cleanup() {
  local temporary
  for temporary in \
    "$raw_output" \
    "$sanitized_output" \
    "$record" \
    "$sanitized_command" \
    "$versions_raw" \
    "$versions_sanitized" \
    "$summary_body" \
    "$artifact_record" \
    "$output_update" \
    "$output_snapshot"; do
    if [[ -n "$temporary" ]]; then
      rm -f -- "$temporary"
    fi
  done
  if [[ "$snapshot_fd_open" -eq 1 ]]; then
    exec 9<&-
  fi
}
trap cleanup EXIT

trusted_path_roots() {
  printf '%s\0' "$ROOT"
  if [[ -n "${EVIDENCE_OUTPUT_ROOT:-}" ]]; then
    printf '%s\0' "$EVIDENCE_OUTPUT_ROOT"
  fi
  if [[ -n "${RUNNER_TEMP:-}" ]]; then
    printf '%s\0' "$RUNNER_TEMP"
  fi
}

validate_evidence_path() {
  local mode="$1"
  local path="$2"
  local roots=()
  while IFS= read -r -d '' root; do
    roots+=("$root")
  done < <(trusted_path_roots)
  ruby "$ROOT/scripts/quality/validate-evidence-path.rb" \
    "$mode" "$path" "${roots[@]}"
}

while [[ "${1:-}" == --* ]]; do
  case "$1" in
    --append)
      if [[ "$append" -eq 1 ]]; then
        echo "错误：--append 不得重复。" >&2
        exit 64
      fi
      append=1
      shift
      ;;
    --artifact)
      [[ "$#" -ge 2 ]] || { echo "错误：--artifact 缺少路径。" >&2; exit 64; }
      artifact="$2"
      shift 2
      ;;
    --gate)
      if [[ "$gate_seen" -eq 1 ]]; then
        echo "错误：--gate 不得重复。" >&2
        exit 64
      fi
      [[ "$#" -ge 2 ]] || { echo "错误：--gate 缺少 Gate ID。" >&2; exit 64; }
      gate="$2"
      gate_seen=1
      shift 2
      ;;
    *)
      break
      ;;
  esac
done

if [[ "$#" -lt 3 ]]; then
  echo "Usage: $0 [--append | --gate <gate-id>] [--artifact <path>] <output.log> -- <command> [args...]" >&2
  exit 64
fi

if [[ "$gate_seen" -eq 1 ]]; then
  if [[ ! "$gate" =~ ^[a-z0-9]+(-[a-z0-9]+)*$ ]]; then
    echo "错误：Gate ID 必须是 canonical lowercase kebab-case。" >&2
    exit 64
  fi
  if [[ "$append" -eq 1 ]]; then
    echo "错误：--gate 与 --append 不能同时使用。" >&2
    exit 64
  fi
fi

output="$1"
shift
if [[ "$1" != "--" ]]; then
  echo "错误：证据输出路径后必须使用 -- 分隔命令。" >&2
  exit 64
fi
shift

if [[ "$#" -eq 0 ]]; then
  echo "错误：缺少需要执行的命令。" >&2
  exit 64
fi

output_absolute="$(ruby -e 'print File.expand_path(ARGV.fetch(0))' "$output")"
if [[ "$gate_seen" -eq 1 && "$output_absolute" == "$ROOT/"* ]]; then
  output_relative="${output_absolute#"$ROOT/"}"
  if [[ ! "$output_relative" =~ ^docs/reviews/test-evidence/[a-z0-9]+(-[a-z0-9]+)*\.log$ ]]; then
    echo "错误：仓库内 Gate Evidence 必须写入 canonical 任务证据路径。" >&2
    exit 64
  fi
fi
if [[ -n "$artifact" ]]; then
  artifact_absolute="$(ruby -e 'print File.expand_path(ARGV.fetch(0))' "$artifact")"
  if [[ "$output_absolute" == "$artifact_absolute" ]]; then
    echo "错误：Evidence 摘要与 Artifact 不得使用同一路径。" >&2
    exit 64
  fi
fi

if ! validate_evidence_path creatable-file "$output"; then
  echo "错误：Evidence 输出路径必须位于可信根内，且路径组件不得是符号链接或特殊节点。" >&2
  exit 64
fi
if [[ -n "$artifact" ]] && ! validate_evidence_path creatable-file "$artifact"; then
  echo "错误：Evidence Artifact 路径必须位于可信根内，且路径组件不得是符号链接或特殊节点。" >&2
  exit 64
fi
mkdir -p "$(dirname "$output")"
if [[ -n "$artifact" ]]; then
  mkdir -p "$(dirname "$artifact")"
fi
if ! validate_evidence_path file-or-missing "$output"; then
  echo "错误：Evidence 输出路径必须位于可信根内，且路径组件不得是符号链接或特殊节点。" >&2
  exit 64
fi
if [[ -n "$artifact" ]] && ! validate_evidence_path file-or-missing "$artifact"; then
  echo "错误：Evidence Artifact 路径必须位于可信根内，且路径组件不得是符号链接或特殊节点。" >&2
  exit 64
fi
if [[ "$gate_seen" -eq 1 ]]; then
  output_snapshot="$(mktemp "$(dirname "$output")/.evidence-snapshot.XXXXXX")"
  if [[ -f "$output" ]]; then
    cp -- "$output" "$output_snapshot"
    if ! validate_evidence_path file "$output_snapshot"; then
      echo "错误：Gate Evidence 执行前快照必须是可信根内的普通文件。" >&2
      exit 64
    fi
    evidence_mode="$(
      ruby "$ROOT/scripts/quality/validate-bounded-evidence.rb" --print-mode "$output_snapshot"
    )"
    if [[ "$evidence_mode" != gate ]]; then
      echo "错误：--gate 不得就地转换 legacy bounded Evidence。" >&2
      exit 64
    fi
  fi
  exec 9< "$output_snapshot"
  snapshot_fd_open=1
  rm -f -- "$output_snapshot"
  output_snapshot=''
elif [[ "$append" -eq 1 && -f "$output" ]]; then
  evidence_mode="$(
    ruby "$ROOT/scripts/quality/validate-bounded-evidence.rb" --print-mode "$output"
  )"
  if [[ "$evidence_mode" == gate ]]; then
    echo "错误：--append 不得追加到 Gate Evidence。" >&2
    exit 64
  fi
fi

raw_output="$(mktemp "${TMPDIR:-/tmp}/flutter-ai-harness-evidence-output.XXXXXX")"
sanitized_output="$(mktemp "${TMPDIR:-/tmp}/flutter-ai-harness-evidence-sanitized-output.XXXXXX")"
record="$(mktemp "${TMPDIR:-/tmp}/flutter-ai-harness-evidence-record.XXXXXX")"
sanitized_command="$(mktemp "${TMPDIR:-/tmp}/flutter-ai-harness-evidence-command.XXXXXX")"
versions_raw="$(mktemp "${TMPDIR:-/tmp}/flutter-ai-harness-evidence-versions.XXXXXX")"
versions_sanitized="$(mktemp "${TMPDIR:-/tmp}/flutter-ai-harness-evidence-versions-sanitized.XXXXXX")"
summary_body="$(mktemp "${TMPDIR:-/tmp}/flutter-ai-harness-evidence-summary.XXXXXX")"

set +e
"$@" > "$raw_output" 2>&1
status=$?
set -e

EVIDENCE_REPO_ROOT="$ROOT" \
  bash "$ROOT/scripts/dart-tool.sh" run tool/redact_evidence.dart \
  --command "$sanitized_command" "$@"
EVIDENCE_REPO_ROOT="$ROOT" \
  bash "$ROOT/scripts/dart-tool.sh" run tool/redact_evidence.dart \
  "$raw_output" "$sanitized_output"

{
  bash --version | sed -n '1p'
  command -v make >/dev/null 2>&1 && make --version | sed -n '1p'
  command -v dart >/dev/null 2>&1 && dart --version 2>&1
  command -v flutter >/dev/null 2>&1 && flutter --version 2>&1 | sed -n '1p'
  command -v java >/dev/null 2>&1 && java -version 2>&1 | sed -n '1p'
  command -v xcodebuild >/dev/null 2>&1 && xcodebuild -version
} > "$versions_raw"
EVIDENCE_REPO_ROOT="$ROOT" \
  bash "$ROOT/scripts/dart-tool.sh" run tool/redact_evidence.dart \
  "$versions_raw" "$versions_sanitized"
ruby "$ROOT/scripts/quality/summarize-evidence.rb" \
  "$sanitized_output" "$status" > "$summary_body"

{
  echo "Evidence format: bounded-v1"
  if [[ "$gate_seen" -eq 1 ]]; then
    echo "Gate: $gate"
    echo "Attempt: latest"
  fi
  echo
  echo "## Command"
  echo
  printf '```text\n'
  cat "$sanitized_command"
  printf '```\n\n'
  echo "## Tool Versions"
  echo
  printf '```text\n'
  cat "$versions_sanitized"
  printf '```\n\n'
  echo "## Result"
  echo
  echo "Exit code: $status"
  echo
  cat "$summary_body"
} > "$record"

if [[ "$gate_seen" -eq 1 ]]; then
  output_update="$(mktemp "$(dirname "$output")/.evidence-update.XXXXXX")"
  ruby "$ROOT/scripts/quality/update-gate-evidence.rb" \
    /dev/fd/9 "$record" "$output_update"
  bash "$ROOT/scripts/quality/evidence-lint.sh" "$output_update"
  validate_evidence_path file-or-missing "$output"
  mv -f -- "$output_update" "$output"
  output_update=''
  exec 9<&-
  snapshot_fd_open=0
elif [[ "$append" -eq 1 && -f "$output" ]]; then
  validate_evidence_path file "$output"
  printf '\n' >> "$output"
  cat "$record" >> "$output"
else
  validate_evidence_path file-or-missing "$output"
  cp "$record" "$output"
fi

if [[ -n "$artifact" ]]; then
  validate_evidence_path file-or-missing "$artifact"
  artifact_record="$(mktemp "${TMPDIR:-/tmp}/flutter-ai-harness-evidence-artifact.XXXXXX")"
  {
    echo "Evidence artifact format: redacted-full-v1"
    echo
    echo "## Command"
    echo
    printf '```text\n'
    cat "$sanitized_command"
    printf '```\n\n'
    echo "Exit code: $status"
    echo
    echo "## Output"
    echo
    printf '```text\n'
    cat "$sanitized_output"
    printf '\n```\n'
  } > "$artifact_record"
  if [[ ( "$append" -eq 1 || "$gate_seen" -eq 1 ) && -f "$artifact" ]]; then
    printf '\n' >> "$artifact"
    cat "$artifact_record" >> "$artifact"
  else
    cp "$artifact_record" "$artifact"
  fi
  rm -f -- "$artifact_record"
  artifact_record=''
  bash "$ROOT/scripts/quality/evidence-lint.sh" "$artifact"
fi

bash "$ROOT/scripts/quality/evidence-lint.sh" "$output"
exit "$status"
