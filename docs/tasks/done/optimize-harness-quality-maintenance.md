---
executor: task-executor
platforms: []
workKinds: [harness]
blockedBy: []
securityReview: required
---
# 补齐 Harness 测试执行、待办闭环与 Validator 职责拆分

## 授权与事实来源

用户明确批准优化建议 1–3：补齐根目录测试门禁、维护索引支持后续任务关闭问题、按职责拆分 Harness Validator。
该授权包含实现所需的 Makefile、执行脚本、Validator、权限保护配置、项目契约和本任务新建 Review/Evidence。
用户已验收应用，明确排除原建议 4–5；不修改业务、Native、媒体行为、不处理现有 P2、不新增 UI 自动化。

事实来源：CLAUDE.md、Makefile、scripts/quality/run-tests.sh、scripts/quality/run-harness-tests.sh、
app/test/、app/tool/src/maintenance_index.dart、docs/maintenance-status.md、app/lib/src/harness_validator.dart。

## 实现要求

1. 完整门禁覆盖全部根目录 Dart 测试，包括实现摘要与 Wire 生成器；新增根目录测试不会因固定列表遗漏。
   保留 Harness 聚焦入口与完整 653 个 Legacy Fixture；避免完整门禁重复执行同一测试集。
2. 后续任务通过显式、稳定的 Review 问题标识声明解决关系；只在解决任务已归档、Review 和所需安全 Review
   通过且具有有效证据时关闭待办。不存在、重复、越界或非法引用必须失败；部分关闭、活动任务未完成和旧报告
   缺少新增字段继续具有明确语义。新建关闭记录，不回写任何历史报告；现有 6 项 P2 保持未解决。
3. Validator 按权限/工程配置、任务与证据、Capability、Wire、Media Capture 专用规则等真实职责拆分。
   公开 validateHarness API、校验顺序、诊断文本与顺序保持兼容。共享上下文保持每次校验独立，
   拆出的全部可执行规则保持受保护 ask 范围；同步受影响工具和说明。
4. 新规则以合法 Fixture 的结构化 mutation 测试；不手工编辑生成适配、锁文件、Fixture catalog/blob。

## 验证与交付

- 同批补充测试发现/覆盖、关闭关系的正反例和生命周期、拆分后的权限保护回归。
- 使用 bounded-v1 Gate Evidence 执行聚焦测试、只读格式检查、严格静态分析、make lint。
- 拆分影响整个 Validator，不能可靠收窄已有诊断范围，最终执行无过滤 make harness-test 和 make check。
- 使用独立 harness-reviewer 与 security-reviewer 审查同一冻结候选；修复并复审所有 P0/P1。
- 归档本任务并重新执行 make harness-check；维护索引由生成器更新，旧归档与旧 Evidence 字节保持不变。
- 不 commit、不 push，不安装或运行 Android/iOS App；本次只验证 Harness 改动。
