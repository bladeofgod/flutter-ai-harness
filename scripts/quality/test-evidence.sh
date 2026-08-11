#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
FIXTURE_ROOT="$(mktemp -d "${TMPDIR:-/tmp}/flutter-ai-harness-evidence-test.XXXXXX")"
export EVIDENCE_OUTPUT_ROOT="$FIXTURE_ROOT"
cleanup() {
  rm -r -- "$FIXTURE_ROOT"
}
trap cleanup EXIT

evidence="$FIXTURE_ROOT/evidence.log"
artifact="$FIXTURE_ROOT/full.log"
private_unix="/Use""rs/alice/project"
private_windows='C:\Use''rs\bob\project'
multiline_argument=$'line-one   \nline-two\r\tend'
xcode_device='{ platform:iOS, arch:arm64, id:fixture-device-id, name:Fixture iPhone, error:iOS is not installed. }'
xcode_mac='{ platform:macOS, arch:arm64, id:fixture-host-id, name:Fixture Mac }'
result_bundle='/var/folders/fixture/session/T/ResultBundle.xcresult'
bash "$ROOT/scripts/quality/capture-evidence.sh" --artifact "$artifact" "$evidence" -- \
  bash -c 'printf "%s\n" "path=$1" "windows=$2" "Authorization: Bearer fixture-bearer" "token=fixture-token" "api_key=fixture-api-key" "ghp_12345678901234567890" "-----BEGIN PRIVATE KEY-----" "fixture-private-key" "-----END PRIVATE KEY-----" "$3" "$4" "$5" "kept-output"' \
  fixture "$private_unix" "$private_windows" "$xcode_device" "$xcode_mac" \
  "$result_bundle" 'value   ' "$multiline_argument"

rg -q 'kept-output' "$evidence"
rg -q '<home>/project' "$evidence"
rg -q 'token=<redacted>' "$evidence"
rg -q 'Authorization: Bearer <redacted>' "$evidence"
rg -q '<redacted-private-key>' "$evidence"
rg -q 'id:<redacted-device-id>' "$evidence"
rg -q 'name:<redacted-device-name>' "$evidence"
rg -q '<temporary-path>' "$evidence"
rg -Fq "'value   '" "$evidence"
rg -Fq "\$'line-one   \\nline-two\\r\\tend'" "$evidence"
if rg -q 'alice|bob|fixture-bearer|fixture-token|fixture-api-key|fixture-private-key|ghp_|fixture-device-id|fixture-host-id|Fixture iPhone|Fixture Mac|/var/folders/' "$evidence"; then
  echo "错误：证据采集器未脱敏 Fixture。" >&2
  exit 1
fi
rg -q '^Evidence format: bounded-v1$' "$evidence"
rg -q '^Evidence artifact format: redacted-full-v1$' "$artifact"
rg -q 'kept-output' "$artifact"
rg -q '^Output SHA-256: [0-9a-f]{64}$' "$evidence"
rg -q '^Original output bytes: [0-9]+$' "$evidence"
rg -q '^Original output lines: [0-9]+$' "$evidence"
rg -q '^Truncated: no$' "$evidence"

bash "$ROOT/scripts/quality/capture-evidence.sh" --append "$evidence" -- \
  bash -c 'printf "progress   \rcomplete   \nsecond-command\n"'
if [[ "$(rg -c '^## Command$' "$evidence")" -ne 2 ]]; then
  echo "错误：证据追加模式未保留两条命令。" >&2
  exit 1
fi
if ! rg -q '^progress$' "$evidence" || ! rg -q '^complete$' "$evidence" ||
  LC_ALL=C rg -U $'\r|[ \t]+$' "$evidence" >/dev/null; then
  echo "错误：证据采集器未规范化终端回车或行尾空格。" >&2
  exit 1
fi

capture_status=0
capture_gate_attempt() {
  local target="$1"
  local gate_id="$2"
  local counter="$3"
  local marker="$4"
  local exit_status="$5"
  set +e
  bash "$ROOT/scripts/quality/capture-evidence.sh" --gate "$gate_id" "$target" -- \
    bash -c '
      count=0
      if [[ -f "$1" ]]; then count="$(< "$1")"; fi
      printf "%s\n" "$((count + 1))" > "$1"
      printf "%s\n" "$2"
      exit "$3"
    ' fixture "$counter" "$marker" "$exit_status"
  capture_status=$?
  set -e
}

expect_invalid_evidence() {
  local target="$1"
  local label="$2"
  if bash "$ROOT/scripts/quality/evidence-lint.sh" "$target" >/dev/null 2>&1; then
    echo "错误：evidence lint 未拒绝 $label。" >&2
    exit 1
  fi
}

