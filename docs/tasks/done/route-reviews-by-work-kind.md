---
executor: task-executor
platforms: []
workKinds: [harness, documentation]
blockedBy: []
securityReview: required
---

# 按工作类型拆分并路由 Review

## 输入与事实来源

- 用户已确认：当前通用 `reviewer` 同时承担工程代码、Harness 架构和文档/契约审查，职责过宽，应按
  `workKinds` 拆分；Security Review 继续只按既有安全触发条件执行。
- `.claude/agents/reviewer.md` 当前审查维度主要面向 Flutter、Dart、Android、iOS、Bridge、UI 和运行时
  生命周期，但 `.claude/commands/execute-tasks.md` 对所有任务无条件调用它，包括纯 `harness` 和
  `documentation` 任务。
- `CLAUDE.md` 与 `app/lib/src/harness_validator.dart` 已把 `workKinds` 作为活动任务必填结构化范围，并由
  Validator 校验合法值；Reviewer 选择不需要再增加任务卡字段。
- `.claude/commands/execute-tasks.md`、`.claude/commands/fix-review-findings.md` 已定义普通 Review、条件性
  Security Review 和最多三轮修复，但尚未定义普通 Review Profile 的选择、跨 Profile 失效或首轮并行
  调度。
- `app/lib/src/harness_validator.dart` 当前只将 `reviewer`、`security-reviewer` 识别为必须限制在
  `Read`、`Grep`、`Glob` 的只读 Agent；`scripts/quality/test-harness.sh` 及其参数化 Fixture 固化了该规则和
  Codex Adapter 同步行为。
- `docs/tasks/done/preserve-archived-review-snapshots.md` 已确认归档 Review 是不可变历史快照；本任务不得
  回写既有 `docs/reviews/execute-*.md`。

## 目标

- 用 `code-reviewer`、`harness-reviewer`、`contract-reviewer` 三个只读角色替代单一通用
  `reviewer`，并由任务现有 `workKinds` 确定性选择一个或多个 Profile。
- 保持 `docs/reviews/execute-<task-slug>.md` 为单卡普通 Review 的唯一聚合报告，在同一报告中明确记录实际
  运行的 Profile、各自发现和复审结论，不为同一任务制造多个相互竞争的普通 Review 状态。
- 让普通 Review Profile 与条件性 Security Review 在同一个稳定候选上保持结论独立；运行环境支持时可
  并行启动，随后一次性汇总发现再进入修复。
- 每轮修复只重新运行被改动实际影响的自动化验证和 Review 维度，不再把“修复后复审”解释为全部分析、
  Fixture、普通 Profile 和 Security Review 无条件重跑。
- 将可确定的角色存在性、只读工具、Profile 映射和报告结构规则下沉 Validator/Fixture；语义判断继续由
  对应 Reviewer 负责。

## 非目标

- 不改变 `executor`、`platforms`、`workKinds` 的允许值或 Executor 路由，不增加 `reviewProfile`、
  `requiredGates` 等任务卡必填字段。
- 不扩大 Security Review 触发范围，不把低风险 UI、文案、格式化或不改变能力的适配同步升级为安全门禁。
- 不要求没有自动化 Gate 的任务伪造测试、Evidence、CI 结果或自定义 Evidence 工具。
- 不改变普通 Review 和 Security Review 的 P0/P1/P2 定义、最多三轮自动修复限制、归档快照语义或
  `implementationDigest` 规则。
- 不修改 Flutter Demo、Android/iOS 实现、Wire/Capability Contract、UI Spec、App Operator 或发布行为。
- 不保证所有 Agent Runtime 都支持物理并行；不支持时允许顺序调用，但必须绑定同一候选且相互不读取结论。
- 不删除、重命名、追加或补写任何既有归档任务、Review、Security Review 或 Evidence。

## Review Profile 契约

1. 以 `.claude/agents/` 为唯一事实源，移除通用 `.claude/agents/reviewer.md`，新增以下只读 Agent：
   - `code-reviewer`：负责 `flutter`、`dart-client`、`native`、`bridge-adapter`、`integration`、
     `quality-gate`；覆盖正确性、架构边界、生命周期、并发、UI、平台实现、生成同步和测试真实性。
   - `harness-reviewer`：负责 `harness`；覆盖 Command/Agent/Skill 职责、任务与报告生命周期、Validator、
     Fixture、Adapter 生成、Evidence 可信度、确定性、失败关闭、可移植性和历史快照边界。
   - `contract-reviewer`：负责 `capability-contract`、`bridge-contract`，以及没有命中代码或 Harness
     Profile 的纯 `documentation`、`planning`；覆盖权威事实来源、契约兼容性、消费者影响、双语/多入口
     语义一致性、计划可执行性和验收完整性。
