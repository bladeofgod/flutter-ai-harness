---
executor: task-executor
platforms: []
workKinds: [documentation, harness]
blockedBy: [preserve-archived-review-snapshots]
securityReview: required
---

# 澄清 Harness 采用验证分类与 Evidence 规则

## 输入与事实来源

- 用户已确认本任务只修改源 Harness，并将中英文详情 HTML 的“采用方式”与协议、指南一并更新；
  README 不在范围内。
- `docs/adoption/AGENT_BOOTSTRAP.md` 与 `docs/adoption/AGENT_BOOTSTRAP.zh-CN.md` 当前要求采用方案
  声明质量门禁、CI 命令、验证命令和环境缺口，但没有区分自动化 Gate、Review、人工验收、外部验证
  与无法执行的验证。
- `docs/adoption/new-project.md` 与 `docs/adoption/new-project.zh-CN.md` 当前要求新工程定义质量门禁并保留
  真实证据，但没有说明机器 Evidence 只适用于哪些验收条件。
- `docs/index.html` 与 `docs/zh-CN/index.html` 的“采用方式”当前要求把关键规则转换为可执行检查并定义
  Evidence，实施提示词也只要求执行目标技术栈检查，容易被采用 Agent 泛化成每个任务都必须声明
  Gate、`requiredGates` 或创建 Evidence 工具。
- `CLAUDE.md` 的文档生命周期、验证与安全策略，以及现有 adoption 协议的目标仓库优先、真实消费者、
  不伪造过程历史和准确报告未验证环境规则。

## 目标

- 为采用方案中的每项验收条件建立与其性质匹配的验证分类，而不是把全部验收强制转换为自动化 Gate。
- 明确机器 Evidence 仅绑定适用、已声明且在当前环境可执行的正式自动化 Gate。
- 阻止采用 Agent 为满足流程而虚构 Gate、Evidence 或通过结果，或者强制目标工程创建自定义 Evidence
  工具。
- 保持中英文协议、指南和详情页语义一致，并让网页复制提示词直接携带这一约束。

## 非目标

- 不修改根 README、`docs/README.zh-CN.md` 或其他 adoption 文档。
- 不修改任何 `my_project` 或其他目标工程内容；本任务只维护源 Harness 的采用指导。
- 不修改现有 Evidence 脚本、采集/脱敏/归档实现、任务卡 schema、Validator、`harness-check`、CI 或
  Makefile。
- 不把 `requiredGates` 增加为本仓库任务卡字段，也不为目标工程规定固定任务 schema、字段名或 Evidence
  文件格式。
- 不改变本仓库自身任务执行、Review、Security Review、证据保留或归档门禁。

## 实现要求

1. 只修改以下六个文件：
   - `docs/adoption/AGENT_BOOTSTRAP.md`
   - `docs/adoption/AGENT_BOOTSTRAP.zh-CN.md`
   - `docs/adoption/new-project.md`
   - `docs/adoption/new-project.zh-CN.md`
   - `docs/index.html`
   - `docs/zh-CN/index.html`
2. 以中英文 `AGENT_BOOTSTRAP` 作为验证分类与 Evidence 规则的权威采用协议。要求采用方案逐项判断验收
   条件应由以下一种或多种方式验证：正式自动化 Gate、独立只读 Review、人工验收、真实外部环境验证，
   或在环境/权限/事实不足时明确记录未验证限制。
3. 定义正式自动化 Gate 的适用边界：它必须是目标工程已声明、与该验收条件相关并可在当前环境执行的
   测试、构建、静态检查或 CI 能力。只有此类 Gate 要求保存工具产生的机器 Evidence；不得把 Review
   结论、人工判断、外部系统结果或未验证声明伪装成机器 Gate 通过证据。
4. 明确 `requiredGates` 只可作为目标工程自行选择的表达示例，不是 Harness 强制字段，也不要求每张任务
   卡都声明它。目标工程可以沿用自己的任务元数据、测试、构建、CI 和结果保留方式。
