---
executor: task-executor
platforms: []
workKinds: [harness, documentation]
blockedBy:
  - route-reviews-by-work-kind
  - add-focused-harness-fixture-execution
securityReview: required
---

# 压缩修复轮次的重复 Evidence

## 输入与事实来源

- `route-reviews-by-work-kind` 将验证改为按影响面选择，并要求在普通 Profile 与 Security Review 汇总后批量
  修复；Evidence 需要与该修复循环保持一致。
- `docs/tasks/done/bound-test-evidence-retention.md` 已将新证据限制为 `bounded-v1` 摘要和 14 天完整脱敏 CI
  Artifact，并禁止删除或重写历史 Evidence。
- `scripts/quality/capture-evidence.sh` 当前以首条覆盖、后续 `--append` 的方式保存每次命令。修复轮重复运行
  同一个 Gate 时会不断追加相似成功输出；文件虽有 512 KiB/4800 行上限，但没有按逻辑 Gate 合并尝试。
- `scripts/quality/validate-bounded-evidence.rb`、`scripts/quality/evidence-lint.sh` 和
  `app/lib/src/harness_validator.dart` 当前校验每条 `bounded-v1` 记录与整文件上限，但不知道记录属于哪个
  Gate，也无法拒绝无界的同 Gate 重复尝试。
- `.claude/commands/execute-tasks.md` 当前要求命令只执行一次并通过采集器留证；本任务必须保留该原则和原始
  输出脱敏边界。

## 目标

- 为新任务 Evidence 增加规范的逻辑 Gate 标识，使同一 Gate 在多轮修复中最多保留“首次失败根因”和
  “最新结果”，不重复堆积等价的成功记录。
- 让采集器以一次真实命令执行同时更新摘要和可选 CI Artifact，原命令退出码继续透传；压缩不得通过
  重跑命令、丢弃最新失败或改写结果实现。
- 保持既有 `bounded-v1` 历史证据、文件/单记录上限、脱敏、SHA-256、14 天 Artifact 和归档快照兼容。
- 让新 Evidence 的 Gate/尝试结构可由脚本、Harness Validator 和 Fixture 确定性校验。

## 非目标

- 不删除、迁移、重排或重写任何现有 `docs/reviews/test-evidence/*.log`。
- 不改变 GitHub Actions Artifact 的 14 天保留、固定 Action SHA、`if: always()`、完整脱敏输出或上传失败
  关闭策略。
- 不把不同 Gate 合并，不根据相似 stdout、命令字符串或文件扩展名猜测 Gate 身份。
- 不为 Review、人工验收、外部系统验证或未验证限制生成机器 Evidence，也不增加 `requiredGates` 任务字段。
- 不降低失败根因、摘要计数、截断 marker、敏感信息扫描或命令退出码门禁。
- 不修改 Flutter Demo、Android/iOS 代码、业务测试、Wire/Capability Contract 或 UI 自动化流程。

## Gate Evidence 契约

1. 扩展 `scripts/quality/capture-evidence.sh`，新增显式 `--gate <gate-id>` 模式。`gate-id` 必须匹配
   `^[a-z0-9]+(?:-[a-z0-9]+)*$`；缺失、重复、空值、非法字符或与 `--append` 冲突时，在执行目标命令前以
   usage error 退出，避免产生无法归档的命令结果。
2. Gate 模式继续使用 `Evidence format: bounded-v1` 的命令、工具版本、结果、输出摘要、计数、SHA-256 和
   truncation 字段，并为每条记录增加：
   - `Gate: <gate-id>`；
   - `Attempt: first-failure` 或 `Attempt: latest`。
   不引入时间戳、主机标识、用户名、设备 ID 或其他不稳定/敏感 metadata。
3. 每个 Gate 的仓库摘要最多保留两条记录：
   - `first-failure`：该 Evidence 文件中首次观察到且后来被新尝试取代的非零退出记录；一旦形成不得被
     后续失败替换；
   - `latest`：最近一次实际执行结果，无论成功或失败都必须存在。
   当首次失败同时也是最新结果时只保存一条 `latest`；出现后续尝试时再把它提升为
   `first-failure`。从未失败的 Gate 始终只有一条 `latest`。
4. 更新同一 Gate 时只替换其 `latest`，保留既有 `first-failure`；不同 Gate 按首次出现顺序稳定排列。
   采集器必须在目标命令只执行一次、脱敏与结构检查完成后，以同目录临时文件和原子替换更新 Evidence；
   失败命令也必须先写入真实结果再透传其退出码。中断或写入失败不得破坏原证据。
5. 既有不含 `Gate`/`Attempt` 的 legacy `bounded-v1` 文件继续按原规则只读兼容。单个 Evidence 文件不得
   混用 legacy 与 Gate 模式；采集器不得用 `--gate` 就地转换历史日志，也不得用 `--append` 追加到 Gate
   模式日志。
6. 可选 `--artifact` 仍保存本次命令的完整脱敏输出并遵守现有 CI 策略。仓库摘要压缩不作为删除 CI
   Artifact 尝试记录的理由；本地没有 CI run 时仍不伪造 Artifact 路径、URL 或 run ID。