2. 一个任务可以命中多个实质 Profile。例如 `[harness, bridge-contract]` 必须运行
   `harness-reviewer` 与 `contract-reviewer`；`documentation`、`planning` 作为实现任务的配套工作时不
   额外增加 Profile，例如 `[harness, documentation]` 只运行 `harness-reviewer`。只有没有命中代码、
   Harness 或结构化契约 Profile 时，`documentation`、`planning` 才选择 `contract-reviewer`。映射结果按
   `code-reviewer`、`harness-reviewer`、`contract-reviewer` 固定顺序去重。Profile 只由完整
   `workKinds` 推导，不根据文件名、扩展名或 Reviewer 自行猜测。
3. `security-reviewer` 保持独立的第四维度，仅由任务 `securityReview: required` 或现有实际 diff 安全
   兜底规则触发；它不属于普通 Profile 映射，首轮不得读取任何普通 Profile 的发现。
4. 三个普通 Reviewer 和 `security-reviewer` 都只能使用 `Read`、`Grep`、`Glob`。它们不得获得 Bash、
   Write、Edit、网络、提交或发布能力，也不得以自审替代独立结论。
5. 更新 `security-reviewer` 中“交给 reviewer”的笼统表述，使普通正确性问题交给由 `workKinds` 选出的
   Profile，而不反向扩大安全角色职责。

## 工作流与报告要求

1. 修改 `CLAUDE.md`、`.claude/commands/execute-tasks.md`、`.claude/commands/review-changes.md`、
   `.claude/commands/review-batch.md`、`.claude/commands/fix-review-findings.md`、
   `.claude/commands/review-security.md` 和 `.claude/commands/check-release.md`，统一采用上述映射、独立性和
   复审语义；不得保留“所有任务使用 reviewer”的旧路径。
2. 任务普通 Review 仍只写 `docs/reviews/execute-<task-slug>.md`。新报告在既有 `task`、`status`、`p0`、
   `p1` frontmatter 基础上增加 `reviewFormat: routed-v1` 和 `reviewProfiles`；后者必须等于由任务
   `workKinds` 推导的有序 Agent 名称列表。正文按 Profile 分节，发现必须标出 `ownerProfile`，聚合 P0/P1
   是全部 Profile 当前未解决数量之和。
3. 既有归档报告缺少 `reviewFormat` 或 `reviewProfiles` 时按历史格式继续兼容且 byte-for-byte 不变；一旦
   报告声明 `routed-v1`，Validator 必须拒绝未知、重复、缺失、多余或顺序错误的 Profile，以及未按分节
   提供对应结论的报告。新工作流不得继续生成 legacy 格式。
4. `/review-changes` 的任务模式直接使用任务 `workKinds`。独立 scope 没有任务卡时，调用方必须提供明确
   `workKinds` 或足以唯一确定 Profile 的范围；存在歧义时停止，不以文件扩展名猜测。`/review-batch` 使用
   用户明确纳入任务的 `workKinds` 并集选择 Profile，继续只审查显式任务、证据和 diff。
5. 首轮实现与自动化验证结束后冻结候选：在所有适用普通 Profile 和条件性 Security Review 返回前，
   不修改实现、测试或任务范围。支持并行的 Runtime 同时启动这些独立审查；不支持并行时顺序调用但不把
   任一 Reviewer 结论提供给其他 Reviewer。全部首轮结论汇总后再进行一次修复批次。
6. `/fix-review-findings` 按 `ownerProfile` 把问题交还对应 Reviewer。每轮修复后必须重跑：
   - 发现所属 Profile；
   - 修复实际改变其既有审查输入或语义的其他普通 Profile；
   - `implementationFiles` 内容变化或新增/改变安全边界时的 Security Review。
   Evidence 追加、报告状态更新或与结论无关的生成适配同步本身不得让全部 Profile 失效；任务范围、验收
   标准或权威契约变化时，所有受其影响的 Profile 必须失效。调用工作流必须在报告中记录本轮失效判断。
