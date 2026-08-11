import 'dart:convert';
import 'dart:io';

import 'package:flutter_ai_harness_workspace/harness_validator.dart';

import '../../test/support/harness_fixture_catalog.dart';

const harnessFixtureFocusUsage =
    'Usage: make harness-test-focus '
    'HARNESS_FIXTURE_CASES=harness-0001[,harness-0002] '
    'HARNESS_FIXTURE_PATHS=docs/reviews/test-evidence[,docs/tasks]';

typedef HarnessFixtureValidator = List<String> Function(Directory root);
typedef HarnessFixtureOutput = void Function(String line);

int runFocusedHarnessFixtures({
  required Directory appRoot,
  required List<String> arguments,
  required HarnessFixtureOutput writeOutput,
  required HarnessFixtureOutput writeError,
  HarnessFixtureValidator? validator,
}) {
  final selectors = _parseSelectors(arguments);
  if (selectors == null) {
    writeError(harnessFixtureFocusUsage);
    return 64;
  }

  late final HarnessFixtureCatalog catalog;
  late final List<HarnessFixtureCase> selected;
  try {
    catalog = HarnessFixtureCatalog.load(appRoot);
    selected = catalog.select(
      caseIds: selectors.caseIds,
      pathPrefixes: selectors.pathPrefixes,
    );
  } on HarnessFixtureSelectionException catch (error) {
    writeError('错误：${error.message}');
    writeError(harnessFixtureFocusUsage);
    return 64;
  } on FormatException catch (error) {
    writeError('错误：${error.message}');
    writeError(harnessFixtureFocusUsage);
    return 64;
  }

  writeOutput(
    '[harness-test-focus] Selected ${selected.length} of '
    '${catalog.cases.length} cases.',
  );
  writeOutput(
    '[harness-test-focus] Selectors: '
    'cases=${selectors.caseIds.isEmpty ? '-' : selectors.caseIds.join(',')}; '
    'paths=${selectors.pathPrefixes.isEmpty ? '-' : selectors.pathPrefixes.join(',')}',
  );
  writeOutput(
    '[harness-test-focus] Cases: ${selected.map((item) => item.id).join(',')}',
  );

  final validate =
      validator ?? (Directory root) => validateHarness(root).diagnostics;
  for (final fixtureCase in selected) {
    final fixture = catalog.materialize(
      fixtureCase,
      label: 'focused ${fixtureCase.id}',
    );
    try {
      final actual = validate(fixture.root);
      if (!_sameOrderedValues(actual, fixtureCase.diagnostics)) {
        writeError(
          '错误：${fixtureCase.id} ${fixtureCase.mutation} diagnostics drifted.',
        );
        writeError('Expected: ${jsonEncode(fixtureCase.diagnostics)}');
        writeError('Actual: ${jsonEncode(actual)}');
        return 1;
      }
    } finally {
      fixture.dispose();
    }
  }

  writeOutput(
    '[harness-test-focus] ${selected.length} focused Harness Fixtures passed.',
  );
  return 0;
}

List<String>? focusedHarnessArgumentsFromEnvironment(
  Map<String, String> environment,
) {
  final arguments = <String>[];
  if (!_appendEnvironmentSelectors(
    arguments,
    '--case',
    environment['HARNESS_FIXTURE_CASES'],
  )) {
    return null;
  }
  if (!_appendEnvironmentSelectors(
    arguments,
    '--path',
    environment['HARNESS_FIXTURE_PATHS'],
  )) {
    return null;
  }
  return arguments;
}

bool _appendEnvironmentSelectors(
  List<String> arguments,
  String option,
  String? raw,
) {
  if (raw == null || raw.isEmpty) {
    return true;
  }
  final values = raw.split(',');
  if (values.any((value) => value.isEmpty || value.trim() != value)) {
    return false;
  }
  for (final value in values) {
    arguments
      ..add(option)
      ..add(value);
  }
  return true;
}

_HarnessFixtureSelectors? _parseSelectors(List<String> arguments) {
  final caseIds = <String>[];
  final pathPrefixes = <String>[];
  for (var index = 0; index < arguments.length; index += 1) {
    final option = arguments[index];
    if (option != '--case' && option != '--path' ||
        index + 1 >= arguments.length) {
      return null;
    }
    final value = arguments[index += 1];
    if (value.isEmpty) {
      return null;
    }
    switch (option) {
      case '--case':
        caseIds.add(value);
      case '--path':
        pathPrefixes.add(value);
    }
  }
  if (caseIds.isEmpty && pathPrefixes.isEmpty) {
    return null;
  }
  return _HarnessFixtureSelectors(caseIds, pathPrefixes);
}

bool _sameOrderedValues(List<String> actual, List<String> expected) =>
    actual.length == expected.length &&
    Iterable<int>.generate(
      actual.length,
    ).every((index) => actual[index] == expected[index]);

final class _HarnessFixtureSelectors {
  const _HarnessFixtureSelectors(this.caseIds, this.pathPrefixes);

  final List<String> caseIds;
  final List<String> pathPrefixes;
}
