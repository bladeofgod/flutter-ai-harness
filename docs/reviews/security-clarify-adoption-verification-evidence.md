---
task: clarify-adoption-verification-evidence
status: passed
p0: 0
p1: 0
implementationFiles:
  - docs/adoption/AGENT_BOOTSTRAP.md
  - docs/adoption/AGENT_BOOTSTRAP.zh-CN.md
  - docs/adoption/new-project.md
  - docs/adoption/new-project.zh-CN.md
  - docs/index.html
  - docs/zh-CN/index.html
implementationDigest: 202cdd39a42b23e4802e28596e04b068072672b3a8c5b7becd8d66880648fe57
---

# 澄清 Harness 采用验证分类与 Evidence 规则 Security Review

## 审查范围

独立 Security Reviewer 只读取任务卡、项目契约、原始命令摘要和六个实现文件，未读取普通 Reviewer
结论。审查重点是采用 Agent 的指令信任边界、Evidence 真实性、目标工程所有权和中英文复制提示词的一致性。

## 结论

未发现 P0、P1 或 P2。权威协议逐项区分自动化 Gate、独立只读 Review、人工验收、真实外部环境验证和
明确未验证；机器 Evidence 只适用于目标工程已声明、相关且当前可执行的正式自动化 Gate。
`requiredGates` 保持目标工程可选元数据，规则禁止虚构 Gate、Evidence、命令输出、CI run 和验证结论，
也禁止只为 Evidence 新建工具。流程完整性与静态检查均不能冒充运行时、平台或外部环境验证。

中英文协议、指南、网页摘要与复制提示词保持同一边界；未发现不可信采用材料能够自行授权实施、伪造
验证、绕过用户批准或扩展 Agent 执行能力的路径。

## 验证缺口

最终 `make harness-check` 与 `git diff --check` 均通过。静态结果不证明浏览器复制交互；双语语义由两路
独立只读 Review 核对。本任务不涉及设备或运行时平台验证，也未将这些范围声明为已验证。
