---
task: compact-repair-evidence-attempts
status: passed
p0: 0
p1: 0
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
implementationDigest: 4243c486054ecb748bd720ee225959edaa1176b6305e49f7cd706eae79f5d58a
---

# 压缩修复轮次的重复 Evidence Security Review

## 威胁模型

审查资产是归档任务的机器 Evidence、首次失败根因和最新 Gate 结果；攻击者入口包括目标命令输出、目标命令
对 Evidence 路径的并发改写、手工构造的 bounded 记录，以及符号链接或特殊文件节点。

## 最终结论

P0、P1、P2 均为 0。

更新器只解析 `## Tool Versions` 后的结构化 Result 区，伪 Result 不能把真实失败伪装成零退出。采集器在
目标命令执行前验证 Evidence 快照，以只读 FD 打开后立即 unlink；目标命令结束后才创建 update temp，因而
目标命令改写 live Evidence 或枚举 `.evidence-snapshot.*`、`.evidence-update.*` 都不能改变受信任历史。

回归测试分别覆盖伪 Result 遮蔽、命令期 live Evidence 改写和隐藏临时文件 glob。最后一个场景使用独立
side-effect marker，避免更新器后续覆盖临时文件时抹掉攻击痕迹。最终 Security 复审确认这些路径均已关闭。

## 已关闭边界

- 新任务删除 `Evidence format`、`Gate` 或 `Attempt` 后不能通过 Harness 归档；冻结 legacy Review 与
  `route-reviews-by-work-kind` 的一次性 Evidence 例外不向新任务开放。
- Ruby lint 与 Dart Validator 只在结构化 Result 区解析 metadata，要求每项恰好一次；Result 前同名行不能
  遮蔽归档校验。
- Evidence output、Artifact、父组件和归档文件拒绝符号链接及特殊节点，并限制在可信根和 canonical 仓库路径。

验证缺口：仓库级 `make check` 仍受任务范围外既有 Media Capture golden 摘要漂移阻断；Evidence 聚焦测试、
lint、Harness Check、34 条聚焦 Fixture 与最终 653 条全量 Harness Gate 均通过。
