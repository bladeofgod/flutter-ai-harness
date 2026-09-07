import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:xml/xml.dart';
import 'package:yaml/yaml.dart';

import 'codex_adapters.dart';
import 'implementation_digest.dart';
import 'maintenance_follow_ups.dart';

part 'harness_validation/capability_resource_schema.dart';
part 'harness_validation/capability_schema.dart';
part 'harness_validation/ci.dart';
part 'harness_validation/contract_values.dart';
part 'harness_validation/definitions.dart';
part 'harness_validation/maintenance_resolutions.dart';
part 'harness_validation/media_capture_bounded_copies.dart';
part 'harness_validation/media_capture_capability.dart';
part 'harness_validation/media_capture_capability_operations.dart';
part 'harness_validation/media_capture_capability_resources.dart';
part 'harness_validation/media_capture_capability_shapes.dart';
part 'harness_validation/media_capture_capability_states.dart';
part 'harness_validation/media_capture_golden.dart';
part 'harness_validation/media_capture_hosts.dart';
part 'harness_validation/media_capture_presentation.dart';
part 'harness_validation/media_capture_projection.dart';
part 'harness_validation/media_capture_render_surfaces.dart';
part 'harness_validation/media_capture_streaming_copies.dart';
part 'harness_validation/media_capture_transfer_store.dart';
part 'harness_validation/media_capture_wire.dart';
part 'harness_validation/media_capture_wire_coverage.dart';
part 'harness_validation/media_capture_wire_dispatch.dart';
part 'harness_validation/media_capture_wire_generation.dart';
part 'harness_validation/media_capture_wire_lifecycle.dart';
part 'harness_validation/media_capture_wire_payloads.dart';
part 'harness_validation/media_capture_wire_security.dart';
part 'harness_validation/native_architecture.dart';
part 'harness_validation/permissions.dart';
part 'harness_validation/repository.dart';
part 'harness_validation/reviews.dart';
part 'harness_validation/support.dart';
part 'harness_validation/task_evidence.dart';
part 'harness_validation/tasks.dart';
part 'harness_validation/wire_schema.dart';

/// The immutable outcome of one complete Harness validation run.
final class HarnessValidationResult {
  HarnessValidationResult._(Iterable<String> diagnostics)
    : diagnostics = List.unmodifiable(diagnostics);

  /// Diagnostics in the order produced by the Harness validation phases.
  final List<String> diagnostics;

  /// Whether the repository passed every Harness validation phase.
  bool get isValid => diagnostics.isEmpty;
}

/// Validates [root] without printing or changing process exit state.
HarnessValidationResult validateHarness(Directory root) {
  final checker = _HarnessChecker(root.absolute);
  checker.run();
  return HarnessValidationResult._(checker.errors);
}

/// Validates archived resolution artifacts without requiring unrelated app or
/// tool configuration. The maintenance index shares the same archive rules.
List<String> validateMaintenanceResolutionArtifacts(
  Directory root,
  Iterable<String> taskSlugs,
) {
  final checker = _HarnessChecker(root.absolute);
  for (final slug in taskSlugs.toSet().toList()..sort()) {
    checker._validateMaintenanceResolutionArtifacts(slug);
  }
  return List.unmodifiable(checker.errors);
}

// One checker owns all per-run state. Parts group stateless rules by responsibility;
// their private extensions share this instance without changing phase order.
class _HarnessChecker {
  _HarnessChecker(this.root);

  final Directory root;
  final errors = <String>[];
  final _agents = <String>{};
  final _commands = <String>{};
  final _mcpServers = <String>{};
  final _skills = <String>{};

  void run() {
    if (!_validateClaudePermissionPathNodes()) {
      return;
    }
    _validateJson('.claude/settings.json');
    _validateJson('.mcp.json');
    _validateJson('app/.fvmrc');
    _validateClaudePermissions();
    _validateCiWorkflow();
    _loadMcpServerNames();
    _validateFrontmatter();
    _validateReviewAgentDefinitions();
    _validateCodexAdapters();
    _validateWorkflowReferences();
    _validateTasks();
    _validateNativeArchitectureDocumentation();
    _validateCapabilityContracts();
    _validateWireContracts();
    _validateMarkdownLinks();
    _validateShellSyntax();
    _validateMobileHosts();
    _validateDependencySources();
    _validatePrivatePaths();
  }
}
