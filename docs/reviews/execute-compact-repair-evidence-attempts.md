---
task: compact-repair-evidence-attempts
status: failed
p0: 0
p1: 1
reviewFormat: routed-v1
reviewProfiles:
  - harness-reviewer
---

# 压缩修复轮次的重复 Evidence 执行 Review

## harness-reviewer

ownerProfile: harness-reviewer

### 未关闭发现

- P1：`scripts/quality/update-gate-evidence.rb` 仍从记录开头查找首个 `## Result`，没有像 Ruby lint 与
  Dart Validator 一样先锚定 `## Tool Versions` 后的结构化 Result 区。旧 `latest` 在该边界前含伪
  Result 时，真实失败可能不被提升为 `first-failure`；目标命令执行期间改写 live Evidence 也会使更新器
  读取不同于执行前已验证的内容。修复应统一 Result 解析，并让更新器读取执行前冻结的旧 Evidence
  snapshot；同时补覆盖更新路径的遮蔽 Fixture。

### 修复轮记录

- 第一轮修复统一了 Gate/Attempt header 边界与 Ruby/Dart 行数边界，并拒绝 Evidence 路径中的符号链接、
  特殊节点和不可信父组件。
- 第二轮修复让采集器 preflight 复用 header-only 模式解析，覆盖 legacy 命令输出含 metadata 后的 append
  与执行前拒绝转换。
- 第三轮修复要求新任务使用 Gate Evidence，保留冻结历史兼容，并把 Ruby lint、Dart Validator 的 Result
  metadata 限定到结构化 Result 区且要求唯一。
- 第三轮复审后仍有上述一项 P1。已达到 `execute-tasks` 的三轮自动修复上限，等待人工决定是否授权额外
  修复轮。

### 验证

`make format`、`make analyze`、`make evidence-test`、`make harness-test`、真实 653 次 Shell Fixture、
`make harness-check`、`make evidence-lint`、`make lint` 和 `git diff --check` 的最新 Gate 均通过，详见
`docs/reviews/test-evidence/compact-repair-evidence-attempts.log`。

`make check` 仍被本任务范围外的 Media Capture golden 摘要漂移阻断；范围隔离 Gate 确认对应测试、golden、
Android 与 iOS 目录未被本任务修改，早期归档 Review 也记录了同一基线失败。一次真实 Shell Fixture 还曾因
临时磁盘空间耗尽失败，清理本轮生成的临时 capture 后复跑通过，首次失败与最新成功均保留在同一 Gate。
