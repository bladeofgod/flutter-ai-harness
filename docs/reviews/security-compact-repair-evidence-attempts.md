---
task: compact-repair-evidence-attempts
status: failed
p0: 0
p1: 1
implementationFiles:
  - .claude/commands/execute-tasks.md
  - .claude/commands/fix-review-findings.md
  - CLAUDE.md
  - app/lib/src/harness_validator.dart
  - app/test/fixtures/harness_cases/cases.jsonl
  - app/test/fixtures/harness_fixture_inventory.jsonl
  - app/test/harness_fixture_catalog_test.dart
  - app/test/harness_fixture_inventory_test.dart
  - scripts/quality/capture-evidence.sh
  - scripts/quality/evidence-lint.sh
  - scripts/quality/test-evidence.sh
  - scripts/quality/test-harness.sh
  - scripts/quality/update-gate-evidence.rb
  - scripts/quality/validate-bounded-evidence.rb
  - scripts/quality/validate-evidence-path.rb
implementationDigest: e64120943608b79f65e729d3d8cf0ad86539b2790a753ec2f0f298941772ecdc
---

# 压缩修复轮次的重复 Evidence Security Review

## 威胁模型

审查资产是归档任务的机器 Evidence、首次失败根因和最新 Gate 结果；攻击者入口包括目标命令输出、目标命令
对 Evidence 路径的并发改写、手工构造的 bounded 记录，以及符号链接或特殊文件节点。

## 未关闭发现

- P1：Gate 模式只在目标命令执行前验证 live Evidence，目标命令结束后更新器再次读取同一路径；同时
  `update-gate-evidence.rb` 从记录开头选择首个 `## Result`。目标命令可在执行期间插入伪 Result，使真实
  失败不被保留为 `first-failure`。最小修法是执行前复制已验证 Evidence 到同目录临时 snapshot，更新器只读
  snapshot，并复用 lint/Validator 的 Tool Versions 后 Result 边界；Fixture 必须证明伪 Result 不能隐藏
  真实失败。

## 已关闭边界

- 新任务删除 `Evidence format`、`Gate` 或 `Attempt` 后不能通过 Harness 归档；冻结 legacy Review 与
  `route-reviews-by-work-kind` 的一次性 Evidence 例外不向新任务开放。
- Ruby lint 与 Dart Validator 只在结构化 Result 区解析 metadata，要求每项恰好一次；Result 前同名行不能
  遮蔽归档校验。
- Evidence output、Artifact、父组件和归档文件拒绝符号链接及特殊节点，并限制在可信根和 canonical 仓库路径。

第三轮复审后仍有一项 P1，因此报告保持 `failed`，任务不得归档。
