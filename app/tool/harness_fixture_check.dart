import 'dart:io';

import 'src/harness_fixture_focus.dart';

void main(List<String> arguments) {
  final environmentArguments = focusedHarnessArgumentsFromEnvironment(
    Platform.environment,
  );
  if (environmentArguments == null ||
      arguments.isNotEmpty && environmentArguments.isNotEmpty) {
    stderr.writeln(harnessFixtureFocusUsage);
    exitCode = 64;
    return;
  }

  exitCode = runFocusedHarnessFixtures(
    appRoot: Directory.current.absolute,
    arguments: arguments.isEmpty ? environmentArguments : arguments,
    writeOutput: stdout.writeln,
    writeError: stderr.writeln,
  );
}
