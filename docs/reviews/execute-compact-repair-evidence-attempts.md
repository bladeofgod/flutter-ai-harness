---
task: compact-repair-evidence-attempts
status: passed
p0: 0
p1: 0
reviewFormat: routed-v1
reviewProfiles:
  - harness-reviewer
---

# 压缩修复轮次的重复 Evidence 执行 Review

## harness-reviewer

ownerProfile: harness-reviewer

### 最终结论

P0、P1、P2 均为 0。Gate Evidence 更新器与 lint、Dart Validator 使用相同的结构化 Result 边界；目标命令
执行前的 Evidence 以只读文件描述符冻结并立即 unlink，目标命令结束后才创建更新临时文件。命令无法通过
live Evidence、伪 Result 或枚举同目录隐藏临时文件丢弃首次失败根因。

### 修复轮记录

- 第一轮修复统一了 Gate/Attempt header 边界与 Ruby/Dart 行数边界，并拒绝 Evidence 路径中的符号链接、
  特殊节点和不可信父组件。
- 第二轮修复让采集器 preflight 复用 header-only 模式解析，覆盖 legacy 命令输出含 metadata 后的 append
  与执行前拒绝转换。
- 第三轮修复要求新任务使用 Gate Evidence，保留冻结历史兼容，并把 Ruby lint、Dart Validator 的 Result
  metadata 限定到结构化 Result 区且要求唯一。
- 第三轮复审后仍有上述一项 P1。已达到 `execute-tasks` 的三轮自动修复上限，等待人工决定是否授权额外
  修复轮。
- 用户授权的额外修复轮统一了更新器 Result 解析，并让更新器读取执行前快照；测试覆盖伪 Result 与命令期
  live Evidence 改写。Security 复审进一步发现路径可见的 snapshot/update temp 仍可被目标命令枚举，
  随后改为只读 FD、立即 unlink snapshot，并延后创建 update temp。
- 最终安全加固把隐藏临时文件回归改为独立 side-effect marker，避免后续更新覆盖攻击痕迹。Harness Review
  与 Security Review 最终均确认 P0、P1、P2 为 0。

### 验证

本轮实际重跑的语法检查、`make evidence-test`、34 条聚焦 Harness Fixture、`make harness-check`、
`make evidence-lint`、`make lint`、`git diff --check` 与最终 `make harness-test` 均通过。此前候选的
`make format`、`make analyze`、Codex Adapter 及真实 Shell Fixture Gate 未被本轮 Shell/Ruby 聚焦修复失效，
没有重新采集 Legacy catalog。完整记录见 `docs/reviews/test-evidence/compact-repair-evidence-attempts.log`。

最终候选的无过滤 `make harness-test` 共运行 653 条 Fixture、1334 个测试，75.68 秒通过。

`make check` 仍被本任务范围外的 Media Capture golden 摘要漂移阻断；范围隔离 Gate 确认对应测试、golden、
Android 与 iOS 目录未被本任务修改，早期归档 Review 也记录了同一基线失败。一次真实 Shell Fixture 还曾因
临时磁盘空间耗尽失败，清理本轮生成的临时 capture 后复跑通过，首次失败与最新成功均保留在同一 Gate。