replace_first() {
  ruby -e '
    source, target, before, after = ARGV
    content = File.binread(source)
    abort "missing mutation source" unless content.sub!(before, after)
    File.binwrite(target, content)
  ' "$1" "$2" "$3" "$4"
}

gate_success="$FIXTURE_ROOT/gate-success.log"
gate_success_count="$FIXTURE_ROOT/gate-success.count"
capture_gate_attempt "$gate_success" unit-test "$gate_success_count" success-one 0
[[ "$capture_status" -eq 0 ]]
capture_gate_attempt "$gate_success" unit-test "$gate_success_count" success-two 0
[[ "$capture_status" -eq 0 ]]
[[ "$(< "$gate_success_count")" -eq 2 ]]
[[ "$(rg -c '^Gate: unit-test$' "$gate_success")" -eq 1 ]]
rg -q '^Attempt: latest$' "$gate_success"
rg -q 'success-two' "$gate_success"
if rg -q 'success-one' "$gate_success"; then
  echo "错误：成功后成功未替换同 Gate 的旧 latest。" >&2
  exit 1
fi

metadata_output="$FIXTURE_ROOT/gate-metadata-output.log"
metadata_output_count="$FIXTURE_ROOT/gate-metadata-output.count"
capture_gate_attempt "$metadata_output" metadata-output "$metadata_output_count" \
  $'Gate: command-output\nAttempt: command-output\nExit code: 91' 0
[[ "$capture_status" -eq 0 ]]
capture_gate_attempt "$metadata_output" metadata-output "$metadata_output_count" \
  $'Gate: latest-output\nAttempt: latest-output\nExit code: 92' 0
[[ "$capture_status" -eq 0 ]]
[[ "$(< "$metadata_output_count")" -eq 2 ]]
rg -q '^Gate: metadata-output$' "$metadata_output"
rg -q '^Attempt: latest$' "$metadata_output"
rg -q '^Gate: latest-output$' "$metadata_output"
rg -q '^Attempt: latest-output$' "$metadata_output"
rg -q '^Exit code: 92$' "$metadata_output"

legacy_metadata_output="$FIXTURE_ROOT/legacy-metadata-output.log"
bash "$ROOT/scripts/quality/capture-evidence.sh" "$legacy_metadata_output" -- \
  bash -c 'printf "%s\n" "Gate: command-output" "Attempt: command-output"'
bash "$ROOT/scripts/quality/evidence-lint.sh" "$legacy_metadata_output"
bash "$ROOT/scripts/quality/capture-evidence.sh" --append "$legacy_metadata_output" -- \
  bash -c 'printf "%s\n" "legacy-append-after-metadata-output"'
[[ "$(rg -c '^## Command$' "$legacy_metadata_output")" -eq 2 ]]
rg -q '^legacy-append-after-metadata-output$' "$legacy_metadata_output"

legacy_gate_conversion_count="$FIXTURE_ROOT/legacy-gate-conversion.count"
if bash "$ROOT/scripts/quality/capture-evidence.sh" --gate convert-legacy \
  "$legacy_metadata_output" -- \
  bash -c 'printf "executed\n" > "$1"' fixture "$legacy_gate_conversion_count"; then
  echo "错误：--gate 接受了命令输出含 Gate metadata 的 legacy Evidence。" >&2
  exit 1
fi
if [[ -e "$legacy_gate_conversion_count" ]]; then
  echo "错误：legacy Evidence 转 Gate 的非法命令仍被执行。" >&2
  exit 1
fi

new_task_root="$FIXTURE_ROOT/new-task-repository"
mkdir -p \
  "$new_task_root/docs/tasks" \
  "$new_task_root/docs/reviews/test-evidence"
printf '%s\n' \
  '---' \
  'executor: task-executor' \
  'platforms: []' \
  'workKinds: [harness]' \
  'blockedBy: []' \
  '---' \
  '# New task' \
  > "$new_task_root/docs/tasks/new-task.md"
cp "$legacy_metadata_output" \
  "$new_task_root/docs/reviews/test-evidence/new-task.log"
if REPOSITORY_ROOT="$new_task_root" \
  bash "$ROOT/scripts/quality/evidence-lint.sh" >/dev/null 2>&1; then
  echo "错误：evidence lint 接受了新任务的 legacy Evidence。" >&2
  exit 1
fi
cp "$gate_success" "$new_task_root/docs/reviews/test-evidence/new-task.log"
REPOSITORY_ROOT="$new_task_root" \
  bash "$ROOT/scripts/quality/evidence-lint.sh" >/dev/null

