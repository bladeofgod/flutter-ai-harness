import 'dart:convert';
import 'dart:io';

import 'package:flutter_ai_harness_workspace/harness_validator.dart';
import 'package:test/test.dart';

import 'support/harness_fixture_catalog.dart';

void main() {
  final catalog = HarnessFixtureCatalog.load(Directory.current.absolute);
  const implementations = {
    'app/lib/src/harness_validation/rule.dart':
        'Edit(app/lib/src/harness_validation/**)',
    'app/lib/src/maintenance_follow_ups.dart':
        'Edit(app/lib/src/maintenance_follow_ups.dart)',
  };

  for (final entry in implementations.entries) {
    test('deployed ${entry.key} requires explicit approval', () {
      final fixture = catalog.materialize(catalog.cases.first);
      addTearDown(fixture.dispose);
      final source = File.fromUri(fixture.root.uri.resolve(entry.key));
      source.parent.createSync(recursive: true);
      source.writeAsStringSync('// Fixture rule implementation.\n');
      final settings = File.fromUri(
        fixture.root.uri.resolve('.claude/settings.json'),
      );
      final document =
          jsonDecode(settings.readAsStringSync()) as Map<String, Object?>;
      final permissions = document['permissions']! as Map<String, Object?>;
      final ask = permissions['ask']! as List<Object?>;
      ask.remove(entry.value);
      settings.writeAsStringSync(jsonEncode(document));

      expect(
        validateHarness(fixture.root).diagnostics,
        contains('.claude/settings.json 缺少受保护配置显式授权规则：${entry.value}'),
      );

      ask.add(entry.value);
      settings.writeAsStringSync(jsonEncode(document));
      expect(validateHarness(fixture.root).diagnostics, isEmpty);
    });
  }

  test('extracted rule symlink fails preflight before reading its target', () {
    final fixture = catalog.materialize(catalog.cases.first);
    addTearDown(fixture.dispose);
    const relative = 'app/lib/src/harness_validation/rule.dart';
    final link = Link.fromUri(fixture.root.uri.resolve(relative));
    link.parent.createSync(recursive: true);
    link.createSync('missing-target');

    expect(validateHarness(fixture.root).diagnostics, [
      '权限控制路径不得包含符号链接或特殊文件：$relative',
    ]);
  });
}
