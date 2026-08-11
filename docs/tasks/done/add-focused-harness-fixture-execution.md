---
executor: task-executor
platforms: []
workKinds: [harness, documentation]
blockedBy:
  - route-reviews-by-work-kind
securityReview: required
---

# 增加按影响面执行的 Harness Fixture 门禁

## 输入与事实来源

- `make harness-test` 当前通过 `scripts/quality/run-harness-tests.sh` 执行完整 Harness 测试集合；
  `app/test/harness_fixture_catalog_test.dart` 会遍历全部 653 条参数化 Fixture。
- 653 条 Fixture 已经是可独立 materialize 并调用完整 `validateHarness(root)` 的 Dart 快照，但当前没有正式的
  case/path 聚焦入口，修复轮只能重复运行完整集合。
- `scripts/quality/test-harness.sh` 仍以 `BASH_LINENO` 记录 361 个 Shell 调用点，并把完整 inventory 与基线做
  逐字节比较。它适合审计既有迁移覆盖，不适合作为每条新 Harness 回归测试的默认编写和采集入口；在脚本
  前部插入用例还会造成无关 call site 行号漂移。
- `CLAUDE.md`、`execute-tasks` 和 `fix-review-findings` 已要求修复轮只重跑实际影响的 Gate/Profile，但当前
  Harness Fixture 工具粒度无法落实这条规则。
- 活动任务 `compact-repair-evidence-attempts` 的后续修复会继续涉及 Evidence 解析。为避免再次反复执行完整
  Fixture，本任务必须先完成，并由该任务显式依赖。

## 目标

- 提供 fail-closed 的 Harness Fixture 聚焦入口，让实现和修复轮可以按稳定 case ID 或被验证仓库路径只执行
  受影响快照，同时继续对每个选中快照调用完整 Validator 并比较完整有序诊断。
- 把“修复轮聚焦验证”和“最终候选完整回归”明确拆开：普通修复不重复执行 653 条；最终准备归档的候选、
  CI 和 `make check` 仍执行一次完整 `make harness-test`。
- 为新增 Harness 语义提供独立的领域 Dart Fixture 写法，避免仅为增加一条回归测试就重新采集并同步整个
  Legacy Shell inventory/catalog。
- 保留全部 653 条既有 Fixture、完整 Validator 语义、CLI smoke 和现有 CI/发版门禁，不用减少覆盖换速度。

## 非目标

- 不删除、跳过、合并或放宽任何既有 Fixture，也不把聚焦结果冒充完整回归结果。
- 不在本任务中重写 653 条既有快照、重排 ID、批量迁移 361 个 Legacy Shell 调用点或伪造新的 catalog
  snapshot。
- 不根据修改过的 Validator 源码行号自动猜测影响面；调用方必须显式提供 case ID 或被验证的仓库相对路径。
- 不改变 Flutter Demo、Android/iOS、Wire/Capability Contract、业务测试或 UI 自动化。
- 不继续修复 `compact-repair-evidence-attempts` 的 Evidence 竞态；本任务完成后再恢复该卡。

## 聚焦执行契约

1. 新增公开入口 `make harness-test-focus`。调用方必须通过受控变量提供至少一个选择条件：
   - 一个或多个 canonical `harness-XXXX` case ID；
   - 一个或多个仓库相对路径前缀，例如 `docs/reviews/test-evidence`。
   两类条件取并集并去重。缺少条件、空值、非法 ID、绝对路径、反斜杠、`.`/`..` 段、未知 case 或零匹配
   都必须在执行 Validator 前以非零退出，不能静默退化为全量、空跑或成功。
2. 路径选择基于 catalog case 自身的 `writes`/`deletes` mutation 路径与前缀边界匹配，不扫描真实工作树、
   不根据 diagnostics 文案或源码行号猜测。选择结果以确定顺序输出 case 数量和 ID，便于 Review 核对影响面。
3. 每个选中 case 继续使用 `HarnessFixtureCatalog` 的隔离 materialize 结果调用公开
   `validateHarness(root)`；成功状态、失败状态和完整有序 diagnostics 必须与 catalog 精确一致。聚焦入口
   不得调用 Validator 私有子检查，也不得提供跳过某个校验阶段的生产参数。
