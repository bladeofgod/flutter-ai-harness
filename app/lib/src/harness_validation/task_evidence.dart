part of '../harness_validator.dart';

const _boundedEvidenceMaxFileBytes = 524288;

const _boundedEvidenceMaxFileLines = 4800;

const _boundedEvidenceMaxRecordBytes = 65536;

const _boundedEvidenceMaxRecordLines = 600;

/// Completed task artifacts and bounded Gate Evidence records.
extension _HarnessTaskEvidence on _HarnessChecker {
  void _validateCompletedTaskArtifacts(
    File task,
    String slug, {
    required bool requiresSecurityReview,
    required List<String>? workKinds,
    required bool allowLegacyReview,
    required bool allowLegacyEvidence,
  }) {
    final basename = _basename(task.path).replaceFirst(RegExp(r'\.md$'), '');
    _validatePassedTaskReview(
      task,
      slug,
      'docs/reviews/execute-$basename.md',
      label: 'Review',
      expectedReviewProfiles: workKinds == null
          ? null
          : _reviewProfilesFor(workKinds),
      allowLegacyReview: allowLegacyReview,
    );
    if (requiresSecurityReview) {
      _validatePassedTaskReview(
        task,
        slug,
        'docs/reviews/security-$basename.md',
        label: 'Security Review',
        requireImplementationBinding: true,
      );
    }

    final evidencePath = 'docs/reviews/test-evidence/$basename.log';
    final evidence = _file(evidencePath);
    final evidenceType = FileSystemEntity.typeSync(
      evidence.path,
      followLinks: false,
    );
    if (evidenceType == FileSystemEntityType.notFound) {
      errors.add('${_relative(task)} 归档前缺少测试证据：$evidencePath');
    } else if (!_isRegularRepositoryFile(evidencePath)) {
      errors.add('$evidencePath 必须是仓库内普通非符号链接文件');
    } else {
      final content = evidence.readAsStringSync();
      if (!RegExp(r'^Exit code: -?\d+$', multiLine: true).hasMatch(content)) {
        errors.add('$evidencePath 缺少命令退出码');
      }
      if (content.contains('Evidence format: bounded-v1')) {
        _validateBoundedEvidence(
          evidencePath,
          content,
          requireGateMode: !allowLegacyEvidence,
        );
      } else if (!allowLegacyEvidence) {
        errors.add('$evidencePath 的新任务证据必须使用 bounded-v1 Gate 模式');
      }
    }
  }

  void _validateBoundedEvidence(
    String path,
    String content, {
    required bool requireGateMode,
  }) {
    if (utf8.encode(content).length > _boundedEvidenceMaxFileBytes ||
        _evidenceLineCount(content) > _boundedEvidenceMaxFileLines) {
      errors.add('$path 超过有界证据整文件上限');
      return;
    }
    final records = content
        .split(RegExp(r'(?=^Evidence format: bounded-v1$)', multiLine: true))
        .where((record) => record.trim().isNotEmpty)
        .toList(growable: false);
    _validateGateEvidenceStructure(
      path,
      records,
      requireGateMode: requireGateMode,
    );
    for (var index = 0; index < records.length; index += 1) {
      final record = records[index];
      final label = '$path 第 ${index + 1} 条命令';
      if (!record.startsWith('Evidence format: bounded-v1\n') ||
          utf8.encode(record).length > _boundedEvidenceMaxRecordBytes ||
          _evidenceLineCount(record) > _boundedEvidenceMaxRecordLines) {
        errors.add('$label 的格式或单命令上限无效');
        continue;
      }
      final requiredSections = <RegExp>[
        RegExp(r'^## Command$', multiLine: true),
        RegExp(r'^## Tool Versions$', multiLine: true),
        RegExp(r'^## Result$', multiLine: true),
        RegExp(r'^## Output Summary$', multiLine: true),
      ];
      final sections = _evidenceResultSections(record);
      final requiredMetadata = <RegExp>[
        RegExp(r'^Exit code: (-?\d+)$', multiLine: true),
        RegExp(r'^Output SHA-256: ([0-9a-f]{64})$', multiLine: true),
        RegExp(r'^Original output bytes: (\d+)$', multiLine: true),
        RegExp(r'^Original output lines: (\d+)$', multiLine: true),
        RegExp(r'^Summary output bytes: (\d+)$', multiLine: true),
        RegExp(r'^Summary output lines: (\d+)$', multiLine: true),
        RegExp(r'^Truncated: (yes|no)$', multiLine: true),
        RegExp(
          r'^Selection: (success-stable-lines-v1|failure-root-context-v1)$',
          multiLine: true,
        ),
      ];
      if (requiredSections.any((pattern) => !pattern.hasMatch(record)) ||
          sections == null ||
          requiredMetadata.any(
            (pattern) => pattern.allMatches(sections.result).length != 1,
          )) {
        errors.add('$label 缺少 bounded evidence 必填段或 metadata');
        continue;
      }
      final outputMatch = RegExp(
        r'^## Output Summary\n\n```text\n([\s\S]*?)\n```\s*$',
        multiLine: true,
      ).firstMatch(sections.output);
      if (outputMatch == null) {
        errors.add('$label 的 Output Summary 无效');
        continue;
      }
      final output = outputMatch.group(1)!;
      final declaredBytes = int.parse(
        RegExp(
          r'^Summary output bytes: (\d+)$',
          multiLine: true,
        ).firstMatch(sections.result)!.group(1)!,
      );
      final declaredLines = int.parse(
        RegExp(
          r'^Summary output lines: (\d+)$',
          multiLine: true,
        ).firstMatch(sections.result)!.group(1)!,
      );
      if (utf8.encode(output).length != declaredBytes ||
          _evidenceLineCount(output) != declaredLines) {
        errors.add('$label 的 summary 计数与内容不一致');
      }
      if (RegExp(
            r'^Truncated: yes$',
            multiLine: true,
          ).hasMatch(sections.result) &&
          !output.contains('use the redacted CI artifact for full output')) {
        errors.add('$label 缺少显式 truncation marker');
      }
    }
  }

