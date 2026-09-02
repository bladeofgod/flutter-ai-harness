import 'dart:io';

import 'package:test/test.dart';

import '../tool/src/maintenance_index.dart';

void main() {
  final repositoryRoot = Directory.current.parent;

  test('tracked maintenance index is deterministic and current', () {
    final generated = generateMaintenanceIndex(repositoryRoot);
    final tracked = File.fromUri(
      repositoryRoot.uri.resolve(maintenanceIndexRelativePath),
    );

    expect(tracked.readAsStringSync(), generated);
    expect(generated, contains('| 活动任务 | 0 |'));
    expect(generated, contains('| 待跟进 P2 | 6 |'));
    expect(generated, contains('media-capture-android-export-bridge-adapter'));
    expect(generated, isNot(contains(repositoryRoot.path)));
  });

  test('duplicate Review task slugs are rejected', () {
    final root = Directory.systemTemp.createTempSync('maintenance-index-test.');
    addTearDown(() => root.deleteSync(recursive: true));
    final reviews = Directory.fromUri(root.uri.resolve('docs/reviews/'))
      ..createSync(recursive: true);
    const report = '''---
task: duplicate-task
status: passed
p0: 0
p1: 0
p2: 1
---
# Review

## P2 Follow-up

- Add a regression test.
''';
    File.fromUri(
      reviews.uri.resolve('execute-one.md'),
    ).writeAsStringSync(report);
    File.fromUri(
      reviews.uri.resolve('execute-two.md'),
    ).writeAsStringSync(report);

    expect(
      () => generateMaintenanceIndex(root),
      throwsA(
        isA<FormatException>().having(
          (error) => error.message,
          'message',
          'Review task slug 重复：duplicate-task',
        ),
      ),
    );
  });
}