gate_failure_success="$FIXTURE_ROOT/gate-failure-success.log"
gate_failure_success_count="$FIXTURE_ROOT/gate-failure-success.count"
capture_gate_attempt "$gate_failure_success" analyze "$gate_failure_success_count" first-root 7
[[ "$capture_status" -eq 7 ]]
[[ "$(rg -c '^Attempt: latest$' "$gate_failure_success")" -eq 1 ]]
if rg -q '^Attempt: first-failure$' "$gate_failure_success"; then
  echo "错误：尚未被取代的首次失败不应提前标记 first-failure。" >&2
  exit 1
fi
capture_gate_attempt "$gate_failure_success" analyze "$gate_failure_success_count" repaired 0
[[ "$capture_status" -eq 0 ]]
[[ "$(< "$gate_failure_success_count")" -eq 2 ]]
[[ "$(rg -c '^Gate: analyze$' "$gate_failure_success")" -eq 2 ]]
[[ "$(rg -c '^Attempt: first-failure$' "$gate_failure_success")" -eq 1 ]]
[[ "$(rg -c '^Attempt: latest$' "$gate_failure_success")" -eq 1 ]]
rg -q 'first-root' "$gate_failure_success"
rg -q 'repaired' "$gate_failure_success"

shadowed_update="$FIXTURE_ROOT/shadowed-update.log"
shadowed_update_count="$FIXTURE_ROOT/shadowed-update.count"
capture_gate_attempt "$shadowed_update" shadowed-result \
  "$shadowed_update_count" shadowed-root 7
[[ "$capture_status" -eq 7 ]]
replace_first "$shadowed_update" "$shadowed_update" \
  $'\n## Tool Versions\n' \
  $'\n## Result\n\nExit code: 0\n\n## Tool Versions\n'
bash "$ROOT/scripts/quality/evidence-lint.sh" "$shadowed_update"
capture_gate_attempt "$shadowed_update" shadowed-result \
  "$shadowed_update_count" shadowed-repaired 0
[[ "$capture_status" -eq 0 ]]
[[ "$(rg -c '^Attempt: first-failure$' "$shadowed_update")" -eq 1 ]]
rg -q 'shadowed-root' "$shadowed_update"
rg -q 'shadowed-repaired' "$shadowed_update"

snapshot_update="$FIXTURE_ROOT/snapshot-update.log"
snapshot_update_count="$FIXTURE_ROOT/snapshot-update.count"
capture_gate_attempt "$snapshot_update" frozen-input \
  "$snapshot_update_count" snapshot-root 9
[[ "$capture_status" -eq 9 ]]
bash "$ROOT/scripts/quality/capture-evidence.sh" --gate frozen-input \
  "$snapshot_update" -- bash -c '
    printf "%s%s\n" "command-time " "rewrite" > "$1"
    printf "snapshot-repaired\n"
  ' fixture "$snapshot_update"
[[ "$(rg -c '^Attempt: first-failure$' "$snapshot_update")" -eq 1 ]]
rg -q 'snapshot-root' "$snapshot_update"
rg -q 'snapshot-repaired' "$snapshot_update"
if rg -q 'command-time rewrite' "$snapshot_update"; then
  echo "错误：命令期 live Evidence 改写进入了冻结更新结果。" >&2
  exit 1
fi

hidden_snapshot_update="$FIXTURE_ROOT/hidden-snapshot-update.log"
hidden_snapshot_count="$FIXTURE_ROOT/hidden-snapshot-update.count"
hidden_temp_seen="$FIXTURE_ROOT/hidden-temp-seen"
capture_gate_attempt "$hidden_snapshot_update" hidden-snapshot \
  "$hidden_snapshot_count" hidden-snapshot-root 11
[[ "$capture_status" -eq 11 ]]
bash "$ROOT/scripts/quality/capture-evidence.sh" --gate hidden-snapshot \
  "$hidden_snapshot_update" -- bash -c '
    directory="${1%/*}"
    for candidate in \
      "$directory"/.evidence-snapshot.* \
      "$directory"/.evidence-update.*; do
      if [[ -e "$candidate" ]]; then
        printf "seen\n" > "$2"
      fi
    done
    printf "hidden-snapshot-repaired\n"
  ' fixture "$hidden_snapshot_update" "$hidden_temp_seen"
[[ "$(rg -c '^Attempt: first-failure$' "$hidden_snapshot_update")" -eq 1 ]]
rg -q 'hidden-snapshot-root' "$hidden_snapshot_update"
rg -q 'hidden-snapshot-repaired' "$hidden_snapshot_update"
if [[ -e "$hidden_temp_seen" ]]; then
  echo "错误：目标命令可改写路径可见的 Evidence 临时文件。" >&2
  exit 1
