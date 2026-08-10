---
executor: task-executor
platforms: []
workKinds: [harness, documentation]
blockedBy: []
securityReview: required
---

# 保留归档 Review 的任务快照语义

## 输入与事实来源

- 用户确认：任务 A 的 Review、Security Review 和 Evidence 是 A 完成时的历史快照；后续任务 B 修改
  同一实现文件时，不应要求 A 的快照继续匹配当前工作树，也不应回写 A 的历史报告。
- 当前 Harness Validator 会对每份已归档任务的 Security Review 重新读取 `implementationFiles` 的当前
  内容并比较 `implementationDigest`，因此后续合法迭代会让历史任务错误失效。
- Security Review 工作流已经能在当前任务归档前计算最终实现摘要；该归档前约束与归档后的历史快照
  校验需要明确分离。

## 目标

- 让 Security Review 在所属任务归档前绑定该任务的最终实现快照。
- 任务归档后，`harness-check` 只校验快照元数据、报告状态、依赖与证据结构，不再用当前文件内容重新
  认证历史摘要。
- 保留 `implementationFiles` 的安全路径约束与 `implementationDigest` 的格式约束。
- 同步权威契约、执行、安全审查与发版检查文案，并以回归 Fixture 固化行为。

## 非目标

- 不刷新、重写或重新审查任何历史任务的 Security Review。
- 不移除任务归档前计算摘要与重新审查最终改动的要求。
- 不新增全局“当前 HEAD 安全覆盖”系统，也不把历史快照解释为当前实现认证。
- 不改变 UI Spec/Audit 的独立摘要生命周期。

## 实现要求

1. 修改 `app/lib/src/harness_validator.dart` 的常规归档校验：归档任务仍要求固定的 Security Review
   报告、正确 task slug、通过状态、P0/P1 为 0、非空且无重复的
   `implementationFiles` 和小写 SHA-256 `implementationDigest`，但不再读取当前实现或比较当前摘要。
2. `app/lib/src/implementation_digest.dart` 与 Validator 共用同一套规范仓库路径规则；
   `implementationFiles` 拒绝绝对路径、反斜杠、`.`/`..`/空路径段、URI 编码、控制字符、Windows
   colon/ADS、glob、大小写别名重复、Review 报告自身和大小写折叠后位于 `docs/reviews/` 的路径，以及
   其他可造成仓库逃逸或 metadata 歧义的形式；归档后只校验字符串，不要求这些历史实现路径继续存在。
3. `implementationDigest` 继续表示报告中相对路径与任务完成时文件字节的确定性摘要。不新增持续认证
   当前文件的字段，不用通配符、空摘要、Commit 猜测或忽略非法路径放宽门禁。
4. 修改 `scripts/quality/test-harness.sh`：将“归档后实现变化导致失败”的用例改为应通过，并覆盖归档
   报告缺少绑定、重复/绝对/点段/反斜杠/自引用路径和非法摘要仍失败；通过现有 capture 流程同步参数化
   Fixture catalog 与 inventory。
5. 修改 `CLAUDE.md`、`.claude/commands/execute-tasks.md`、`.claude/commands/review-security.md`、
   `.claude/commands/review-changes.md`、`.claude/commands/fix-review-findings.md` 和
   `.claude/commands/check-release.md`，明确归档前最终绑定、归档后不可变历史快照、后续任务独立负责其
   Review/Evidence，以及 review、security review、修复、release/harness-check 都不回写历史报告；
   报告写入入口必须拒绝归档任务路径和与归档报告冲突的独立 scope。
6. 运行仓库生成命令同步受影响的 `.agents/skills/` 与 `.codex/agents/` 薄适配，不手工编辑生成文件或
   复制事实源正文。源 frontmatter 未变化导致适配内容不变时，用同步检查证明无漂移，不制造无意义 churn。
7. 保留其他摘要校验行为，不放宽 Wire/Capability Schema 或 UI Spec/Audit 的当前实现绑定规则。

## 同时编写的测试与检查

- 回归：归档任务的实现文件随后被修改或删除时，历史 Security Review 仍通过 Harness 流程检查。
- 负向：归档快照缺少绑定、重复路径、Review 自引用、不规范或逃逸路径、非法摘要格式仍失败；报告
  artifact 本身继续由现有流程校验。
- 摘要函数单测直接覆盖 URI 编码、控制字符、Windows colon/ADS、glob 和大小写别名重复；Shell
  Fixture 覆盖大小写折叠后的 `docs/reviews/` 保留路径。
- legacy inventory 与生成的参数化 Catalog 一一对应，不手工伪造 Fixture。
- 运行聚焦 Harness 测试及完整门禁，使用现有 Evidence 采集器记录本任务结果，不改写历史 Evidence。
- 完成独立正确性 Review 和 Security Review；后者在本任务归档前绑定最终实现，归档后成为本规则保护
  的快照。

## 验收标准

- 后续任务修改共享文件不会使既有归档任务失败，也不需要更新既有 Review。
- 当前任务在归档前仍必须以最终实现文件生成 Security Review 摘要；归档后摘要作为历史证明保留。
- `harness-check` 能拒绝缺失、重复、自引用、路径不安全或摘要格式非法的快照元数据。
- 权威契约、Claude 工作流、生成的 Codex adapters 与测试语义一致。
- 现有 `docs/reviews/security-*.md` 内容保持 byte-for-byte 不变；本任务只新增自己的报告与 Evidence。
- 所有适用门禁通过，正确性与安全 Review 无未解决 P0/P1。

## 验证命令

```bash
make codex-adapters
make format
make analyze
make codex-adapters-check
make harness-test
make lint
make harness-check
make check
git diff --check
```

实现只新增本任务对应的执行产物：

- `docs/reviews/execute-preserve-archived-review-snapshots.md`
- `docs/reviews/security-preserve-archived-review-snapshots.md`
- `docs/reviews/test-evidence/preserve-archived-review-snapshots.log`

## 平台与环境限制

本任务只修改 Dart Harness、Shell Fixture、生成的参数化 Fixture/适配和工作流文档，不涉及 Flutter、
Android 或 iOS 运行时，不需要设备、Xcode、Android SDK、Figma MCP 或 Marionette。

## 待决事项

无。快照语义已经由用户确认，实施与复审已完成。
