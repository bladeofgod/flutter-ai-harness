---
task: add-focused-harness-fixture-execution
status: passed
p0: 0
p1: 0
implementationFiles:
  - Makefile
  - CLAUDE.md
  - .claude/commands/execute-tasks.md
  - .claude/commands/fix-review-findings.md
  - app/test/support/harness_fixture_catalog.dart
  - app/tool/harness_fixture_check.dart
  - app/tool/src/harness_fixture_focus.dart
  - app/test/harness_fixture_focus_test.dart
  - scripts/quality/run-harness-tests.sh
implementationDigest: 268b8831f06e5378654c92592ed44e11117b37e5a1b29a37d6b09259a669b0c5
---

# 增加按影响面执行的 Harness Fixture 门禁 - Security Review

最终结论：P0、P1、P2 均为 0。

本次独立审查覆盖聚焦选择器的外部输入、仓库路径边界、进程输出、完整与聚焦入口隔离，以及 Agent 工作流
能力变化。聚焦入口要求显式 selector，拒绝缺失、未知、零匹配、绝对路径、反斜杠、`.`/`..` 路径段和
控制字符；完整入口不读取聚焦变量，不能把空跑或局部结果冒充全量成功。

首轮审查发现攻击者可控 selector 中的控制字符可能污染终端或 Evidence 输出。修复将错误中的输入通过
`jsonEncode` 形成单行转义文本，并拒绝 C0/C1、行分隔符及完整 Unicode `Bidi_Control` 集合；进程边界测试
验证换行不会形成伪造输出。首次修复漏掉 U+061C、U+200E、U+200F，补齐实现和回归样本后增量复审清零。

验证依赖调用工作流采集的 bounded Evidence：聚焦单测、34 条路径聚焦 Fixture、静态分析、Adapter、lint、
Harness 结构检查、diff 检查及最终 653 条全量 Harness Gate 均以 exit 0 通过。Reviewer 保持只读，未自行
执行命令，也未获得写入、网络、提交或发布能力。
