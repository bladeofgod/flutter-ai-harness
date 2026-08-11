#!/usr/bin/env bash
set -euo pipefail

TOOL_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
ROOT="$(
  ruby -e 'print File.expand_path(ARGV.fetch(0))' "${REPOSITORY_ROOT:-$TOOL_ROOT}"
)"
fail=0
targets=()

trusted_path_roots() {
  printf '%s\0' "$ROOT"
  if [[ -n "${EVIDENCE_OUTPUT_ROOT:-}" ]]; then
    printf '%s\0' "$EVIDENCE_OUTPUT_ROOT"
  fi
  if [[ -n "${RUNNER_TEMP:-}" ]]; then
    printf '%s\0' "$RUNNER_TEMP"
  fi
}

validate_evidence_file() {
  local file="$1"
  local roots=()
  while IFS= read -r -d '' root; do
    roots+=("$root")
  done < <(trusted_path_roots)
  ruby "$TOOL_ROOT/scripts/quality/validate-evidence-path.rb" \
    file "$file" "${roots[@]}"
}

requires_gate_evidence() {
  local file="$1"
  local absolute relative slug review
  absolute="$(ruby -e 'print File.expand_path(ARGV.fetch(0))' "$file")"
  if [[ "$absolute" != "$ROOT/docs/reviews/test-evidence/"*.log ]]; then
    return 1
  fi
  relative="${absolute#"$ROOT/docs/reviews/test-evidence/"}"
  slug="${relative%.log}"
  if [[ ! "$slug" =~ ^[a-z0-9]+(-[a-z0-9]+)*$ ]]; then
    return 1
  fi
  if [[ -f "$ROOT/docs/tasks/$slug.md" ]]; then
    return 0
  fi
  review="$ROOT/docs/reviews/execute-$slug.md"
  if [[ "$slug" != route-reviews-by-work-kind && -f "$review" ]] &&
    rg -q '^reviewFormat: routed-v1$' "$review"; then
    return 0
  fi
  return 1
}

collect_targets() {
  local directory="$1"
  local kind="$2"
  local unsafe=''
  while IFS= read -r -d '' entity; do
    unsafe="$entity"
    echo "错误：Evidence 目录包含符号链接或特殊节点：$entity" >&2
    fail=1
  done < <(find "$directory" \( -type l -o \( ! -type d ! -type f \) \) -print0)
  if [[ -n "$unsafe" ]]; then
    return
  fi
  if [[ "$kind" == logs ]]; then
    while IFS= read -r -d '' file; do
      targets+=("$file")
    done < <(find "$directory" -type f -name '*.log' -print0)
  else
    while IFS= read -r -d '' file; do
      targets+=("$file")
    done < <(find "$directory" -type f -print0)
  fi
}

if [[ "$#" -gt 0 ]]; then
  targets=("$@")
elif [[ -d "$ROOT/docs/reviews/test-evidence" ]]; then
  collect_targets "$ROOT/docs/reviews/test-evidence" logs
elif [[ -e "$ROOT/docs/reviews/test-evidence" || -L "$ROOT/docs/reviews/test-evidence" ]]; then
  echo "错误：Evidence 目录必须是普通非符号链接目录。" >&2
  fail=1
fi

if [[ "$#" -eq 0 && -d "$ROOT/docs/app-operator" ]]; then
  collect_targets "$ROOT/docs/app-operator" all
elif [[ "$#" -eq 0 && ( -e "$ROOT/docs/app-operator" || -L "$ROOT/docs/app-operator" ) ]]; then
  echo "错误：App Operator 目录必须是普通非符号链接目录。" >&2
  fail=1
fi

if [[ "$#" -eq 0 && -f "$ROOT/.github/workflows/ci.yml" ]]; then
  if ! ruby "$TOOL_ROOT/scripts/quality/validate-evidence-workflow.rb" \
    "$ROOT/.github/workflows/ci.yml" >/dev/null; then
    echo "错误：CI 测试证据 Artifact 策略无效。" >&2
    fail=1
  fi
fi

if [[ "${#targets[@]}" -eq 0 ]]; then
  if [[ "$fail" -ne 0 ]]; then
    exit 1
  fi
  echo "[evidence-lint] 当前没有测试证据日志，跳过。"
  exit 0
fi

for file in "${targets[@]}"; do
  if ! validate_evidence_file "$file" >/dev/null 2>&1; then
    echo "错误：Evidence 必须是可信根内的普通非符号链接文件：$file" >&2
    fail=1
    continue
  fi
  evidence_mode=''
  if rg -q '^Evidence format: bounded-v1$' "$file"; then
    validation_error=''
    if ! evidence_mode="$(
      ruby "$TOOL_ROOT/scripts/quality/validate-bounded-evidence.rb" --print-mode "$file" 2>&1
    )"; then
      validation_error="$evidence_mode"
      echo "错误：有界测试证据结构或上限无效：$file：$validation_error" >&2
      fail=1
    fi
  fi
  if requires_gate_evidence "$file" && [[ "$evidence_mode" != gate ]]; then
    echo "错误：新任务 Evidence 必须使用 bounded-v1 Gate 模式：$file" >&2
    fail=1
  fi

  users_pattern='/Use''rs/[^/[:space:]]+'
  home_pattern='/ho''me/[^/[:space:]]+'
  windows_pattern='[A-Za-z]:\\Use''rs\\[^\\[:space:]]+'
  path_hits="$(rg -n "(${users_pattern}|${home_pattern}|${windows_pattern})" "$file" || true)"
  if [[ -n "$path_hits" ]]; then
    echo "错误：测试证据包含未脱敏的用户目录：$file" >&2
    fail=1
  fi

  xcode_destination_hits="$(rg -n '^[[:space:]]*\{[^}]*platform:[^}]*(id:[^<,}]|name:[^<,}])' "$file" || true)"
  if [[ -n "$xcode_destination_hits" ]]; then
    echo "错误：测试证据包含未脱敏的 Xcode 设备标识：$file" >&2
    fail=1
  fi

  temporary_path_hits="$(rg -n '/var/folders/[^[:space:]]+' "$file" || true)"
  if [[ -n "$temporary_path_hits" ]]; then
    echo "错误：测试证据包含未脱敏的本机临时路径：$file" >&2
    fail=1
  fi

  secret_hits="$(rg -n -i '(authorization[[:space:]]*:[[:space:]]*bearer[[:space:]]+[^<[:space:]]|(?:access[_-]?token|refresh[_-]?token|api[_-]?key|password|secret|token)[[:space:]]*[:=][[:space:]]*[^<[:space:],;]|BEGIN [^-]*PRIVATE KEY|gh[pousr]_[A-Za-z0-9_]{20,}|AKIA[0-9A-Z]{16}|xox[baprs]-[A-Za-z0-9-]{10,}|sk-[A-Za-z0-9]{20,})' "$file" || true)"
  if [[ -n "$secret_hits" ]]; then
    echo "错误：测试证据包含未脱敏的凭据形态：$file" >&2
    fail=1
  fi
done

if [[ "$fail" -ne 0 ]]; then
  exit 1
fi

echo "[evidence-lint] 测试证据脱敏检查通过。"
