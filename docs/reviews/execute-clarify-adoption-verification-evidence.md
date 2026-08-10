---
task: clarify-adoption-verification-evidence
status: passed
p0: 0
p1: 0
---

# Review：澄清 Harness 采用验证分类与 Evidence 规则

## 首轮问题

### P1：权威协议没有限制静态检查的证明范围

任务要求在环境不可用时保留未验证范围，并禁止把静态检查表述为对应运行时行为或平台已经验证。当前
中英文协议把静态检查列为正式自动化 Gate，却只说明流程完整性检查不能替代真实验证，仍可能让采用
Agent 把相关但不充分的静态检查作为行为或平台验收的唯一方式。

修复应在两份权威协议中明确：静态检查只能证明它声明的静态属性；缺少所需运行环境时，对应运行时
行为或平台必须保持未验证。

## 验证缺口

当前 Evidence 中 `make lint` 与 `git diff --check` 通过。`make harness-check` 因本次 HTML 变化使两份
历史 Security Review 的 `implementationDigest` 失配而失败，尚无最终成功证据；该阻塞应由独立
Security Review 合规处理后重跑，不得由实现者自行改写历史结论。

## 其余审查结论

中英文验证分类、`requiredGates` 可选性、Evidence 工具边界、禁止伪造结果和网页复制提示词保持一致。
现有复制脚本仍从完整文本内容取值，静态未发现复制或布局回归。

## 复审

实现已在两份权威协议中明确：静态检查只能证明其声明的静态属性；缺少所需运行环境时，对应运行时
行为或平台必须保持未验证。独立 Reviewer 最终对照六个实现文件与任务卡，确认首轮 P1 已关闭，未发现
新的 P0、P1 或 P2。

最终 Evidence 中 `make harness-check` 与 `git diff --check` 均退出 0。此前历史摘要失配由独立前置任务
修复，未回写任何归档 Review。未执行浏览器复制交互或运行时平台验证；本任务也未将其宣称为机器 Gate。