5. 禁止为了满足采用流程而虚构 Gate、Evidence、命令结果、CI run 或验证结论，也不得要求目标工程仅为
   生成 Evidence 新建自定义工具。存在可复用的目标工具链、测试、构建和 CI 能力时必须优先复用。
6. 明确流程完整性检查只校验目标工程已经声明的流程产物是否完整、一致和可追溯，不能替代实际命令
   执行、独立 Review、人工判断或外部环境验证。环境不可用时保留准确的未验证范围，不得把静态检查
   表述为对应行为或平台已经验证。
7. 在中英文 `new-project` 中增加紧凑的验证方式说明或示例，至少覆盖：代码/数据库变更可使用自动化 Gate
   与机器 Evidence；架构/文档可使用只读 Review；UI 体验可组合自动化检查与人工视觉验收；真机或外部
   系统依赖真实环境记录；环境不可用时明确未验证范围。示例不得把这些映射写成排他的固定规则。
8. 更新两个 HTML “采用方式”区域的相同两个落点：
   - 在“实施已批准方案”复制提示词中要求为每项验收条件选择自动化、Review、人工、外部或未验证
     方式，并仅为适用的正式自动化 Gate 保存机器 Evidence。
   - 在“What the plan must cover”/“方案必须覆盖什么”附近用现有页面结构简要解释验证分类、
     `requiredGates` 的可选性、优先复用目标工具链/CI 和禁止伪造 Evidence。
9. HTML 只承担面向人的摘要和协议入口，不复制整段权威规则；沿用现有 DOM、样式与复制交互，不增加新
   CSS、JavaScript、图片或第三方依赖。
10. 中英文内容保持同一规范含义和对应信息层级；可以按语言自然表达，不要求逐字直译。现有目标仓库
    权威、先审批后实施、保护已有改动、不 commit/push 和准确报告不可用环境等约束不得被削弱。

## 同时编写的测试与检查

- 本任务是文档与静态 HTML 变更，不新增应用代码测试或自定义 Evidence 工具。
- 使用现有 Harness 检查验证 Markdown、HTML、内部链接和仓库约束；不得为通过本任务修改检查器或夹具。
- 人工对照六个文件，确认中英文协议、指南、页面摘要和复制提示词不存在以下漂移：把全部验收都要求为
  Gate、把 `requiredGates` 设为必填、要求新建 Evidence 工具，或用流程完整性检查替代真实验证。
- 实现完成后执行独立正确性 Review；由于本任务改变采用 Agent 的执行与证据语义，还必须执行独立
  Security Review，并将报告绑定最终六个实现文件及实现摘要。

## 验收标准

- 五类验证方式在中英文权威协议中均有清晰边界，非编码、体验、真机、外部系统及环境不可用任务都有
  可用且真实的表达。
- 机器 Evidence 只被要求用于适用、正式声明且实际可执行的自动化 Gate；没有 Gate 的验收条件不会被
  迫使声明 `requiredGates` 或伪造命令结果。
- 新工程指南明确复用目标工程已有测试、构建与 CI，并允许采用与任务性质匹配的 Review、人工或外部
  验证。
- 两个详情页的实施提示词和方案说明与权威协议一致，复制后的提示词本身包含验证分类与 Evidence
  限制。
- 流程检查的能力边界被准确描述，不会被误解为命令执行、Review、人工判断或外部验证的替代品。
- 除六个已声明实现文件、执行 Review 和真实验证证据外，没有产生 README、`my_project`、脚本、Schema、
  Validator、CI 或 Harness Gate 改动。
- 正确性 Review 与 Security Review 均无未解决的 P0/P1；P2 有明确处置结论。

## 验证命令

```bash
make harness-check
git diff --check
```

## 平台与环境限制

本任务不涉及 Flutter、Android、iOS 运行时，不需要设备、模拟器、Figma MCP 或 Marionette。静态门禁只能
证明文档结构与仓库规则符合要求；双语含义、验证分类是否准确以及对 Agent 信任边界的影响分别由独立
正确性 Review 和 Security Review 判断，不得伪装成机器测试结果。

## 待决事项

无。验证分类、六个实现文件和明确非目标已经由用户确认；实施与复审未扩大到 README、其他采用路径
或目标工程。
