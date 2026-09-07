import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:flutter_ai_harness_workspace/harness_validator.dart';
import 'package:flutter_ai_harness_workspace/src/implementation_digest.dart';
import 'package:flutter_ai_harness_workspace/src/maintenance_follow_ups.dart';
import 'package:test/test.dart';

import '../tool/src/maintenance_index.dart';
import 'support/harness_fixture_catalog.dart';

void main() {
  late Directory root;
  setUp(
    () => root = Directory.systemTemp.createTempSync('maintenance-index-test.'),
  );
  tearDown(() => root.deleteSync(recursive: true));

  test('tracked maintenance index is deterministic and current', () {
    final repositoryRoot = Directory.current.parent;
    final generated = generateMaintenanceIndex(repositoryRoot);
    final tracked = _file(repositoryRoot, maintenanceIndexRelativePath);
    expect(tracked.readAsStringSync(), generated);
    expect(generateMaintenanceIndex(repositoryRoot), generated);
    expect(generated, isNot(contains(repositoryRoot.path)));
  });

  test('legacy and active task counts use isolated repository data', () {
    _source(root);
    _write(root, 'docs/tasks/in-progress.md', '# Work in progress\n');
    final generated = generateMaintenanceIndex(root);
    expect(generated, contains('| 活动任务 | 1 |'));
    expect(generated, contains('| 归档任务 | 1 |'));
    expect(generated, contains('| 待跟进 P2 | 2 |'));
    expect(generated, contains('| p2-1, p2-2 |'));
    expect(generated, contains('First legacy follow-up.'));
    expect(generated, isNot(contains('解决任务跟踪')));
  });

  test('duplicate Review task slugs are rejected', () {
    _source(root);
    _write(
      root,
      'docs/reviews/execute-other.md',
      _file(root, 'docs/reviews/execute-source-task.md').readAsStringSync(),
    );
    _expectInvalid(root, 'Review task slug 重复：source-task');
  });

  for (final count in ['-1', 'invalid', 'null', '[2]', '1.5']) {
    test('invalid legacy counts fail without becoming zero: $count', () {
      _source(root);
      _replace(
        root,
        'docs/reviews/execute-source-task.md',
        'p2: 2',
        'p2: $count',
      );
      _expectInvalid(root, 'p2 必须是非负整数');
    });
  }

  test('absent legacy counts continue to mean zero', () {
    _source(root);
    _replace(root, 'docs/reviews/execute-source-task.md', 'p2: 2\n', '');
    expect(generateMaintenanceIndex(root), contains('| 待跟进 P2 | 0 |'));
  });

  test(
    'active resolution tracks a claim without requiring artifacts or closing',
    () {
      _source(root);
      _resolution(root, archived: false);
      final generated = generateMaintenanceIndex(root);
      expect(generated, contains('| 待跟进 P2 | 2 |'));
      expect(generated, contains('[fix-task](tasks/fix-task.md)'));
      expect(generated, contains('处理中，仍计入待跟进'));
    },
  );

  test('archival closes selected IDs and preserves historical bytes', () {
    _source(root);
    final source = _file(root, 'docs/reviews/execute-source-task.md');
    final before = source.readAsBytesSync();
    _resolution(root, archived: false);
    expect(generateMaintenanceIndex(root), contains('| 待跟进 P2 | 2 |'));
    _file(
      root,
      'docs/tasks/fix-task.md',
    ).renameSync(_file(root, 'docs/tasks/done/fix-task.md').path);
    _artifacts(root);
    final generated = generateMaintenanceIndex(root);
    expect(generated, contains('| 待跟进 P2 | 1 |'));
    expect(generated, contains('| p2-2 |'));
    expect(generated, contains('未解决：p2-2；'));
    expect(generated, isNot(contains('First legacy follow-up.')));
    expect(generated, contains('[fix-task](tasks/done/fix-task.md) | 已关闭'));
    expect(source.readAsBytesSync(), before);
    expect(generateMaintenanceIndex(root), generated);
  });

  test('all selected findings close while source Review remains counted', () {
    _source(root);
    _resolution(root, references: '[source-task#p2-1, source-task#p2-2]');
    _artifacts(root);
    final generated = generateMaintenanceIndex(root);
    expect(generated, contains('| 待跟进 P2 | 0 |'));
    expect(generated, contains('| Execute Review | 2 |'));
    expect(generated, contains('当前没有由 Review frontmatter 标记'));
  });

  for (final value in [
    'null',
    '[]',
    'source-task#p2-1',
    '{source-task: p2-1}',
    '[1]',
    '[source-task#p2-0]',
    '[source-task#p2-01]',
    '[source-task#p1-1]',
    '[../source-task#p2-1]',
    '["source-task#p2-1 "]',
    '["source-task#p2-1\\n"]',
  ]) {
    test('rejects invalid resolution structure: $value', () {
      _source(root);
      _resolution(root, archived: false, references: value);
      _expectInvalid(root, 'docs/tasks/fix-task.md');
    });
  }

  for (final input in <({String content, String diagnostic})>[
    (
      content: '---\nresolvesReviewFindings: [\n---\n# Fix\n',
      diagnostic: 'YAML 无效',
    ),
    (
      content: '---\nresolvesReviewFindings: [source-task#p2-1]\n# Fix\n',
      diagnostic: 'frontmatter 未闭合',
    ),
    (
      content:
          '---\nresolvesReviewFindings: [source-task#p2-1]\nresolvesReviewFindings: [source-task#p2-2]\n---\n# Fix\n',
      diagnostic: 'YAML 无效',
    ),
  ]) {
    test('rejects malformed new metadata: ${input.diagnostic}', () {
      _source(root);
      _write(root, 'docs/tasks/fix-task.md', input.content);
      _expectInvalid(root, input.diagnostic);
    });
  }

  for (final reference in [
    'source-task#p2-3',
    'source-task#p2-99999999999999999999999999999999999999',
    'missing-task#p2-1',
    'fix-task#p2-1',
  ]) {
    test('rejects missing, out-of-range, and self references: $reference', () {
      _source(root);
      _resolution(root, archived: false, references: '[$reference]');
      _expectInvalid(root, 'docs/tasks/fix-task.md');
    });
  }

  test('rejects active source tasks even when their Review exists', () {
    _source(root);
    _file(
      root,
      'docs/tasks/done/source-task.md',
    ).renameSync(_file(root, 'docs/tasks/source-task.md').path);
    _resolution(root, archived: false);
    _expectInvalid(root, '来源必须是已归档任务');
  });

  test('rejects repeated references within a task', () {
    _source(root);
    _resolution(
      root,
      archived: false,
      references: '[source-task#p2-1, source-task#p2-1]',
    );
    _expectInvalid(root, '问题引用重复');
  });

  test('rejects multiple active or archived owners of one finding', () {
    _source(root);
    _resolution(root);
    _artifacts(root);
    _resolution(root, slug: 'other-fix', archived: false);
    _expectInvalid(root, '问题引用重复');
  });

  for (final mutation in [
    ('p2: 2', 'p2: "2"'),
    ('p2: 2', 'p2: -1'),
    ('task: source-task', 'task: unrelated-task'),
    ('status: passed', 'status: failed'),
  ]) {
    test('rejects invalid source Review: ${mutation.$2}', () {
      _source(root);
      _resolution(root, archived: false);
      _replace(
        root,
        'docs/reviews/execute-source-task.md',
        mutation.$1,
        mutation.$2,
      );
      _expectInvalid(root, '合法的已通过 Review 计数');
    });
  }

  for (final path in [
    'docs/reviews/execute-fix-task.md',
    'docs/reviews/test-evidence/fix-task.log',
  ]) {
    test('archived resolution requires artifact: $path', () {
      _source(root);
      _resolution(root);
      _artifacts(root);
      _file(root, path).deleteSync();
      _expectInvalid(root, '归档前缺少');
    });
  }

  for (final mutation in <({String from, String to, String diagnostic})>[
    (from: 'status: passed', to: 'status: failed', diagnostic: 'passed'),
    (from: 'p1: 0', to: 'p1: 1', diagnostic: 'P0/P1'),
    (
      from: 'reviewFormat: routed-v1',
      to: 'reviewFormat: old',
      diagnostic: 'routed-v1',
    ),
    (
      from: 'reviewProfiles: [harness-reviewer]',
      to: 'reviewProfiles: [code-reviewer]',
      diagnostic: 'reviewProfiles',
    ),
    (from: '## harness-reviewer', to: '## Summary', diagnostic: 'Reviewer 分节'),
    (
      from: 'ownerProfile: harness-reviewer',
      to: 'Owner: harness-reviewer',
      diagnostic: 'ownerProfile',
    ),
  ]) {
    test('invalid closing Review cannot close: ${mutation.diagnostic}', () {
      _source(root);
      _resolution(root);
      _artifacts(root);
      _replace(
        root,
        'docs/reviews/execute-fix-task.md',
        mutation.from,
        mutation.to,
      );
      _expectInvalid(root, mutation.diagnostic);
    });
  }

  test('legacy closing Review cannot bypass routed Review requirements', () {
    _source(root);
    _resolution(root);
    _artifacts(root);
    _write(
      root,
      'docs/reviews/execute-fix-task.md',
      '---\ntask: fix-task\nstatus: passed\np0: 0\np1: 0\np2: 0\n---\n# Legacy review\n',
    );
    _expectInvalid(root, 'routed-v1');
  });

  test('invalid bounded Evidence cannot close', () {
    _source(root);
    _resolution(root);
    _artifacts(root);
    _replace(
      root,
      'docs/reviews/test-evidence/fix-task.log',
      'Summary output bytes: 7',
      'Summary output bytes: 1',
    );
    _expectInvalid(root, 'summary 计数与内容不一致');
  });

  test('legacy Evidence cannot close', () {
    _source(root);
    _resolution(root);
    _artifacts(root);
    _write(root, 'docs/reviews/test-evidence/fix-task.log', 'Exit code: 0\n');
    _expectInvalid(root, 'bounded-v1 Gate');
  });

  test('a failed latest gate cannot close', () {
    _source(root);
    _resolution(root);
    _artifacts(root);
    _replace(
      root,
      'docs/reviews/test-evidence/fix-task.log',
      'Exit code: 0',
      'Exit code: 1',
    );
    _expectInvalid(root, 'latest');
  });

  test('Security Review is required when requested by closing task', () {
    _source(root);
    _resolution(root, securityRequired: true);
    _artifacts(root);
    _expectInvalid(root, '缺少 Security Review');
    _securityReview(root);
    expect(generateMaintenanceIndex(root), contains('| 待跟进 P2 | 1 |'));
  });

  test('Security Review binding rejects unsafe implementation paths', () {
    _source(root);
    _resolution(root, securityRequired: true);
    _artifacts(root);
    _securityReview(root);
    _replace(
      root,
      'docs/reviews/security-fix-task.md',
      '[implementation.dart]',
      '[../outside.dart]',
    );
    _expectInvalid(root, '规范的仓库相对');
  });

  test(
    'archived Security digest is not compared to later implementation bytes',
    () {
      _source(root);
      _resolution(root, securityRequired: true);
      _artifacts(root);
      _securityReview(root);
      _write(root, 'implementation.dart', '// Changed by a subsequent task.\n');
      expect(generateMaintenanceIndex(root), contains('| 待跟进 P2 | 1 |'));
    },
  );

  for (final path in [
    'docs/reviews/execute-source-task.md',
    'docs/tasks/done/source-task.md',
    'docs/tasks/done/fix-task.md',
    'docs/reviews/execute-fix-task.md',
    'docs/reviews/test-evidence/fix-task.log',
  ]) {
    test('rejects symbolic link input: $path', () {
      _source(root);
      _resolution(root);
      _artifacts(root);
      final file = _file(root, path);
      final moved = File('${file.path}.original');
      file.renameSync(moved.path);
      Link(file.path).createSync(moved.path);
      _expectInvalid(root, '非符号链接');
    });
  }

  test('rejects symbolic links in ancestors before listing', () {
    _source(root);
    final reviews = Directory.fromUri(root.uri.resolve('docs/reviews'));
    final moved = Directory.fromUri(root.uri.resolve('saved-reviews'));
    reviews.renameSync(moved.path);
    Link(reviews.path).createSync(moved.path);
    _expectInvalid(root, '非符号链接');
  });

  test(
    'rejects a special input node without reading or blocking',
    () {
      _source(root);
      final file = _file(root, 'docs/reviews/execute-source-task.md');
      file.deleteSync();
      expect(Process.runSync('mkfifo', [file.path]).exitCode, 0);
      _expectInvalid(root, '非符号链接');
    },
    skip: Platform.isWindows ? 'FIFO is a POSIX input boundary.' : false,
  );

  test('shared safe-file API rejects aliases and traversal', () {
    _source(root);
    expect(isRegularMaintenanceRepositoryFile(root, '../outside.md'), isFalse);
    expect(
      isRegularMaintenanceRepositoryFile(
        root,
        'docs/../docs/tasks/done/source-task.md',
      ),
      isFalse,
    );
    expect(
      isRegularMaintenanceRepositoryFile(
        root,
        'docs/tasks/done/source-task.md',
      ),
      isTrue,
    );
  });

  test(
    'full Harness validation enforces reference and archive lifecycle rules',
    () {
      final catalog = HarnessFixtureCatalog.load(Directory.current);
      final fixture = catalog.materialize(catalog.cases.first);
      addTearDown(fixture.dispose);
      final fixtureRoot = fixture.root;
      expect(validateHarness(fixtureRoot).diagnostics, isEmpty);

      _write(fixtureRoot, 'docs/tasks/done/source-task.md', '''---
executor: task-executor
platforms: []
workKinds: [harness]
blockedBy: []
---
# Historical follow-ups
''');
      _artifacts(fixtureRoot, slug: 'source-task', p2: 2);
      _resolution(fixtureRoot, archived: false);
      expect(validateHarness(fixtureRoot).diagnostics, isEmpty);

      _replace(
        fixtureRoot,
        'docs/tasks/fix-task.md',
        'source-task#p2-1',
        'source-task#p2-3',
      );
      expect(validateHarness(fixtureRoot).diagnostics, [
        'docs/tasks/fix-task.md 的 Review 问题引用不存在或越界：source-task#p2-3',
      ]);

      _replace(
        fixtureRoot,
        'docs/tasks/fix-task.md',
        'source-task#p2-3',
        'source-task#p2-1',
      );
      _file(
        fixtureRoot,
        'docs/tasks/fix-task.md',
      ).renameSync(_file(fixtureRoot, 'docs/tasks/done/fix-task.md').path);
      _artifacts(fixtureRoot);
      expect(validateHarness(fixtureRoot).diagnostics, isEmpty);
      _replace(
        fixtureRoot,
        'docs/reviews/test-evidence/fix-task.log',
        'Exit code: 0',
        'Exit code: 1',
      );
      expect(validateHarness(fixtureRoot).diagnostics, [
        'docs/reviews/test-evidence/fix-task.log 的每个 Gate latest 必须成功才能关闭维护问题',
      ]);
    },
  );
}

