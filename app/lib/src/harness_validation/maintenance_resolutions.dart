part of '../harness_validator.dart';

/// Explicit follow-up claims reuse archive validation and require successful
/// latest evidence before the current maintenance view can close a finding.
extension _HarnessMaintenanceResolutions on _HarnessChecker {
  void _validateMaintenanceResolutionClaims() {
    try {
      final claims = loadMaintenanceFollowUps(root);
      final diagnostics = validateMaintenanceResolutionArtifacts(
        root,
        claims.archivedResolutionTaskSlugs,
      );
      for (final diagnostic in diagnostics) {
        if (!errors.contains(diagnostic)) {
          errors.add(diagnostic);
        }
      }
    } on FormatException catch (error) {
      errors.add(error.message);
    } on FileSystemException {
      errors.add('无法安全读取维护问题关闭关系');
    }
  }

  void _validateMaintenanceResolutionArtifacts(String slug) {
    if (!RegExp(r'^[a-z][a-z0-9]*(?:-[a-z0-9]+)*$').hasMatch(slug)) {
      errors.add('维护问题解决任务 slug 无效');
      return;
    }
    final path = 'docs/tasks/done/$slug.md';
    if (!_isRegularRepositoryFile(path)) {
      errors.add('$path 必须是已归档的普通非符号链接任务文件');
      return;
    }
    final task = _file(path);
    final metadata = _frontmatter(task);
    if (metadata == null) {
      return;
    }
    final executor = metadata['executor'];
    if (executor is! String || !_taskExecutors.contains(executor)) {
      errors.add('$path 的 executor 不在允许值中');
    }
    _validateTaskScope(
      path,
      metadata,
      completed: true,
      executor: executor is String ? executor : null,
      allowLegacyCompletedTask: false,
    );
    if (metadata.containsKey('uiSpec')) {
      errors.add('$path 不得声明 uiSpec；UI 自动化由人独立安排');
    }
    if (!RegExp(
      r'^#\s+\S',
      multiLine: true,
    ).hasMatch(task.readAsStringSync())) {
      errors.add('$path 必须包含非空一级标题');
    }
    final blockedBy = _stringList(metadata['blockedBy']);
    if (blockedBy == null || blockedBy.toSet().length != blockedBy.length) {
      errors.add('$path 的 blockedBy 必须是无重复任务 slug 列表');
    } else {
      for (final dependency in blockedBy) {
        if (!RegExp(r'^[a-z][a-z0-9]*(?:-[a-z0-9]+)*$').hasMatch(dependency) ||
            dependency == slug ||
            !_isRegularRepositoryFile('docs/tasks/done/$dependency.md')) {
          errors.add('$path 的 blockedBy 必须引用其他已归档任务：$dependency');
        }
      }
    }
    final securityReview = metadata['securityReview'];
    if (metadata.containsKey('securityReview') &&
        securityReview != 'required') {
      errors.add('$path 的 securityReview 只允许 required，低风险任务应省略该字段');
    }
    _validateCompletedTaskArtifacts(
      task,
      slug,
      requiresSecurityReview: securityReview == 'required',
      workKinds: _stringList(metadata['workKinds']),
      allowLegacyReview: false,
      allowLegacyEvidence: false,
    );
    _validateSuccessfulResolutionEvidence(
      'docs/reviews/test-evidence/$slug.log',
    );
  }

  void _validateSuccessfulResolutionEvidence(String path) {
    if (!_isRegularRepositoryFile(path)) {
      return; // The ordinary artifact validator owns this diagnostic.
    }
    final content = _file(path).readAsStringSync();
    final records = content.split(
      RegExp(r'(?=^Evidence format: bounded-v1$)', multiLine: true),
    );
    for (final record in records) {
      final header = _evidenceRecordHeader(record);
      if (!RegExp(r'^Attempt: latest$', multiLine: true).hasMatch(header)) {
        continue;
      }
      final result = _evidenceResultSections(record)?.result ?? '';
      if (!RegExp(r'^Exit code: 0$', multiLine: true).hasMatch(result)) {
        errors.add('$path 的每个 Gate latest 必须成功才能关闭维护问题');
      }
    }
  }
}