7. 验证命令按任务验收、`workKinds` 和实际 diff 选择：先执行覆盖改动行为的聚焦 Gate，共享契约或公共
   行为变化时扩大范围；Harness Validator/Fixture/Adapter 改动运行 Harness 相关门禁；纯文档任务只运行
   适用的文档/Harness 结构检查。修复轮只重跑受影响 Gate，归档后 `make harness-check` 仍是固定生命周期
   门禁。人工、外部环境和未验证条件继续准确记录，不伪装成机器 Evidence。
8. `.claude/agents/` 或 `.claude/commands/` 事实源变化后运行 `make codex-adapters`。删除旧
   `.codex/agents/reviewer.toml`，生成三个新 Reviewer Adapter，并同步受影响的 `.agents/skills/*`；不得
   手工编辑带生成标记的适配文件。

## Harness 规则与测试

1. 修改 `app/lib/src/harness_validator.dart`，把三个普通 Profile 与 `security-reviewer` 纳入同一只读工具
   白名单；任一获得 Bash、Write、Edit 或其他非只读工具都必须失败。
2. 为 `routed-v1` 普通报告增加结构校验，同时保留 legacy 归档报告兼容；报告声明的 `reviewProfiles` 必须
   与任务 `workKinds` 的固定映射一致，未知/重复/缺失/多余/乱序均失败。该校验不得读取后来工作树内容来
   重新认证历史语义。
3. 修改 `scripts/quality/test-harness.sh` 的最小合法仓库和正负 Fixture，覆盖：三个 Agent 存在且只读、旧
   `reviewer` 引用被拒绝、每个 `workKinds` 单值映射、配套 `documentation`/`planning` 不增加 Profile、
   复合实质 `workKinds` 去重与顺序、`routed-v1` 报告缺失或伪造 Profile 被拒绝、legacy 归档报告继续
   通过、Command 引用不存在 Profile 时失败。
4. 通过现有 Fixture capture 流程更新 `app/test/fixtures/harness_cases/cases.jsonl`、其 blob 和
   `app/test/fixtures/harness_fixture_inventory.jsonl`；不得手工伪造 case 或降低既有诊断覆盖。
5. `app/lib/src/codex_adapters.dart`、`app/tool/sync_codex_adapters.dart` 仅在通用生成逻辑确有缺口时修改；
   角色新增/删除能够由现有生成器自然处理时，不制造无意义的生成器改动。

## 验收标准

- 任何合法任务都能仅凭 `workKinds` 得到确定、完整且无重复的普通 Review Profile 集合；Harness/文档任务
  不再由面向 Flutter/Native 的通用 Reviewer 包办。
- `docs/reviews/execute-<task-slug>.md` 清晰显示各 Profile 的独立发现、负责人和复审状态，聚合状态不会在
  任一 Profile 仍有 P0/P1 时误报通过。
- Security Review 仍只按既有条件触发，首轮与普通 Profile 绑定同一稳定候选且互不继承结论。
- 一轮修复可以给出可审计的 Profile/Gate 失效判断，只重跑受影响维度；跨契约、安全边界或任务范围的
  修复仍会正确扩大复审。
- Reviewer 工具权限、Profile 映射、routed 报告结构和 Adapter 漂移都有确定性失败 Fixture；无法机械
  证明的业务、架构和文档语义仍由对应 Reviewer 判断。
- 所有既有归档任务、Review、Security Review 和 Evidence 保持不变并继续通过 Harness 检查。
- 本任务的 `documentation` 是 Harness 改动的配套工作，因此普通 Review 只由 `harness-reviewer` 完成；
  Security Review 必须绑定最终 Harness/Command/Agent 实现文件，全部报告 P0/P1 清零后才能归档。

## 验证命令

```bash
make codex-adapters
make format
make analyze
make codex-adapters-check
make harness-test
make harness-check
make lint
make check
git diff --check
```

## 平台与环境限制

本任务只修改 Harness Dart、Fixture、Command/Agent 事实源、文档和生成的 Codex Adapter，不涉及 Flutter、
Android 或 iOS 运行时，不需要设备、模拟器、Xcode、Android SDK、Figma MCP 或 Marionette。Agent Runtime
不支持并行时，只能证明同一稳定候选上的逻辑独立，必须准确记录未进行物理并行，不得把顺序执行表述为
并行性能收益。

## 待决事项

无。Reviewer 拆分、`workKinds` 映射、Security Review 条件触发和两卡实施顺序已经由用户确认。