4. `make harness-test`、`make check` 和 CI 保持无参数全量语义；任何聚焦环境变量都不得改变这些入口的 653
   条执行范围。完整入口继续运行 inventory、catalog、Validator/CLI smoke。
5. 为 selector、参数解析和进程退出增加正负测试，至少覆盖：单 case、多 case、路径前缀、case/path 并集去重、
   未知 case、零匹配、安全路径拒绝，以及被选 case 诊断漂移时失败。

## 新回归 Fixture 边界

1. 抽取或扩展 `app/test/support/` 下的测试支持，使领域 Harness 测试可以从明确的合法 catalog base
   materialize 独立工作区、执行结构化 mutation、调用完整 Validator 并精确断言 diagnostics。
2. 新增规则默认在所属领域的 Dart 测试中增加聚焦正负 Fixture；只有确实修改既有 Legacy Shell 场景或执行
   Legacy inventory 完整性迁移时，才运行 `scripts/quality/test-harness.sh` 并同步整个 inventory/catalog。
   不得手工编辑生成快照或 blob 来伪造采集结果。
3. Legacy catalog 的 `harness-XXXX` ID 可以作为当前已提交快照的显式选择器，但对调用方公开的路径聚焦不得
   依赖 `callSite` 行号；后续新增领域测试也不得继续扩大行号作为语义身份的耦合。

## 工作流调整

1. 更新 `CLAUDE.md`、`.claude/commands/execute-tasks.md` 与
   `.claude/commands/fix-review-findings.md`：Harness 修复轮先运行与实际 diff 对应的领域测试和
   `make harness-test-focus`；只有范围或共享 Validator 影响无法可靠收窄时才提前升级全量。
2. 全部 P0/P1 修复、聚焦 Gate 和适用复审清零后，对最终准备归档的候选运行一次完整
   `make harness-test`。若完整回归失败，只修复实际失败区域并重新执行受影响聚焦 Gate/Profile；形成新的
   最终候选时再执行完整回归。CI、`make check` 和发版检查始终全量。
3. Review/Evidence 必须分别记录聚焦选择条件、实际 case 数与最终全量结果；聚焦 Gate 不能替代归档所需的
   full Harness Gate，也不能把未执行的 case 写成已验证。
4. Command 事实源变化后运行 `make codex-adapters`，只由生成器同步受影响适配，不手工编辑生成文件。

## 验收标准

- Evidence 路径聚焦实际执行非零且显著少于 653 条的相关快照，输出确定的选择条件、case 数和 ID，并对每条
  使用完整 Validator；重复执行结果一致。
- 修复轮可以只更新聚焦 Harness Gate，不触发 Legacy Shell capture，也不改写
  `harness_fixture_inventory.jsonl`、`cases.jsonl` 或无关 blob。
- 缺失、非法或无匹配选择器均 fail closed；不能通过空选择、未知 ID 或环境变量影响完整入口来制造成功。
- `make harness-test` 仍验证全部 653 条及 inventory/CLI smoke；`make check` 和 CI 不使用聚焦入口。
- 工作流明确要求最终候选完整回归，同时不再要求每一修复轮重复全量 Fixture。
- 本任务改变 Agent 验证流程和测试执行脚本，必须完成独立 Harness Review 与 Security Review，P0/P1 清零
  后才能归档。

## 验证命令

```bash
make codex-adapters
make format
make analyze
make codex-adapters-check
make harness-test-focus HARNESS_FIXTURE_PATHS=docs/reviews/test-evidence
make harness-check
make lint
make harness-test
git diff --check
```

最终 `make harness-test` 只在聚焦实现、负向测试和 Review 问题处理完成、候选准备归档时执行；若它发现真实
回归，则按失败影响面修复后再形成新的最终候选。验证证据同时记录聚焦与全量的 case 数和墙钟耗时，不设置
依赖特定机器的绝对秒数门槛。

## 平台与环境限制

本任务只修改 Dart/Shell Harness 测试工具、Make 入口、Command 文档和生成适配，不需要 Flutter 设备、
Android SDK、Xcode、Figma 或 Marionette。性能结果只比较同一机器和工作树下的聚焦/全量相对范围，不外推
为 CI 的绝对耗时承诺。

## 待决事项

无。聚焦入口不替代最终全量回归、Legacy catalog 不在本任务中重写、新语义优先使用领域 Dart Fixture 的
边界已经确定。
