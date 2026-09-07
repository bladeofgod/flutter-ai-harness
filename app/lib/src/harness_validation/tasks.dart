part of '../harness_validator.dart';

const _taskExecutors = {
  'task-executor',
  'android-engineer',
  'ios-engineer',
  'bridge-engineer',
};

const _taskPlatforms = {'flutter', 'android', 'ios'};

const _taskWorkKinds = {
  'documentation',
  'planning',
  'harness',
  'flutter',
  'dart-client',
  'capability-contract',
  'native',
  'bridge-adapter',
  'bridge-contract',
  'integration',
  'quality-gate',
};

/// Task identity, execution scope, routing, and dependency graph.
extension _HarnessTasks on _HarnessChecker {
  void _validateTasks() {
    final tasks = _directory('docs/tasks');
    if (!_validateTaskRoot(tasks)) {
      return;
    }

    const taskSlugPattern = r'[a-z][a-z0-9]*(?:-[a-z0-9]+)*';
    final taskSlug = RegExp('^$taskSlugPattern\$');
    final activeTask = RegExp('^docs/tasks/($taskSlugPattern)\\.md\$');
    final completedTask = RegExp('^docs/tasks/done/($taskSlugPattern)\\.md\$');
    final taskSlugs = <String>{};
    final completedTaskSlugs = <String>{};
    final dependencies =
        <({String file, String owner, String slug, bool ownerCompleted})>[];
    final dependencyGraph = <String, Set<String>>{};
    var hasMaintenanceResolutions = false;

    _validateTaskNodes(tasks);

    for (final file in _markdownFiles(tasks)) {
      final relative = _relative(file);
      final activeMatch = activeTask.firstMatch(relative);
      final completedMatch = completedTask.firstMatch(relative);
      if (activeMatch == null && completedMatch == null) {
        errors.add('任务卡路径无效：$relative');
        continue;
      }

      final slug = activeMatch?.group(1) ?? completedMatch!.group(1)!;
      if (!taskSlugs.add(slug)) {
        errors.add('重复任务 slug：$slug');
      }
      if (completedMatch != null) {
        completedTaskSlugs.add(slug);
      }

      final metadata = _frontmatter(file);
      if (metadata == null) {
        continue;
      }
      hasMaintenanceResolutions |= metadata.containsKey(
        'resolvesReviewFindings',
      );
      final executor = metadata['executor'];
      if (executor is! String ||
          !_taskExecutors.contains(executor) ||
          !_agents.contains(executor)) {
        errors.add('$relative 的 executor 不在允许值中或缺少对应 Agent');
      }
      final allowLegacyReview =
          completedMatch != null && _isFrozenLegacyReviewSnapshot(file, slug);
      final allowLegacyEvidence =
          allowLegacyReview || _legacyEvidenceOnlyTaskSlugs.contains(slug);
      _validateTaskScope(
        relative,
        metadata,
        completed: completedMatch != null,
        executor: executor is String ? executor : null,
        allowLegacyCompletedTask: allowLegacyReview,
      );
      if (metadata.containsKey('uiSpec')) {
        errors.add('$relative 不得声明 uiSpec；UI 自动化由人独立安排');
      }
      final hasSecurityReview = metadata.containsKey('securityReview');
      final securityReview = metadata['securityReview'];
      if (hasSecurityReview && securityReview != 'required') {
        errors.add('$relative 的 securityReview 只允许 required，低风险任务应省略该字段');
      }
      if (completedMatch != null) {
        _validateCompletedTaskArtifacts(
          file,
          slug,
          requiresSecurityReview: securityReview == 'required',
          workKinds: _stringList(metadata['workKinds']),
          allowLegacyReview: allowLegacyReview,
          allowLegacyEvidence: allowLegacyEvidence,
        );
      }

      final blockedBy = metadata['blockedBy'];
      if (blockedBy is! YamlList ||
          blockedBy.any(
            (dependency) =>
                dependency is! String || !taskSlug.hasMatch(dependency),
          )) {
        errors.add('$relative 的 blockedBy 必须是任务 slug 列表');
      } else {
        final dependencySlugs = blockedBy.cast<String>();
        if (dependencySlugs.toSet().length != dependencySlugs.length) {
          errors.add('$relative 的 blockedBy 不得包含重复任务 slug');
        }
        dependencyGraph[slug] = dependencySlugs.toSet();
        dependencies.addAll(
          dependencySlugs.map(
            (dependency) => (
              file: relative,
              owner: slug,
              slug: dependency,
              ownerCompleted: completedMatch != null,
            ),
          ),
        );
      }

      if (!RegExp(
        r'^#\s+\S',
        multiLine: true,
      ).hasMatch(file.readAsStringSync())) {
        errors.add('$relative 必须包含非空一级标题');
      }
    }

    for (final dependency in dependencies) {
      if (dependency.owner == dependency.slug) {
        errors.add('${dependency.file} 的 blockedBy 不得引用自身：${dependency.slug}');
      }
      if (!taskSlugs.contains(dependency.slug)) {
        errors.add('${dependency.file} 的 blockedBy 引用不存在：${dependency.slug}');
      }
      if (dependency.ownerCompleted &&
          taskSlugs.contains(dependency.slug) &&
          !completedTaskSlugs.contains(dependency.slug)) {
        errors.add('${dependency.file} 已归档，但依赖任务尚未归档：${dependency.slug}');
      }
    }
    _validateTaskDependencyCycles(dependencyGraph);
    if (hasMaintenanceResolutions) {
      _validateMaintenanceResolutionClaims();
    }
  }