void _source(Directory root) {
  _write(root, 'docs/tasks/done/source-task.md', '# Legacy task\n');
  _write(root, 'docs/reviews/execute-source-task.md', '''---
task: source-task
status: passed
p0: 0
p1: 0
p2: 2
---
# Legacy Review

## P2 Follow-up

- First legacy follow-up.
- Second legacy follow-up.
''');
}

void _resolution(
  Directory root, {
  String slug = 'fix-task',
  bool archived = true,
  String references = '[source-task#p2-1]',
  bool securityRequired = false,
}) {
  _write(root, 'docs/tasks/${archived ? 'done/' : ''}$slug.md', '''---
executor: task-executor
platforms: []
workKinds: [harness]
blockedBy: []
resolvesReviewFindings: $references
${securityRequired ? 'securityReview: required\n' : ''}---
# Fix the selected historical follow-up
''');
}

void _artifacts(Directory root, {String slug = 'fix-task', int p2 = 0}) {
  _write(root, 'docs/reviews/execute-$slug.md', '''---
task: $slug
status: passed
p0: 0
p1: 0
p2: $p2
reviewFormat: routed-v1
reviewProfiles: [harness-reviewer]
---
# Review

## harness-reviewer

ownerProfile: harness-reviewer

The fixture follow-up is covered.
''');
  _write(
    root,
    'docs/reviews/test-evidence/$slug.log',
    '''Evidence format: bounded-v1
Gate: focused-test
Attempt: latest

## Command

`dart test test/example_test.dart`

## Tool Versions

```text
Dart 3.11.0
```

## Result

Exit code: 0
Output SHA-256: ${sha256.convert(utf8.encode('passed\n'))}
Original output bytes: 7
Original output lines: 1
Summary output bytes: 7
Summary output lines: 1
Truncated: no
Selection: success-stable-lines-v1

## Output Summary

```text
passed

```
''',
  );
}

void _securityReview(Directory root) {
  _write(root, 'implementation.dart', '// Fixture implementation.\n');
  final digest = calculateImplementationDigest(root, ['implementation.dart']);
  _write(root, 'docs/reviews/security-fix-task.md', '''---
task: fix-task
status: passed
p0: 0
p1: 0
p2: 0
implementationFiles: [implementation.dart]
implementationDigest: $digest
---
# Security Review

The fixture input boundary is covered.
''');
}

void _expectInvalid(Directory root, String diagnostic) {
  expect(
    () => generateMaintenanceIndex(root),
    throwsA(
      isA<FormatException>().having(
        (error) => error.message,
        'diagnostic',
        contains(diagnostic),
      ),
    ),
  );
}

File _file(Directory root, String path) => File.fromUri(root.uri.resolve(path));
void _write(Directory root, String path, String content) {
  final file = _file(root, path);
  file.parent.createSync(recursive: true);
  file.writeAsStringSync(content);
}

void _replace(Directory root, String path, String from, String to) {
  final file = _file(root, path);
  file.writeAsStringSync(file.readAsStringSync().replaceFirst(from, to));
}