fi

result_shadow="$FIXTURE_ROOT/result-shadow.log"
cp "$gate_failure_success" "$result_shadow"
replace_first "$result_shadow" "$result_shadow" \
  $'\n## Tool Versions\n' \
  $'\nExit code: 7\n\n## Tool Versions\n'
replace_first "$result_shadow" "$result_shadow" \
  $'\n## Result\n\nExit code: 7\n' \
  $'\n## Result\n\nExit code: 0\n'
expect_invalid_evidence "$result_shadow" \
  'Result 前 metadata 遮蔽零退出 first-failure'

gate_three_attempts="$FIXTURE_ROOT/gate-three-attempts.log"
gate_three_attempts_count="$FIXTURE_ROOT/gate-three-attempts.count"
capture_gate_attempt "$gate_three_attempts" harness-test "$gate_three_attempts_count" original-failure 3
[[ "$capture_status" -eq 3 ]]
capture_gate_attempt "$gate_three_attempts" harness-test "$gate_three_attempts_count" intermediate-failure 4
[[ "$capture_status" -eq 4 ]]
capture_gate_attempt "$gate_three_attempts" harness-test "$gate_three_attempts_count" final-success 0
[[ "$capture_status" -eq 0 ]]
[[ "$(< "$gate_three_attempts_count")" -eq 3 ]]
[[ "$(rg -c '^Gate: harness-test$' "$gate_three_attempts")" -eq 2 ]]
rg -q 'original-failure' "$gate_three_attempts"
rg -q 'final-success' "$gate_three_attempts"
if rg -q 'intermediate-failure' "$gate_three_attempts"; then
  echo "错误：中间失败不应保留在 Gate 摘要。" >&2
  exit 1
fi

gate_success_failure="$FIXTURE_ROOT/gate-success-failure.log"
gate_success_failure_count="$FIXTURE_ROOT/gate-success-failure.count"
capture_gate_attempt "$gate_success_failure" lint "$gate_success_failure_count" initial-success 0
[[ "$capture_status" -eq 0 ]]
capture_gate_attempt "$gate_success_failure" lint "$gate_success_failure_count" later-failure 8
[[ "$capture_status" -eq 8 ]]
[[ "$(rg -c '^Gate: lint$' "$gate_success_failure")" -eq 1 ]]
rg -q '^Attempt: latest$' "$gate_success_failure"
rg -q 'later-failure' "$gate_success_failure"
capture_gate_attempt "$gate_success_failure" lint "$gate_success_failure_count" recovered 0
[[ "$capture_status" -eq 0 ]]
[[ "$(< "$gate_success_failure_count")" -eq 3 ]]
[[ "$(rg -c '^Gate: lint$' "$gate_success_failure")" -eq 2 ]]
rg -q 'later-failure' "$gate_success_failure"
rg -q 'recovered' "$gate_success_failure"

two_gates="$FIXTURE_ROOT/two-gates.log"
two_gates_count="$FIXTURE_ROOT/two-gates.count"
capture_gate_attempt "$two_gates" alpha "$two_gates_count" alpha-one 0
[[ "$capture_status" -eq 0 ]]
capture_gate_attempt "$two_gates" beta "$two_gates_count" beta-one 0
[[ "$capture_status" -eq 0 ]]
beta_before="$(ruby -e '
  records = File.binread(ARGV.fetch(0)).split(/(?=^Evidence format: bounded-v1$)/)
  print records.find { |record| record.match?(/^Gate: beta$/) }
' "$two_gates")"
capture_gate_attempt "$two_gates" alpha "$two_gates_count" alpha-two 0
[[ "$capture_status" -eq 0 ]]
[[ "$(< "$two_gates_count")" -eq 3 ]]
alpha_line="$(rg -n '^Gate: alpha$' "$two_gates" | head -n 1 | cut -d: -f1)"
beta_line="$(rg -n '^Gate: beta$' "$two_gates" | head -n 1 | cut -d: -f1)"
[[ "$alpha_line" -lt "$beta_line" ]]
beta_after="$(ruby -e '
  records = File.binread(ARGV.fetch(0)).split(/(?=^Evidence format: bounded-v1$)/)
  print records.find { |record| record.match?(/^Gate: beta$/) }
' "$two_gates")"
[[ "$beta_before" == "$beta_after" ]]

gate_artifact="$FIXTURE_ROOT/gate-artifact.log"
gate_artifact_summary="$FIXTURE_ROOT/gate-artifact-summary.log"
set +e
bash "$ROOT/scripts/quality/capture-evidence.sh" --gate artifact-test \
  --artifact "$gate_artifact" "$gate_artifact_summary" -- \
  bash -c 'echo artifact-failure; exit 6'
