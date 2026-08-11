---
task: route-reviews-by-work-kind
status: passed
p0: 0
p1: 0
reviewFormat: routed-v1
reviewProfiles:
  - harness-reviewer
---

# 按工作类型拆分并路由 Review - Review

## harness-reviewer

ownerProfile: harness-reviewer

最终结论：P0、P1、P2 均为 0。实现已按完整 `workKinds` 确定性选择普通 Review Profile，聚合报告使用
`routed-v1`，三个普通 Reviewer 与 Security Reviewer 保持只读和结论独立。

审查过程中发现并修复了三类问题：新任务降级到 legacy Review、无范围或仅按 slug 冒充历史快照，以及
未声明的已知 Reviewer 分节绕过 `reviewProfiles`。最终实现使用任务与 Review 内容摘要冻结真正的 legacy
快照，并由正负 Fixture 覆盖新任务、篡改历史快照和额外 Reviewer 分节。

修复失效判断：涉及 Validator 历史兼容边界的修复使 Harness Review 与 Security Review 全部失效并重新
执行；最后的额外分节修复改动 Validator 和 Fixture，因此再次对 Harness 与 Security 两个维度执行独立
增量复审。两路最终复审均未发现遗留问题。

最终机器证据中 `make harness-test`（1280 tests）、`make harness-check`、直接 Harness Fixture（632 次
Validator 调用）、`make analyze`、`make lint`、`make codex-adapters-check` 与 `git diff --check` 均通过。
完整 `make check` 仍被任务范围外既有的 `app_media_capture_bridge` golden 摘要漂移阻断；本任务未修改相关
媒体实现或 golden，因此记录为外部验证缺口，不归为本任务 P0/P1。
