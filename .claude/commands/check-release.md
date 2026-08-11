---
description: 检查仓库是否满足发版条件，但不执行发布
argument-hint: "[版本号或发布约束]"
---

执行发版就绪检查。用户未明确要求时，不打 Tag、不上传、不发布、不 push。

## 检查项

1. 确认发布范围和基线 Commit。
2. 确认计划任务已完成或显式延后。
3. 确认发布范围内的新任务普通 Review 格式为 `routed-v1`，其 `reviewProfiles` 与任务 `workKinds` 固定映射
   一致，各 Profile 已有完成的独立结论且聚合 P0/P1 清零；既有 legacy 归档报告继续按历史格式兼容。
4. 对声明 `securityReview: required` 的任务确认 `security-<task-slug>.md` 已通过，并由 `make harness-check`
   验证归档快照 metadata、依赖与产物结构。发版检查不要求全部历史 implementationDigest 匹配发布时的
   当前文件，也不把历史快照解释为对后来内容的批准；本次发布范围的安全变化必须由对应的新活动任务、
   Security Review、Evidence 和摘要覆盖。独立代码片段审查不能替代任务报告，未涉及安全边界的
   发布不额外触发。
5. 运行 `make check` 和必要的代码生成同步检查。已有 UI Spec 只做 Schema 一致性检查，不要求 Audit 或 Run 齐全。
6. 只有用户把某个 UI Spec 明确列入本次发布门禁时，才检查其 Audit、实现摘要和用户指定平台的 App Operator 报告；不得从任务卡或 Spec 的存在自动推导该门禁。
7. 存在完整用户旅程或 Plugin/Bridge 改动时，使用 `make integration-test INTEGRATION_DEVICE=<device-id>` 运行集成测试，并构建受影响平台；CI 的 Android/iOS Debug Job 必须通过。
8. 检查 Bridge 契约版本和变更日志。
9. 检查生成产物、依赖锁、发布配置、签名占位和敏感信息扫描。
10. 检查用户可见变化、已知限制和回滚考虑。

## 产物

写报告前把版本解析为匹配 `^[a-z0-9]+(?:[.-][a-z0-9]+)*$` 的 lowercase 单段 token；拒绝斜杠、
反斜杠、空段、`.`、`..`、URI 编码、控制字符和其他可改变路径语义的输入。词法规范化
`docs/reviews/release-<version>.md` 后，必须确认目标仍是 `docs/reviews/` 的直属路径，仓库根和
`docs/reviews/` 都是非符号链接普通目录，且目标不存在。目标已经是文件、目录、符号链接或其他节点时
停止并要求新的版本标识；不得覆盖或追加任何已有任务报告、独立 Review 或历史发版报告。

检查通过后写入 `docs/reviews/release-<version>.md`，包含：

- 每个门禁的通过/失败结论。
- 精确命令证据。
- P0/P1 阻塞项。
- 延后风险和负责人。
- 本地未验证平台。
- 最终建议：可发布、有条件可发布或不可发布。
