import 'dart:io';

import 'src/maintenance_index.dart';

void main(List<String> arguments) {
  final exitCode = runMaintenanceIndex(
    arguments,
    standardOut: stdout,
    standardError: stderr,
  );
  if (exitCode != 0) {
    exit(exitCode);
  }
}