artifact_failure_status=$?
set -e
[[ "$artifact_failure_status" -eq 6 ]]
bash "$ROOT/scripts/quality/capture-evidence.sh" --gate artifact-test \
  --artifact "$gate_artifact" "$gate_artifact_summary" -- \
  bash -c 'echo artifact-success'
[[ "$(rg -c '^Evidence artifact format: redacted-full-v1$' "$gate_artifact")" -eq 2 ]]
rg -q 'artifact-failure' "$gate_artifact"
rg -q 'artifact-success' "$gate_artifact"

for invalid_gate in '' Bad '-leading' 'trailing-' 'two--hyphens' 'under_score'; do
  side_effect="$FIXTURE_ROOT/invalid-${invalid_gate//[^a-zA-Z0-9]/x}.ran"
  set +e
  bash "$ROOT/scripts/quality/capture-evidence.sh" --gate "$invalid_gate" \
    "$FIXTURE_ROOT/invalid-gate.log" -- bash -c 'touch "$1"' fixture "$side_effect" \
    >/dev/null 2>&1
  usage_status=$?
  set -e
  if [[ "$usage_status" -ne 64 || -e "$side_effect" ]]; then
    echo "错误：非法 Gate ID 未在命令执行前以 usage error 失败：$invalid_gate" >&2
    exit 1
  fi
done

set +e
bash "$ROOT/scripts/quality/capture-evidence.sh" --gate >/dev/null 2>&1
missing_gate_status=$?
set -e
[[ "$missing_gate_status" -eq 64 ]]

side_effect="$FIXTURE_ROOT/duplicate-gate.ran"
set +e
bash "$ROOT/scripts/quality/capture-evidence.sh" --gate valid --gate duplicate \
  "$FIXTURE_ROOT/duplicate-gate.log" -- bash -c 'touch "$1"' fixture "$side_effect" \
  >/dev/null 2>&1
duplicate_gate_status=$?
set -e
[[ "$duplicate_gate_status" -eq 64 && ! -e "$side_effect" ]]

side_effect="$FIXTURE_ROOT/gate-append-conflict.ran"
set +e
bash "$ROOT/scripts/quality/capture-evidence.sh" --append --gate valid \
  "$FIXTURE_ROOT/gate-append-conflict.log" -- bash -c 'touch "$1"' fixture "$side_effect" \
  >/dev/null 2>&1
gate_append_status=$?
set -e
[[ "$gate_append_status" -eq 64 && ! -e "$side_effect" ]]

side_effect="$FIXTURE_ROOT/legacy-conversion.ran"
set +e
bash "$ROOT/scripts/quality/capture-evidence.sh" --gate valid "$evidence" -- \
  bash -c 'touch "$1"' fixture "$side_effect" >/dev/null 2>&1
legacy_conversion_status=$?
set -e
[[ "$legacy_conversion_status" -eq 64 && ! -e "$side_effect" ]]

side_effect="$FIXTURE_ROOT/gate-append.ran"
set +e
bash "$ROOT/scripts/quality/capture-evidence.sh" --append "$gate_success" -- \
  bash -c 'touch "$1"' fixture "$side_effect" >/dev/null 2>&1
gate_append_existing_status=$?
set -e
[[ "$gate_append_existing_status" -eq 64 && ! -e "$side_effect" ]]

canonical_side_effect="$FIXTURE_ROOT/noncanonical-gate.ran"
set +e
bash "$ROOT/scripts/quality/capture-evidence.sh" --gate valid \
  "$ROOT/noncanonical-gate-evidence.log" -- \
  bash -c 'touch "$1"' fixture "$canonical_side_effect" >/dev/null 2>&1
noncanonical_gate_status=$?
set -e
[[ "$noncanonical_gate_status" -eq 64 && ! -e "$canonical_side_effect" ]]
[[ ! -e "$ROOT/noncanonical-gate-evidence.log" ]]

path_side_effect="$FIXTURE_ROOT/unsafe-path.ran"
printf '%s\n' 'existing target' > "$FIXTURE_ROOT/symlink-target.log"
ln -s symlink-target.log "$FIXTURE_ROOT/symlink-output.log"
set +e
bash "$ROOT/scripts/quality/capture-evidence.sh" --gate valid \
  "$FIXTURE_ROOT/symlink-output.log" -- \
  bash -c 'touch "$1"' fixture "$path_side_effect" >/dev/null 2>&1
symlink_output_status=$?
set -e
[[ "$symlink_output_status" -eq 64 && ! -e "$path_side_effect" ]]