  bool _validateTaskRoot(Directory tasks) {
    for (final relative in const ['docs', 'docs/tasks']) {
      final type = FileSystemEntity.typeSync(
        root.uri.resolve(relative).toFilePath(),
        followLinks: false,
      );
      if (type == FileSystemEntityType.notFound) {
        return false;
      }
      if (type != FileSystemEntityType.directory) {
        errors.add('$relative 必须是普通目录，且路径组件不得为符号链接');
        return false;
      }
    }

    try {
      final rootPath = root.resolveSymbolicLinksSync();
      final taskPath = tasks.resolveSymbolicLinksSync();
      final rootPrefix = '$rootPath${Platform.pathSeparator}';
      if (!taskPath.startsWith(rootPrefix)) {
        errors.add('docs/tasks 解析后的真实路径必须位于仓库内');
        return false;
      }
    } on FileSystemException catch (error) {
      errors.add('无法解析 docs/tasks 的真实路径：${error.message}');
      return false;
    }
    return true;
  }

  void _validateTaskNodes(Directory tasks) {
    for (final entity in tasks.listSync(recursive: true, followLinks: false)) {
      final relative = _relativeEntity(entity);
      final type = FileSystemEntity.typeSync(entity.path, followLinks: false);
      if (type == FileSystemEntityType.link) {
        errors.add('docs/tasks/ 不允许符号链接：$relative');
      } else if (type == FileSystemEntityType.directory) {
        if (relative != 'docs/tasks/done') {
          errors.add('docs/tasks/ 只允许 done 子目录：$relative');
        }
      } else if (type == FileSystemEntityType.file) {
        if (!relative.endsWith('.md')) {
          errors.add('docs/tasks/ 只允许 Markdown 任务卡：$relative');
        }
      } else {
        errors.add('docs/tasks/ 不允许特殊文件节点：$relative');
      }
    }
  }

