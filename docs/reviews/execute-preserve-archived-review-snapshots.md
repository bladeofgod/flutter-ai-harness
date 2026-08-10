---
task: preserve-archived-review-snapshots
status: passed
p0: 0
p1: 0
---

# 保留归档 Review 快照语义执行 Review

## 首轮发现

- P1：`implementationFiles` 的规范路径校验仍接受 `*`、`?` 等 glob 元字符，使归档快照可以声明
  非具体文件集合。已通过拒绝 glob 元字符及新增失败 Fixture 修复。
- P1：`review-changes` 与 `fix-review-findings` 仍允许向已归档任务的原报告追加复审，和不可变历史
  快照规则冲突。已通过识别报告所属任务状态、要求新活动任务与新报告修复。

## 复审

首轮两项 P1 修复后，独立 Reviewer 又发现两项 P1：

- `check-release` 的版本参数没有规范化和目标冲突检查，可构造路径覆盖已有 Review；
- 摘要生成入口与 Validator 没有共用完整的实现路径规则，仍可为 `docs/reviews/` 生成摘要。

最终修复为发版报告增加 canonical 单段版本、直属路径、非符号链接目录和目标不存在约束，并把
`docs/reviews/` 保留规则移入摘要生成器与 Validator 共用的实现路径谓词；直接摘要单测同时覆盖普通和
大小写别名路径。

Security Review 后续要求实现路径拒绝 C1 与 Unicode 格式控制字符。该生产修复完成后，独立 Reviewer
发现相应负向测试仍可能仅因文件不存在而通过；最终改为直接断言共享路径谓词拒绝 U+0085、U+2028 与
U+202E，不再依赖文件系统结果。

独立 Reviewer 复核最终 diff、任务卡和 Evidence 后确认五项正确性 P1 均已关闭，没有新增 P0、P1 或 P2。
任务范围声明与实际 Harness、Fixture 和工作流文档改动一致。

## 验证

`make codex-adapters`、`make format`、`make analyze`、`make codex-adapters-check`、
`make harness-test`、`make lint`、`make harness-check` 和 `git diff --check` 均通过，详见
`docs/reviews/test-evidence/preserve-archived-review-snapshots.log`。

仓库级 `make check`/`make test` 仍被本任务范围外的 Media Capture 跨 Runtime golden 摘要漂移阻断；
聚焦失败确认在 `media_capture_transfer_test.dart`，本任务未修改对应实现、golden 或 consumer binding。
该现有基线问题不改变本任务 Review 结论，但仍是仓库全量门禁的验证缺口。
