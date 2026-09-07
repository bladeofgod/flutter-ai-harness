# Harness 校验与维护待办

## 规则所有权

公开 `validateHarness` 入口位于 `app/lib/harness_validator.dart`，实现入口负责创建单次校验上下文和确定性调度。
`app/lib/src/harness_validation/` 按权限与配置、任务/审查/证据、原生架构、Capability、Wire 和 Media Capture
专用规则分组。分组使用同一 Dart library 的私有规则，状态仅属于当前校验实例；不得引入全局可变缓存。

新增规则在所属领域文件维护；通用规则不硬编码新的 Demo 能力。既有 Media Capture 专用规则保留明确分组，
其方法与校验顺序保持兼容。重构必须保持原诊断文本、顺序、CLI 退出码及 653 个 Legacy Catalog 的精确结果。
拆分目录与维护关闭关系解析器都属于受保护 Harness 实现，必须保留显式 ask 权限，不能通过拆文件降低保护级别。

## 根目录测试

`make harness-test` 通过 Dart 的目录发现执行 `app/test/` 下全部 `*_test.dart`，包含工具单测与无过滤的
Harness Catalog。新增测试直接进入完整门禁，无需更新文件列表。`make harness-test-focus` 仍是显式选择
已提交 Catalog Case 的聚焦入口；它不代替最终完整回归。

## 关闭历史 P2

历史 Review 保持不可变。来源任务 `example-source` 的 Execute Review 声明 `p2: 2` 时，稳定引用为
`example-source#p2-1` 与 `example-source#p2-2`，分别对应该报告最终 P2 清单中的第一、第二项。
新任务可声明：

```yaml
resolvesReviewFindings:
  - example-source#p2-1
```

该字段只声明可核验的解决关系，必须配合任务要求、实现和独立 Review 证明修复行为。
来源必须已经归档且具有相匹配的通过 Review。重复引用、自引用、未知来源、越界编号和非法结构会使门禁失败。
同一问题不能同时被多个任务认领。没有该字段的旧任务继续使用既有语义。

活动任务中的关系只表示认领。只有解决任务归档，且其任务范围、`routed-v1` Review、要求的 Security Review
与 `bounded-v1` Gate Evidence 均合法、每个 Gate 的 latest 退出码均为 0 时，索引才将对应问题视为已解决。
可保留有后续成功结果的首次失败证据。后续工作树变更不重新计算历史 Security Review 的实现摘要。

`make maintenance-index` 生成当前视图；`make maintenance-index-check` 只读检查同步性与关闭依据。
部分解决时保留其余问题的原始 ID，避免关闭第一项后把第二项重新编号为第一项或展示已经解决的摘要。
索引展示历史报告中尚未关闭的 P2 数量，不修改历史报告的原始计数。