  void _validateTaskScope(
    String relative,
    YamlMap metadata, {
    required bool completed,
    required String? executor,
    required bool allowLegacyCompletedTask,
  }) {
    final hasPlatforms = metadata.containsKey('platforms');
    final hasWorkKinds = metadata.containsKey('workKinds');
    if (completed &&
        allowLegacyCompletedTask &&
        !hasPlatforms &&
        !hasWorkKinds) {
      return;
    }
    if (!hasPlatforms || !hasWorkKinds) {
      errors.add('$relative 必须同时声明 platforms 和 workKinds');
      return;
    }

    final rawPlatforms = metadata['platforms'];
    final rawWorkKinds = metadata['workKinds'];
    final validPlatforms =
        rawPlatforms is YamlList &&
        rawPlatforms.every((item) => item is String);
    final validWorkKinds =
        rawWorkKinds is YamlList &&
        rawWorkKinds.isNotEmpty &&
        rawWorkKinds.every((item) => item is String);
    if (!validPlatforms) {
      errors.add('$relative 的 platforms 必须是平台字符串列表');
    }
    if (!validWorkKinds) {
      errors.add('$relative 的 workKinds 必须是非空工作类型字符串列表');
    }
    if (!validPlatforms || !validWorkKinds) {
      return;
    }

    final platforms = rawPlatforms.cast<String>();
    final workKinds = rawWorkKinds.cast<String>();
    if (platforms.toSet().length != platforms.length) {
      errors.add('$relative 的 platforms 不得重复');
    }
    if (workKinds.toSet().length != workKinds.length) {
      errors.add('$relative 的 workKinds 不得重复');
    }
    final unknownPlatforms = platforms.toSet().difference(_taskPlatforms);
    if (unknownPlatforms.isNotEmpty) {
      errors.add('$relative 的 platforms 包含未知值：${unknownPlatforms.join(', ')}');
    }
    final unknownWorkKinds = workKinds.toSet().difference(_taskWorkKinds);
    if (unknownWorkKinds.isNotEmpty) {
      errors.add('$relative 的 workKinds 包含未知值：${unknownWorkKinds.join(', ')}');
    }
    if (unknownPlatforms.isNotEmpty || unknownWorkKinds.isNotEmpty) {
      return;
    }
    if (platforms.isEmpty &&
        !workKinds.every(
          const {'documentation', 'planning', 'harness'}.contains,
        )) {
      errors.add('$relative 只有 documentation、planning、harness 可以使用空 platforms');
      return;
    }

    final expected = _expectedExecutor(platforms.toSet(), workKinds.toSet());
    if (expected == null) {
      errors.add('$relative 的 platforms/workKinds 组合跨越多个 Executor 或范围无效');
    } else if (executor != expected) {
      errors.add('$relative 的结构化范围必须使用 executor: $expected');
    }
  }

  String? _expectedExecutor(Set<String> platforms, Set<String> workKinds) {
    final substantiveKinds = workKinds.difference(const {'documentation'});
    final owners = <String>{};
    for (final kind
        in substantiveKinds.isEmpty
            ? const {'documentation'}
            : substantiveKinds) {
      switch (kind) {
        case 'native':
        case 'bridge-adapter':
          final owner = _singlePlatformOwner(platforms, allowFlutter: false);
          if (owner == null || owner == 'task-executor') {
            return null;
          }
          owners.add(owner);
        case 'quality-gate':
          final owner = _singlePlatformOwner(platforms, allowFlutter: true);
          if (owner == null) {
            return null;
          }
          owners.add(owner);
        case 'bridge-contract':
          if (platforms.length < 2 || !platforms.contains('flutter')) {
            return null;
          }
          owners.add('bridge-engineer');
        case 'integration':
          if (platforms.length > 1) {
            owners.add('bridge-engineer');
          } else {
            final owner = _singlePlatformOwner(platforms, allowFlutter: true);
            if (owner == null) {
              return null;
            }
            owners.add(owner);
          }
        case 'documentation':
        case 'planning':
        case 'harness':
        case 'capability-contract':
          owners.add('task-executor');
        case 'flutter':
        case 'dart-client':
          if (platforms.length != 1 || !platforms.contains('flutter')) {
            return null;
          }
          owners.add('task-executor');
      }
    }
    return owners.length == 1 ? owners.single : null;
  }

  String? _singlePlatformOwner(
    Set<String> platforms, {
    required bool allowFlutter,
  }) {
    if (platforms.length != 1) {
      return null;
    }
    return switch (platforms.single) {
      'android' => 'android-engineer',
      'ios' => 'ios-engineer',
      'flutter' when allowFlutter => 'task-executor',
      _ => null,
    };
  }

  void _validateTaskDependencyCycles(Map<String, Set<String>> graph) {
    final visited = <String>{};
    final visiting = <String>{};
    final path = <String>[];
    final reported = <String>{};

    void visit(String taskSlug) {
      if (visited.contains(taskSlug)) {
        return;
      }
      final cycleStart = path.indexOf(taskSlug);
      if (visiting.contains(taskSlug) && cycleStart >= 0) {
        final cycle = [...path.sublist(cycleStart), taskSlug];
        final signature = cycle.toSet().toList()..sort();
        if (reported.add(signature.join(','))) {
          errors.add('任务依赖存在循环：${cycle.join(' -> ')}');
        }
        return;
      }

      visiting.add(taskSlug);
      path.add(taskSlug);
      for (final dependency in graph[taskSlug] ?? const <String>{}) {
        if (graph.containsKey(dependency)) {
          visit(dependency);
        }
      }
      path.removeLast();
      visiting.remove(taskSlug);
      visited.add(taskSlug);
    }

    for (final taskSlug in graph.keys) {
      visit(taskSlug);
    }
  }
}
