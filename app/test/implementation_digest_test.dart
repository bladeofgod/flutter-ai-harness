import 'dart:io';

import 'package:flutter_ai_harness_workspace/src/implementation_digest.dart';
import 'package:test/test.dart';

void main() {
  late Directory root;

  setUp(() {
    root = Directory.systemTemp.createTempSync('implementation digest ');
    final target = File(
      '${root.path}${Platform.pathSeparator}app${Platform.pathSeparator}'
      'lib${Platform.pathSeparator}target.dart',
    );
    target.parent.createSync(recursive: true);
    target.writeAsStringSync('const target = true;\n');
  });

  tearDown(() {
    root.deleteSync(recursive: true);
  });

  test('accepts one concrete canonical repository path', () {
    final first = calculateImplementationDigest(root, const [
      'app/lib/target.dart',
    ]);
    final second = calculateImplementationDigest(root, const [
      'app/lib/target.dart',
    ]);

    expect(first, matches(RegExp(r'^[0-9a-f]{64}$')));
    expect(second, first);
  });

  test('rejects encoded, platform-specific, and ambiguous paths', () {
    const invalidPaths = [
      'docs/%72eviews/security-task.md',
      'docs/reviews/security-task.md',
      'Docs/Reviews/security-task.md',
      'app/lib/target.dart:stream',
      'app/lib/*.dart',
      'app/lib/target.dart\n',
      'app/lib/segment./target.dart',
    ];

    for (final path in invalidPaths) {
      expect(
        () => calculateImplementationDigest(root, [path]),
        throwsA(isA<FormatException>()),
        reason: path,
      );
    }
  });

  test('rejects non-ASCII metadata before filesystem access', () {
    const unsafePaths = [
      'app/lib/target\u0085.dart',
      'app/lib/target\u2028.dart',
      'app/lib/target\u202e.dart',
    ];

    for (final path in unsafePaths) {
      expect(isCanonicalRepositoryRelativePath(path), isFalse, reason: path);
      expect(isCanonicalImplementationPath(path), isFalse, reason: path);
    }
  });

  test('rejects duplicate paths after case folding', () {
    expect(
      () => calculateImplementationDigest(root, const [
        'app/lib/target.dart',
        'APP/lib/target.dart',
      ]),
      throwsA(isA<FormatException>()),
    );
  });
}
