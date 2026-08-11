---
task: add-focused-harness-fixture-execution
status: passed
p0: 0
p1: 0
reviewFormat: routed-v1
reviewProfiles:
  - harness-reviewer
---

# 增加按影响面执行的 Harness Fixture 门禁 - Review

## harness-reviewer

ownerProfile: harness-reviewer

最终结论：P0、P1、P2 均为 0。

实现提供了 fail-closed 的 case/path 聚焦选择器，每个选中 Fixture 仍通过完整公开 Validator 执行并精确比较
有序 diagnostics；`make harness-test`、`make check` 和 CI 的全量语义保持不变。路径选择的完整性、父路径与
精确文件边界、并集去重、非法或零匹配输入、诊断漂移及进程退出均有聚焦测试覆盖。

首轮 Review 发现工具版本证据不一致、缺少墙钟耗时，以及路径选择测试只证明未过选而未证明完整选择。
修复后证据使用仓库固定的 Flutter 3.41.9 / Dart 3.11.5 工具链，并补齐完整选择断言与计时。Security
Review 后续发现路径输入未拒绝全部 Unicode `Bidi_Control` 码点；修复补齐 U+061C、U+200E、U+200F 后，
Harness 增量复审确认选择语义未受破坏。

修复轮只重跑受影响的聚焦 Gate 和失效 Profile，没有重新采集 Legacy Shell catalog。聚焦 Evidence 按
`docs/reviews/test-evidence` 选择 34/653 条 Fixture，全部调用完整 Validator 并在 9.59 秒通过。最终候选只
运行一次全量 Harness Gate，653 条 Fixture、1334 个测试在 83.72 秒通过。