  void _validateGateEvidenceStructure(
    String path,
    List<String> records, {
    required bool requireGateMode,
  }) {
    final gateMode = records.any(
      (record) => RegExp(
        r'^Gate:|^Attempt:',
        multiLine: true,
      ).hasMatch(_evidenceRecordHeader(record)),
    );
    if (!gateMode) {
      if (requireGateMode) {
        errors.add('$path 的新任务证据必须使用 bounded-v1 Gate 模式');
      }
      return;
    }

    final groups = <String, List<({String attempt, int? exitCode})>>{};
    final order = <String>[];
    for (var index = 0; index < records.length; index += 1) {
      final record = records[index];
      final label = '$path 第 ${index + 1} 条命令';
      final header = _evidenceRecordHeader(record);
      final gates = RegExp(
        r'^Gate: (.*)$',
        multiLine: true,
      ).allMatches(header).map((match) => match.group(1)!).toList();
      final attempts = RegExp(
        r'^Attempt: (.*)$',
        multiLine: true,
      ).allMatches(header).map((match) => match.group(1)!).toList();
      if (gates.length != 1 || attempts.length != 1) {
        errors.add('$label 必须且只能声明一个 Gate 和 Attempt，且不得混用 legacy 格式');
        continue;
      }
      final gate = gates.single;
      final attempt = attempts.single;
      if (!RegExp(r'^[a-z0-9]+(?:-[a-z0-9]+)*$').hasMatch(gate)) {
        errors.add('$label 的 Gate ID 必须是 canonical lowercase kebab-case');
      }
      if (!const {'first-failure', 'latest'}.contains(attempt)) {
        errors.add('$label 的 Attempt 必须是 first-failure 或 latest');
      }
      if (groups.containsKey(gate) && order.last != gate) {
        errors.add('$path 的 Gate 记录必须按首次出现顺序连续分组');
      }
      if (!groups.containsKey(gate)) {
        order.add(gate);
        groups[gate] = [];
      }
      final exitCode = int.tryParse(
        RegExp(r'^Exit code: (-?\d+)$', multiLine: true)
                .firstMatch(_evidenceResultSections(record)?.result ?? '')
                ?.group(1) ??
            '',
      );
      groups[gate]!.add((attempt: attempt, exitCode: exitCode));
    }

    for (final entry in groups.entries) {
      final attempts = entry.value;
      final names = attempts.map((attempt) => attempt.attempt).toList();
      if (attempts.length > 2) {
        errors.add('$path 的 Gate ${entry.key} 最多保留两条记录');
      }
      if (names.where((attempt) => attempt == 'latest').length != 1) {
        errors.add('$path 的 Gate ${entry.key} 必须且只能包含一个 latest');
      }
      if (names.where((attempt) => attempt == 'first-failure').length > 1) {
        errors.add('$path 的 Gate ${entry.key} 最多包含一个 first-failure');
      }
      if (!_sameOrderedValues(names, const ['latest']) &&
          !_sameOrderedValues(names, const ['first-failure', 'latest'])) {
        errors.add('$path 的 Gate ${entry.key} 记录顺序无效');
      }
      final firstFailure = attempts.where(
        (attempt) => attempt.attempt == 'first-failure',
      );
      if (firstFailure.any((attempt) => attempt.exitCode == 0)) {
        errors.add('$path 的 Gate ${entry.key} first-failure 必须是非零退出');
      }
    }
  }

  int _evidenceLineCount(String content) =>
      content.isEmpty ? 0 : const LineSplitter().convert(content).length;

  String _evidenceRecordHeader(String record) {
    final boundary = record.indexOf('\n## Command\n');
    return boundary < 0 ? record : record.substring(0, boundary);
  }

  ({String result, String output})? _evidenceResultSections(String record) {
    final toolVersions = record.indexOf('\n## Tool Versions\n');
    if (toolVersions < 0) {
      return null;
    }
    final resultStart = record.indexOf('\n## Result\n\n', toolVersions);
    if (resultStart < 0) {
      return null;
    }
    final outputStart = record.indexOf('\n## Output Summary\n', resultStart);
    if (outputStart < 0) {
      return null;
    }
    return (
      result: record.substring(
        resultStart + '\n## Result\n\n'.length,
        outputStart,
      ),
      output: record.substring(outputStart + 1),
    );
  }
}
