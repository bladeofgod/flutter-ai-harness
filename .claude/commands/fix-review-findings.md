---
description: 修复已有 Review 报告中的问题，验证后执行复审
argument-hint: "<review-report-path> [问题范围]"
---

只在用户明确要求修复时执行。读取 `$ARGUMENTS` 指向的 Review 报告、对应 diff、任务卡和验证证据；没有有效报告路径时停止，不猜测修复范围。先根据报告的 `task` slug 判断所属任务是否位于 `docs/tasks/done/`：已归档任务的报告是不可变历史快照，不得直接进入下述修复或复审步骤；必须通过 `plan-tasks` 创建新的活动任务，并由新任务生成独立的 Review、Security Review 和 Evidence。

## 修复

1. 按 P0、P1、用户明确选择的 P2 顺序处理。
2. 优先回到原任务 frontmatter 指定的 Executor；Android/iOS 单平台修复分别使用
   `android-engineer`、`ios-engineer`，Dart/Flutter 修复使用 `task-executor`，缺测试可以由
   `test-writer` 补充，架构不明确时先使用 `architect`。
3. 修复同时跨越 Wire Contract 或多个 Runtime 时由 `bridge-engineer` 协调，并保持各平台实现
   所有权和独立复审；不得让协调者取代平台 Agent。
4. 保护无关工作树改动，不扩大 Review 已确认的范围。
5. 不采纳或需要外部决策的问题必须在报告中记录原因。
6. 先汇总本轮全部适用 P0/P1，再进行一个修复批次。每轮修复后只运行与任务验收、`workKinds` 和实际
   diff 影响面相符的格式、分析、测试和仓库门禁；共享契约或公共行为变化时扩大范围。每个实际重跑的
   自动化 Gate 使用原任务稳定的 canonical lowercase kebab-case `gate-id` 通过 Evidence 采集器更新，
   同一候选批次中命令只执行一次。未重跑 Gate、人工验收、外部环境和未验证限制不得生成机器 Evidence。
7. Harness 修复通过 `make harness-test-focus` 显式提供受影响 `HARNESS_FIXTURE_CASES` 或
   `HARNESS_FIXTURE_PATHS`，并在 Evidence/报告中记录选择条件、实际 case 数和 ID；缺失、非法、未知或
   零匹配选择器必须失败。新增规则优先写所属领域 Dart Fixture，只有改变既有 Legacy Shell 场景或执行
   完整性迁移时才重采集 inventory/catalog。影响面无法可靠收窄时必须升级全量，不能用聚焦结果掩盖范围
   不确定性。

## 复审

每轮修复和验证后，根据普通聚合报告的 `ownerProfile` 把发现交还对应的 `code-reviewer`、
`harness-reviewer` 或 `contract-reviewer`。另外只重新运行审查输入或语义被本轮修改实际影响的普通
Profile；任务范围、验收标准或权威契约变化时扩大到所有受影响 Profile。`security-*.md` 使用
`security-reviewer`，且仅在其 `implementationFiles` 内容变化或修复新增/改变安全边界时重新审查。
Evidence 追加、报告状态更新或与结论无关的生成适配同步本身不得使全部 Profile 失效。

Harness 任务全部 P0/P1、聚焦 Gate 和适用复审清零后，最终准备归档的候选必须执行一次无过滤的
`make harness-test` 并记录 full Harness Gate；聚焦 Gate 不能替代它。完整回归失败时只修复实际失败区域、
重新执行受影响 Gate/Profile，并在形成新的最终候选后再次执行完整回归。CI、`make check` 和发版检查始终
全量。

只有原报告所属任务仍处于活动状态时，才在唯一的 `docs/reviews/execute-<task-slug>.md` 聚合报告追加
“复审”章节，记录本轮 Gate/Profile/Security 失效判断与理由，并同步更新各 Profile 结论以及 frontmatter
的聚合 `status`、`p0`、`p1`；`reviewProfiles` 顺序和集合继续与任务 `workKinds` 映射完全一致。已归档
报告不得追加或更新，新活动任务必须写入自己的报告。普通修复引入或改变认证、敏感数据、攻击者可控输入、
原生权限、供应链或 Agent 执行能力时，必须运行 Security Review；存在活动任务卡时先补
`securityReview: required`。复审彼此独立，不向一个 Reviewer 提供另一个 Reviewer 的结论。修复执行者
的自审不能作为最终结论。最多自动修复三轮；P0/P1 仍未清零或需要外部决策时停止并报告，不继续扩大修改。

用户未明确要求时不 commit、不 push。交付报告路径、已修复项、验证结果、延后问题和剩余风险。
