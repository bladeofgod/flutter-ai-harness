---
task: preserve-archived-review-snapshots
status: passed
p0: 0
p1: 0
implementationFiles:
  - .claude/commands/check-release.md
  - .claude/commands/execute-tasks.md
  - .claude/commands/fix-review-findings.md
  - .claude/commands/review-changes.md
  - .claude/commands/review-security.md
  - CLAUDE.md
  - app/lib/src/harness_validator.dart
  - app/lib/src/implementation_digest.dart
  - app/test/implementation_digest_test.dart
  - app/test/fixtures/harness_cases/cases.jsonl
  - app/test/fixtures/harness_fixture_inventory.jsonl
  - app/test/harness_fixture_catalog_test.dart
  - app/test/harness_fixture_inventory_test.dart
  - scripts/quality/test-harness.sh
  - app/test/fixtures/harness_cases/blobs/0332f0ababa948180d775ba874002e7682726f84297fa875821d5e08576105d8.gz
  - app/test/fixtures/harness_cases/blobs/0655c5caa1f649ee3bd1c38ff4f03013430b75c85e4eefed48de689e8148c530.gz
  - app/test/fixtures/harness_cases/blobs/28a30986059270af9f9d22f131bdc67cde3a4cf0d86f6c2f9fccdbabb19a6621.gz
  - app/test/fixtures/harness_cases/blobs/3746d18cd30a598bcf7728abdb2991413f054738086209208d47a56ece1922ff.gz
  - app/test/fixtures/harness_cases/blobs/5b8ddecbfefa7a1f94a9adc054e847acb2fef0e518bd842c7cb5d948c239be8d.gz
  - app/test/fixtures/harness_cases/blobs/5ece4bbf56b2c25d71aa40dcb1f1fd9ebf5cfd285de070d1abe0c8ede557e445.gz
  - app/test/fixtures/harness_cases/blobs/6125a4b3da51bdde4dbeb1150aac31b2b2792415aee12c24c27807006d58f549.gz
  - app/test/fixtures/harness_cases/blobs/72c43cb0d4990f1aff814a951d138e355d0e72358f1c972e4ffacecc4635751d.gz
  - app/test/fixtures/harness_cases/blobs/83ec77f58820953ebf59a678f6002bc75eb77e19229f75e82b6b71c5d88ecdb9.gz
  - app/test/fixtures/harness_cases/blobs/870b946be88d9cc501339a8c3386473f6873a03f25884f987f9fc7793f31a450.gz
  - app/test/fixtures/harness_cases/blobs/925a6d3c5f9b24c789917cca71dec3170b218e93464ff0438f6ee86f067a6577.gz
  - app/test/fixtures/harness_cases/blobs/9aed0d9387509d80bd7182b69117022c87c8fa8302c9cef5f9f6d766f5d03360.gz
  - app/test/fixtures/harness_cases/blobs/b9b7acac2a2adc79c3b099f5c6b8fb806a1dcd7e01281bc6e6b98a08ac833e60.gz
  - app/test/fixtures/harness_cases/blobs/bb741b5661ef0cb64dd736bf924e38f6b91a0e529ee8b62395146e2730853eb4.gz
  - app/test/fixtures/harness_cases/blobs/cf563e375bd88b579132b951e75a56349f6638a69c7aee23f1774be43bd8da18.gz
  - app/test/fixtures/harness_cases/blobs/ecb645e312d1dae30707d5395b520780dbb79e7b043c6b8b89d70faf460ab2ea.gz
  - app/test/fixtures/harness_cases/blobs/f4d34109133af28543c23e47621e02fb4b4b1f0f24570495e286631ac02f35d3.gz
  - app/test/fixtures/harness_cases/blobs/f78967c4f0220c154b7925d26765005ed0e4282cc6de5b858b6e06c6ae9b4302.gz
implementationDigest: ea53b5e48ebbae6df2228aceaee9b91d915ff454d54fb46c9bc12ed40494e57c
---

# 保留归档 Review 快照语义 Security Review

## 首轮发现与修复

- P1：URI 编码、大小写折叠和 Windows ADS/colon 等路径别名可进入实现绑定。已通过共享 canonical
  路径谓词和负向测试修复。
- P1：任务、独立 scope 与修复工作流仍存在覆盖归档报告的入口。已为各报告写入模式增加活动任务、
  canonical scope、目标冲突和归档所有权保护。
- P2：部分 Fixture 符号链接记录了主机临时绝对路径。已改为确定性的相对目标并重新生成 catalog、
  inventory 与 blob。

后续复审发现实现路径仍接受 C1 与 Unicode 双向/格式控制字符，可能产生显示欺骗。最终规则在文件访问
前拒绝所有非可打印 ASCII，并由直接谓词单测覆盖 U+0085、U+2028 和 U+202E。

## 最终结论

独立 Security Reviewer 最终复审未发现 P0、P1 或 P2。摘要 CLI 与 Validator 使用同一实现路径规则；
归档报告只验证安全 metadata，不重新读取历史实现；Review artifact 仍必须是仓库内普通非符号链接文件；
报告写入入口拒绝归档所有权和既有报告冲突；生成 Fixture 未包含真实主机路径。

## 验证缺口

聚焦摘要测试、分析、Harness Fixture、lint、适配同步、`harness-check` 与 `git diff --check` 均有通过
Evidence。仓库级 `make check`/`make test` 仍因本任务范围外的 Media Capture 跨 Runtime golden 漂移
退出 2；Evidence 版本探测显示系统 Dart/Flutter 低于契约版本。两项均保留为全量门禁与环境缺口，不
改写为通过，也不改变本次安全结论。