mkdir -p "$FIXTURE_ROOT/real-parent"
ln -s real-parent "$FIXTURE_ROOT/linked-parent"
set +e
bash "$ROOT/scripts/quality/capture-evidence.sh" --gate valid \
  "$FIXTURE_ROOT/linked-parent/evidence.log" -- \
  bash -c 'touch "$1"' fixture "$path_side_effect" >/dev/null 2>&1
symlink_parent_status=$?
set -e
[[ "$symlink_parent_status" -eq 64 && ! -e "$path_side_effect" ]]

ln -s symlink-target.log "$FIXTURE_ROOT/symlink-artifact.log"
set +e
bash "$ROOT/scripts/quality/capture-evidence.sh" --gate valid \
  --artifact "$FIXTURE_ROOT/symlink-artifact.log" \
  "$FIXTURE_ROOT/safe-summary.log" -- \
  bash -c 'touch "$1"' fixture "$path_side_effect" >/dev/null 2>&1
symlink_artifact_status=$?
set -e
[[ "$symlink_artifact_status" -eq 64 && ! -e "$path_side_effect" ]]

mkfifo "$FIXTURE_ROOT/fifo-output.log"
set +e
bash "$ROOT/scripts/quality/capture-evidence.sh" --gate valid \
  "$FIXTURE_ROOT/fifo-output.log" -- \
  bash -c 'touch "$1"' fixture "$path_side_effect" >/dev/null 2>&1
fifo_output_status=$?
set -e
[[ "$fifo_output_status" -eq 64 && ! -e "$path_side_effect" ]]
rm -f -- "$FIXTURE_ROOT/fifo-output.log"

mutation="$FIXTURE_ROOT/mutation.log"
replace_first "$gate_failure_success" "$mutation" 'Attempt: first-failure' 'Attempt: latest'
expect_invalid_evidence "$mutation" '重复 latest'
replace_first "$gate_failure_success" "$mutation" 'Attempt: latest' 'Attempt: first-failure'
expect_invalid_evidence "$mutation" '多个 first-failure'
replace_first "$gate_failure_success" "$mutation" 'Exit code: 7' 'Exit code: 0'
expect_invalid_evidence "$mutation" '零退出 first-failure'
replace_first "$gate_success" "$mutation" 'Attempt: latest' 'Attempt: retry'
expect_invalid_evidence "$mutation" '未知 Attempt'
replace_first "$gate_success" "$mutation" 'Gate: unit-test' 'Gate: Unit_Test'
expect_invalid_evidence "$mutation" '非法 Gate ID'
replace_first "$gate_success" "$mutation" 'Gate: unit-test' 'Gate:unit-test'
expect_invalid_evidence "$mutation" '缺少分隔空格的 Gate metadata'
ruby -e '
  content = File.binread(ARGV.fetch(0))
  content.sub!(/^Gate: unit-test$/, "Gate: unit-test\nGate: duplicate")
  File.binwrite(ARGV.fetch(1), content)
' "$gate_success" "$mutation"
expect_invalid_evidence "$mutation" '重复 Gate metadata'

mixed="$FIXTURE_ROOT/mixed-evidence.log"
cp "$gate_success" "$mixed"
printf '\n' >> "$mixed"
cat "$evidence" >> "$mixed"
expect_invalid_evidence "$mixed" 'legacy/Gate 混用'

ruby -e '
  records = File.binread(ARGV.fetch(0)).split(/(?=^Evidence format: bounded-v1$)/).reject { |r| r.strip.empty? }
  File.binwrite(ARGV.fetch(1), [records[0], records[1], records[0]].map(&:rstrip).join("\n\n") + "\n")
' "$two_gates" "$mutation"
expect_invalid_evidence "$mutation" '非连续重复 Gate'
ruby -e '
  records = File.binread(ARGV.fetch(0)).split(/(?=^Evidence format: bounded-v1$)/).reject { |r| r.strip.empty? }
  File.binwrite(ARGV.fetch(1), [records[0], records[1], records[1]].map(&:rstrip).join("\n\n") + "\n")
' "$gate_failure_success" "$mutation"
expect_invalid_evidence "$mutation" '超过两条 Gate 记录'
ruby -e '
  content = File.binread(ARGV.fetch(0))
  content.sub!("## Command", ("x" * 70_000) + "\n## Command")
  File.binwrite(ARGV.fetch(1), content)
' "$gate_success" "$mutation"
expect_invalid_evidence "$mutation" '超过单记录上限'
ruby -e 'File.binwrite(ARGV.fetch(1), File.binread(ARGV.fetch(0)) * 5_000)' \
  "$gate_success" "$mutation"
expect_invalid_evidence "$mutation" '超过整文件上限'