## 工作流与实现范围

1. 修改 `CLAUDE.md`、`.claude/commands/execute-tasks.md` 和
   `.claude/commands/fix-review-findings.md`：新任务的每个正式自动化 Gate 使用稳定 `gate-id` 调用采集器；
   修复轮只更新实际重跑 Gate；新 Gate 追加独立记录；人工/外部/未验证结论继续写在 Review 或交付说明，
   不进入机器 Evidence。
2. `execute-tasks` 不再要求调用方以“首条覆盖、后续 append”管理新任务证据；同一个候选批次中每个 Gate
   仍只执行一次，不能先裸跑再为留证重复运行。
3. 修改 `scripts/quality/capture-evidence.sh`、`scripts/quality/validate-bounded-evidence.rb`、
   `scripts/quality/evidence-lint.sh` 和 `scripts/quality/test-evidence.sh`，实现并验证 Gate 模式、原子更新、
   legacy 兼容和敏感信息门禁。`scripts/quality/summarize-evidence.rb` 只有在现有摘要无法承载该契约时才
   修改，不借机改变成功/失败摘要选择算法。
4. 修改 `app/lib/src/harness_validator.dart`，对 Gate 模式校验 canonical ID、每 Gate 唯一 `latest`、最多一个
   `first-failure`、首次失败非零退出、记录上限、稳定分组和禁止混合格式；legacy 文件继续执行现有检查。
5. 修改 `scripts/quality/test-harness.sh` 中归档 Evidence Fixture，并通过现有 capture 流程同步
   `app/test/fixtures/harness_cases/cases.jsonl`、blob 与 `app/test/fixtures/harness_fixture_inventory.jsonl`；
   不手工伪造 Fixture。
6. Command 事实源变化后运行 `make codex-adapters`，只由生成器同步
   `.agents/skills/execute-tasks/SKILL.md` 与 `.agents/skills/fix-review-findings/SKILL.md` 等实际受影响适配；
   不手工编辑生成文件。

## 同时编写的测试

- 成功后成功：同 Gate 只留下最新成功记录，命令调用计数每次恰为一。
- 失败后成功：保留第一次失败根因和最新成功，共两条记录，采集器分别透传真实退出码。
- 失败后失败再成功：首次失败不被第二次失败替换，最新结果最终为成功，总记录仍为两条。
- 成功后失败：当前只保留最新失败；再次执行后，原失败提升为 `first-failure`。
- 两个不同 Gate：彼此独立压缩并保持首次出现顺序，任一 Gate 更新不改写另一 Gate 内容。
- 负向结构：重复 `latest`、多个 `first-failure`、`first-failure` 退出码为 0、未知 Attempt、非法/重复 Gate、
  mixed legacy/Gate、超过记录/文件上限均被 lint 与 Harness Check 拒绝。
- 安全与可靠性：非法 `gate-id` 在命令执行前失败；目标命令失败仍留证并透传；写入中断不破坏旧文件；
  路径、凭据、Xcode 设备信息和临时目录继续脱敏。
- 兼容：现有无 Gate 的 `bounded-v1` Fixture 和仓库历史 Evidence 继续通过且内容不变。

## 验收标准

- 多轮修复后，每个实际运行 Gate 都能从 Evidence 中确认最新命令、版本、退出码和摘要；曾经失败且后来
  被取代时仍能看到首次失败根因，但不会累积中间重复尝试。
- Gate 模式同一 Gate 最多两条记录，不同 Gate 不互相覆盖；失败、写入错误和中断不会造成成功误报或
  损坏已有 Evidence。
- Validator、evidence lint 和 Fixture 对 Gate/Attempt 结构给出稳定诊断，无法通过手工重复/删除 metadata
  绕过归档要求。
- 目标命令每次调用只执行一次，采集、脱敏、摘要、Artifact 和退出码仍来自同一次执行。
- 历史 Evidence 与 CI Artifact 策略保持兼容；本任务不产生任何历史日志重写。
- 本任务的 `documentation` 是 Harness 改动的配套工作，因此普通 Review 只由 `harness-reviewer` 审查；
  因改变执行脚本、Evidence 信任边界和 Agent 工作流，还必须完成独立 Security Review，全部 P0/P1 清零
  后才能归档。

## 验证命令

```bash
make codex-adapters
make format
make analyze
make codex-adapters-check
make evidence-test
make evidence-lint
make harness-test
make harness-check
make lint
make check
git diff --check
```

## 平台与环境限制

本任务只修改 Shell/Ruby/Dart Harness、Fixture、Command 文档和生成适配，不涉及 Flutter、Android 或 iOS
运行时，不需要设备、模拟器、Xcode、Android SDK、Figma MCP 或 Marionette。原子替换测试必须使用仓库和
CI 支持的文件系统语义；无法在当前环境可靠模拟进程崩溃时，应准确记录该限制，并至少用受控写入失败证明
旧文件不被截断，不得宣称已验证所有文件系统故障模式。

## 待决事项

无。Evidence 只保留同 Gate 首次失败与最新结果、历史兼容和两卡依赖顺序已经在本规划中确定。
