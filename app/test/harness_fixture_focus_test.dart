import 'dart:io';

import 'package:flutter_ai_harness_workspace/harness_validator.dart';
import 'package:test/test.dart';

import '../tool/src/harness_fixture_focus.dart';
import 'support/harness_fixture_catalog.dart';

void main() {
  final appRoot = Directory.current.absolute;
  final catalog = HarnessFixtureCatalog.load(appRoot);

  group('Harness Fixture focused selection', () {
    test('selects one or multiple explicit cases in catalog order', () {
      final selected = catalog.select(
        caseIds: const ['harness-0524', 'harness-0001'],
      );

      expect(
        selected.map((fixtureCase) => fixtureCase.id),
        orderedEquals(['harness-0001', 'harness-0524']),
      );
    });

    test('selects path mutations without source-line inference', () {
      const path = 'docs/reviews/test-evidence';
      final selected = catalog.select(pathPrefixes: const [path]);
      final expected = catalog.cases.where((item) => item.touchesPath(path));

      expect(selected, isNotEmpty);
      expect(selected.length, lessThan(catalog.cases.length));
      expect(
        selected.map((item) => item.id),
        orderedEquals(expected.map((item) => item.id)),
      );
    });

    test('matches parent prefixes and exact mutated file paths', () {
      const evidenceDirectory = 'docs/reviews/test-evidence';
      const evidenceFile = 'docs/reviews/test-evidence/complete-task.log';
      final parent = catalog.select(pathPrefixes: const ['docs/reviews']);
      final directory = catalog.select(pathPrefixes: const [evidenceDirectory]);
      final file = catalog.select(pathPrefixes: const [evidenceFile]);

      expect(
        parent.map((item) => item.id),
        containsAll(directory.map((item) => item.id)),
      );
      expect(file, isNotEmpty);
      expect(
        file.map((item) => item.id),
        orderedEquals(
          catalog.cases
              .where((item) => item.touchesPath(evidenceFile))
              .map((item) => item.id),
        ),
      );
    });

    test('unions and deduplicates case and path selectors', () {
      const id = 'harness-0524';
      final byPath = catalog.select(
        pathPrefixes: const ['docs/reviews/test-evidence'],
      );
      expect(byPath.map((item) => item.id), contains(id));

      final selected = catalog.select(
        caseIds: const [id, id],
        pathPrefixes: const ['docs/reviews/test-evidence'],
      );

      expect(selected.length, byPath.length);
      expect(selected.where((item) => item.id == id), hasLength(1));
    });

    test('rejects missing, malformed, unknown, and zero-match selectors', () {
      expect(
        () => catalog.select(),
        throwsA(isA<HarnessFixtureSelectionException>()),
      );
      expect(
        () => catalog.select(caseIds: const ['harness-1']),
        throwsA(isA<HarnessFixtureSelectionException>()),
      );
      expect(
        () => catalog.select(caseIds: const ['harness-9999']),
        throwsA(isA<HarnessFixtureSelectionException>()),
      );
      expect(
        () => catalog.select(pathPrefixes: const ['missing/path']),
        throwsA(isA<HarnessFixtureSelectionException>()),
      );
    });

    test('rejects unsafe path selectors', () {
      for (final path in const [
        '/docs/reviews',
        'docs\\reviews',
        'docs/./reviews',
        'docs/../reviews',
        'docs//reviews',
        'docs/\nreviews',
        'docs/\rreviews',
        'docs/\x1breviews',
        'docs/\u061creviews',
        'docs/\u200ereviews',
        'docs/\u200freviews',
        'docs/\u202ereviews',
      ]) {
        expect(
          () => catalog.select(pathPrefixes: [path]),
          throwsA(isA<FormatException>()),
          reason: path,
        );
      }
    });

    test('materializes an explicit valid base for a domain mutation', () {
      final fixture = catalog.materializeCase(
        'harness-0001',
        label: 'focused domain mutation',
      );
      addTearDown(fixture.dispose);
      File.fromUri(fixture.root.uri.resolve('.mcp.json')).deleteSync();

      final result = validateHarness(fixture.root);

      expect(result.isValid, isFalse);
      expect(result.diagnostics, contains('缺少 JSON 配置：.mcp.json'));
    });
  });

  group('Harness Fixture focused runner', () {
    test('runs a selected case through the complete Validator', () {
      final output = <String>[];
      final errors = <String>[];

      final result = runFocusedHarnessFixtures(
        appRoot: appRoot,
        arguments: const ['--case', 'harness-0001'],
        writeOutput: output.add,
        writeError: errors.add,
      );

      expect(result, 0);
      expect(errors, isEmpty);
      expect(output.first, contains('Selected 1 of 653 cases'));
      expect(
        output[1],
        '[harness-test-focus] Selectors: cases=harness-0001; paths=-',
      );
      expect(output.last, contains('1 focused Harness Fixtures passed'));
    });

    test('fails when a selected case diagnostic drifts', () {
      final errors = <String>[];

      final result = runFocusedHarnessFixtures(
        appRoot: appRoot,
        arguments: const ['--case', 'harness-0001'],
        writeOutput: (_) {},
        writeError: errors.add,
        validator: (_) => const ['unexpected diagnostic'],
      );

      expect(result, 1);
      expect(errors.first, contains('harness-0001'));
      expect(errors, anyElement(startsWith('Expected:')));
      expect(errors, anyElement(startsWith('Actual:')));
    });

    test('returns usage before validation for invalid selectors', () {
      var validations = 0;
      final errors = <String>[];

      final result = runFocusedHarnessFixtures(
        appRoot: appRoot,
        arguments: const ['--path', '../outside'],
        writeOutput: (_) {},
        writeError: errors.add,
        validator: (_) {
          validations += 1;
          return const [];
        },
      );

      expect(result, 64);
      expect(validations, 0);
      expect(errors.last, harnessFixtureFocusUsage);
    });

    test('CLI fails closed when selectors are absent or unknown', () async {
      final absent = await _runCli(appRoot);
      final unknown = await _runCli(
        appRoot,
        environment: const {'HARNESS_FIXTURE_CASES': 'harness-9999'},
      );

      expect(absent.exitCode, 64);
      expect(absent.stdout, isEmpty);
      expect(absent.stderr, contains(harnessFixtureFocusUsage));
      expect(unknown.exitCode, 64);
      expect(unknown.stdout, isEmpty);
      expect(unknown.stderr, contains('Unknown Harness Fixture'));
    });

    test('CLI escapes rejected selector controls on one line', () async {
      final result = await _runCli(
        appRoot,
        environment: const {'HARNESS_FIXTURE_PATHS': 'docs/\nforged-output'},
      );

      expect(result.exitCode, 64);
      expect(result.stdout, isEmpty);
      expect(result.stderr, contains(r'docs/\nforged-output'));
      expect(result.stderr, isNot(contains('docs/\nforged-output')));
    });
  });
}

Future<ProcessResult> _runCli(
  Directory appRoot, {
  Map<String, String> environment = const {},
}) => Process.run(
  Platform.resolvedExecutable,
  ['run', 'tool/harness_fixture_check.dart'],
  workingDirectory: appRoot.path,
  environment: {
    'HARNESS_FIXTURE_CASES': '',
    'HARNESS_FIXTURE_PATHS': '',
    ...environment,
  },
);