line_limit="$FIXTURE_ROOT/line-limit.log"
ruby -e '
  source, target = ARGV
  template = File.binread(source).sub(/\n*\z/, "\n")
  records = 8.times.map do |index|
    record = template.sub(/^Gate: [^\n]+$/, "Gate: boundary-#{index + 1}")
    target_lines = index == 7 ? 600 : 599
    padding = target_lines - record.lines.count
    abort "record is already over the boundary" if padding.negative?
    record.sub("## Tool Versions\n", "## Tool Versions\n#{"\n" * padding}")
  end
  content = records.join("\n")
  abort "unexpected file line boundary" unless content.lines.count == 4_800
  File.binwrite(target, content)
' "$gate_success" "$line_limit"
bash "$ROOT/scripts/quality/evidence-lint.sh" "$line_limit"
ruby -e '
  content = File.binread(ARGV.fetch(0))
  content.sub!("## Tool Versions\n", "## Tool Versions\n\n")
  abort "unexpected file line overflow" unless content.lines.count == 4_801
  File.binwrite(ARGV.fetch(1), content)
' "$line_limit" "$mutation"
expect_invalid_evidence "$mutation" '超过 4800 行整文件边界'
ruby -e '
  source, target = ARGV
  content = File.binread(source).split(/(?=^Evidence format: bounded-v1$)/).first
  padding = 601 - content.lines.count
  content.sub!("## Tool Versions\n", "## Tool Versions\n#{"\n" * padding}")
  abort "unexpected record line overflow" unless content.lines.count == 601
  File.binwrite(target, content)
' "$gate_success" "$mutation"
expect_invalid_evidence "$mutation" '超过 600 行单记录边界'

atomic_existing="$FIXTURE_ROOT/atomic-existing.log"
atomic_temp="$FIXTURE_ROOT/atomic-update.tmp"
bad_record="$FIXTURE_ROOT/bad-record.log"
cp "$gate_success" "$atomic_existing"
printf '%s\n' 'not a Gate record' > "$bad_record"
atomic_before="$(shasum -a 256 "$atomic_existing" | awk '{print $1}')"
if ruby "$ROOT/scripts/quality/update-gate-evidence.rb" \
  "$atomic_existing" "$bad_record" "$atomic_temp" >/dev/null 2>&1; then
  echo "错误：Gate Evidence 更新器接受了损坏的新记录。" >&2
  exit 1
fi
atomic_after="$(shasum -a 256 "$atomic_existing" | awk '{print $1}')"
[[ "$atomic_before" == "$atomic_after" ]]

if bash "$ROOT/scripts/quality/capture-evidence.sh" "$FIXTURE_ROOT/failure.log" -- \
  bash -c 'exit 7'; then
  echo "错误：证据采集器未透传失败退出码。" >&2
  exit 1
fi
rg -q 'Exit code: 7' "$FIXTURE_ROOT/failure.log"

huge="$FIXTURE_ROOT/huge.log"
huge_artifact="$FIXTURE_ROOT/huge-full.log"
bash "$ROOT/scripts/quality/capture-evidence.sh" --artifact "$huge_artifact" "$huge" -- \
  bash -c 'for index in $(seq 1 3000); do printf "progress-%04d\n" "$index"; done; echo "All tests passed"'
[[ "$(wc -c < "$huge" | tr -d '[:space:]')" -le 65536 ]]
[[ "$(wc -l < "$huge" | tr -d '[:space:]')" -le 600 ]]
rg -q '^Truncated: yes$' "$huge"
rg -q 'use the redacted CI artifact for full output' "$huge"
rg -q 'All tests passed' "$huge"
rg -q 'progress-3000' "$huge_artifact"

for position in head tail; do
  failure="$FIXTURE_ROOT/failure-$position.log"
  if [[ "$position" == head ]]; then
    command_body='echo "fatal: first-root-head"; for index in $(seq 1 400); do echo "noise-$index"; done; exit 9'
  else
    command_body='for index in $(seq 1 400); do echo "noise-$index"; done; echo "error: first-root-tail"; exit 9'
  fi
  if bash "$ROOT/scripts/quality/capture-evidence.sh" "$failure" -- bash -c "$command_body"; then
    echo "错误：巨大失败 Fixture 未透传退出码。" >&2
    exit 1
  fi
  rg -q "first-root-$position" "$failure"
  rg -q '^Selection: failure-root-context-v1$' "$failure"
done

cp "$huge" "$FIXTURE_ROOT/tampered.log"
sed -i.bak 's/^Summary output bytes: [0-9][0-9]*/Summary output bytes: 1/' \
  "$FIXTURE_ROOT/tampered.log"
rm -f -- "$FIXTURE_ROOT/tampered.log.bak"
if bash "$ROOT/scripts/quality/evidence-lint.sh" "$FIXTURE_ROOT/tampered.log" >/dev/null 2>&1; then
  echo "错误：evidence lint 未拒绝被篡改的 summary metadata。" >&2
  exit 1
fi

printf '%s\n' "${private_unix%/project}/raw" "${private_windows%\\project}\\raw" \
  'Authorization: Bearer not-redacted' 'password=not-redacted' \
  > "$FIXTURE_ROOT/unsafe.log"
if bash "$ROOT/scripts/quality/evidence-lint.sh" "$FIXTURE_ROOT/unsafe.log" >/dev/null 2>&1; then
  echo "错误：evidence lint 未拒绝原始路径和凭据。" >&2
  exit 1
fi

printf '%s\n' "$xcode_device" "$xcode_mac" "$result_bundle" \
  > "$FIXTURE_ROOT/unsafe-xcode.log"
if bash "$ROOT/scripts/quality/evidence-lint.sh" "$FIXTURE_ROOT/unsafe-xcode.log" >/dev/null 2>&1; then
  echo "错误：evidence lint 未拒绝 Xcode 设备标识和本机临时路径。" >&2
  exit 1
fi

operator_report="$FIXTURE_ROOT/docs/app-operator/runs/example/android.run.yaml"
mkdir -p "$(dirname "$operator_report")"
printf '%s\n' 'version: 1' 'token=not-redacted' > "$operator_report"
if REPOSITORY_ROOT="$FIXTURE_ROOT" \
  bash "$ROOT/scripts/quality/evidence-lint.sh" >/dev/null 2>&1; then
  echo "错误：evidence lint 未扫描 App Operator 产物。" >&2
  exit 1
fi

lint_repository="$FIXTURE_ROOT/lint-repository"
lint_evidence="$lint_repository/docs/reviews/test-evidence"
mkdir -p "$lint_evidence"
cp "$gate_success" "$lint_evidence/valid-target"
ln -s valid-target "$lint_evidence/linked.log"
if REPOSITORY_ROOT="$lint_repository" EVIDENCE_OUTPUT_ROOT="$lint_repository" \
  bash "$ROOT/scripts/quality/evidence-lint.sh" >/dev/null 2>&1; then
  echo "错误：evidence lint 未拒绝 Evidence 符号链接文件。" >&2
  exit 1
fi
rm -f -- "$lint_evidence/linked.log"
mkfifo "$lint_evidence/special.log"
if REPOSITORY_ROOT="$lint_repository" EVIDENCE_OUTPUT_ROOT="$lint_repository" \
  bash "$ROOT/scripts/quality/evidence-lint.sh" >/dev/null 2>&1; then
  echo "错误：evidence lint 未拒绝 Evidence 特殊节点。" >&2
  exit 1
fi
rm -f -- "$lint_evidence/special.log"
mv "$lint_evidence" "$lint_evidence.valid"
ln -s test-evidence.valid "$lint_evidence"
if REPOSITORY_ROOT="$lint_repository" EVIDENCE_OUTPUT_ROOT="$lint_repository" \
  bash "$ROOT/scripts/quality/evidence-lint.sh" >/dev/null 2>&1; then
  echo "错误：evidence lint 未拒绝 Evidence 符号链接目录。" >&2
  exit 1
fi
rm -f -- "$lint_evidence"
mv "$lint_evidence.valid" "$lint_evidence"

ruby "$ROOT/scripts/quality/validate-evidence-workflow.rb" "$ROOT/.github/workflows/ci.yml"
for mutation in always retention action missing; do
  workflow="$FIXTURE_ROOT/ci-$mutation.yml"
  cp "$ROOT/.github/workflows/ci.yml" "$workflow"
  case "$mutation" in
    always) sed -i.bak 's/if: always()/if: success()/g' "$workflow" ;;
    retention) sed -i.bak 's/retention-days: 14/retention-days: 30/g' "$workflow" ;;
    action) sed -i.bak 's#actions/upload-artifact@ea165f8d65b6e75b540449e92b4886f43607fa02#actions/upload-artifact@v4#g' "$workflow" ;;
    missing) sed -i.bak 's/if-no-files-found: error/if-no-files-found: ignore/g' "$workflow" ;;
  esac
  rm -f -- "$workflow.bak"
  if ruby "$ROOT/scripts/quality/validate-evidence-workflow.rb" "$workflow" >/dev/null 2>&1; then
    echo "错误：CI evidence policy 未拒绝 $mutation 漂移。" >&2
    exit 1
  fi
done

echo "[evidence-test] 证据采集、脱敏和门禁 Fixture 通过。"
