part of '../harness_validator.dart';

/// Agent, Skill, Command, MCP, and generated adapter definitions.
extension _HarnessDefinitions on _HarnessChecker {
  void _validateCodexAdapters() {
    errors.addAll(CodexAdapterManager(root).check());
  }

  void _loadMcpServerNames() {
    final file = _file('.mcp.json');
    if (!file.existsSync()) {
      return;
    }
    try {
      final document = jsonDecode(file.readAsStringSync());
      if (document is Map<String, Object?> &&
          document['mcpServers'] is Map<String, Object?>) {
        _mcpServers.addAll(
          (document['mcpServers'] as Map<String, Object?>).keys,
        );
      }
    } on FormatException {
      // _validateJson reports the actionable syntax error.
    }
  }

  void _validateFrontmatter() {
    _validateDefinitions('.claude/skills', _skills, (file, metadata) {
      _requireString(file, metadata, 'name');
      final description = _requireString(file, metadata, 'description');
      for (final marker in const ['适用：', '不适用：', '触发词：']) {
        if (description != null && !description.contains(marker)) {
          errors.add('${_relative(file)} 的 description 缺少“$marker”');
        }
      }
      final paths = metadata['paths'];
      if (paths is! YamlList ||
          paths.isEmpty ||
          paths.any((path) => path is! String || path.isEmpty)) {
        errors.add('${_relative(file)} 必须声明非空字符串 paths');
      } else {
        _validateSkillPaths(file, metadata, paths.cast<String>());
      }
    }, nestedEntry: 'SKILL.md');
    _validateDefinitions('.claude/agents', _agents, (file, metadata) {
      _requireString(file, metadata, 'name');
      _requireString(file, metadata, 'description');
      _requireStringOrList(file, metadata, 'tools');
      _validateAgentSkillReferences(file, metadata);
      _validateReviewerTools(file, metadata);
      _validateNativeEngineer(file, metadata);
    });
    _validateDefinitions('.claude/commands', _commands, (file, metadata) {
      _requireString(file, metadata, 'description');
    });
  }

  void _validateAgentSkillReferences(File file, YamlMap metadata) {
    final value = metadata['skills'];
    if (value == null) {
      return;
    }
    if (value is! YamlList ||
        value.isEmpty ||
        value.any((item) => item is! String || item.trim().isEmpty)) {
      errors.add('${_relative(file)} 的 skills 必须是非空 Skill 名称列表');
      return;
    }

    final seen = <String>{};
    for (final item in value) {
      final name = item as String;
      if (!seen.add(name)) {
        errors.add('${_relative(file)} 的 skills 不得重复：$name');
      }
      if (!_skills.contains(name)) {
        errors.add('${_relative(file)} 引用不存在的 Skill：$name');
      }
    }
  }

  void _validateSkillPaths(File file, YamlMap metadata, List<String> paths) {
    final relative = _relative(file);
    if (paths.toSet().length != paths.length) {
      errors.add('$relative 的 paths 不得重复');
    }
    if (paths.any(
      (path) =>
          path.startsWith('/') ||
          path.contains('\\') ||
          path.split('/').any((segment) => segment.isEmpty) ||
          path.split('/').contains('..'),
    )) {
      errors.add('$relative 的 paths 必须是安全的仓库相对正斜杠 glob');
    }

    final name = metadata['name'];
    if (name == 'kotlin-android-standards') {
      const expected = {
        'app/native/android/**',
        'app/apps/*/android/**',
        'app/packages/*/android/**',
      };
      if (paths.toSet().difference(expected).isNotEmpty ||
          expected.difference(paths.toSet()).isNotEmpty ||
          paths.any((path) => path.contains('/ios/'))) {
        errors.add('$relative 的 paths 必须只覆盖约定 Android 源码范围');
      }
    } else if (name == 'swift-ios-standards') {
      const expected = {
        'app/native/ios/**',
        'app/apps/*/ios/**',
        'app/packages/*/ios/**',
      };
      if (paths.toSet().difference(expected).isNotEmpty ||
          expected.difference(paths.toSet()).isNotEmpty ||
          paths.any((path) => path.contains('/android/'))) {
        errors.add('$relative 的 paths 必须只覆盖约定 iOS 源码范围');
      }
    } else if (name == 'native-testing-strategy') {
      final hasAndroid = paths.any((path) => path.contains('/android/'));
      final hasIos = paths.any((path) => path.contains('/ios/'));
      final onlyNativeTests = paths.every(
        (path) =>
            (path.contains('/android/') || path.contains('/ios/')) &&
            (path.contains('/test/') ||
                path.contains('/androidTest/') ||
                path.contains('Tests/')) &&
            !path.endsWith('.dart') &&
            !path.contains('/integration_test/'),
      );
      if (!hasAndroid || !hasIos || !onlyNativeTests) {
        errors.add('$relative 的 paths 必须同时且只覆盖 Android/iOS 原生测试范围');
      }
    }
  }

  void _validateReviewerTools(File file, YamlMap metadata) {
    if (!_readOnlyReviewAgents.contains(metadata['name'])) {
      return;
    }
    final tools = _toolNames(metadata['tools']);
    if (tools == null ||
        tools.isEmpty ||
        tools.any((tool) => !const {'Read', 'Grep', 'Glob'}.contains(tool))) {
      errors.add(
        '${_relative(file)} 的只读 Reviewer 只能使用 Read、Grep、Glob，'
        '不得获得 Bash 或写入工具',
      );
    }
  }

  void _validateReviewAgentDefinitions() {
    if (_agents.contains('reviewer')) {
      errors.add(
        '.claude/agents/reviewer.md 已废弃；普通 Review 必须使用 workKinds Profile',
      );
    }
    for (final profile in _readOnlyReviewAgents) {
      if (!_agents.contains(profile)) {
        errors.add('缺少只读 Review Agent：$profile');
      }
    }
  }

  void _validateNativeEngineer(File file, YamlMap metadata) {
    final name = metadata['name'];
    if (!const {'android-engineer', 'ios-engineer'}.contains(name)) {
      return;
    }
    final expectedSkills = name == 'android-engineer'
        ? const ['kotlin-android-standards', 'native-testing-strategy']
        : const ['swift-ios-standards', 'native-testing-strategy'];
    final rawSkills = metadata['skills'];
    final hasExpectedSkills =
        rawSkills is YamlList &&
        rawSkills.length == expectedSkills.length &&
        Iterable<int>.generate(
          expectedSkills.length,
        ).every((index) => rawSkills[index] == expectedSkills[index]);
    if (!hasExpectedSkills) {
      errors.add(
        '${_relative(file)} 的 skills 必须精确为 ${expectedSkills.join(', ')}',
      );
    }
    const requiredTools = {'Read', 'Write', 'Edit', 'Bash', 'Grep', 'Glob'};
    final tools = _toolNames(metadata['tools']);
    if (tools == null ||
        tools.difference(requiredTools).isNotEmpty ||
        requiredTools.difference(tools).isNotEmpty) {
      errors.add('${_relative(file)} 只能使用实现所需的 Read、Write、Edit、Bash、Grep、Glob');
    }
    final content = file.readAsStringSync();
    for (final boundary in const ['不 commit、push、发布或读取凭据', '不使用无约束外部网络']) {
      if (!content.contains(boundary)) {
        errors.add('${_relative(file)} 缺少执行能力边界：$boundary');
      }
    }
  }

  Set<String>? _toolNames(Object? rawTools) {
    if (rawTools is String) {
      return rawTools
          .split(',')
          .map((tool) => tool.trim())
          .where((tool) => tool.isNotEmpty)
          .toSet();
    }
    if (rawTools is YamlList && rawTools.every((tool) => tool is String)) {
      return rawTools.cast<String>().map((tool) => tool.trim()).toSet();
    }
    return null;
  }

  void _validateDefinitions(
    String relativeDirectory,
    Set<String> names,
    void Function(File file, YamlMap metadata) validate, {
    String? nestedEntry,
  }) {
    final directory = _directory(relativeDirectory);
    if (!directory.existsSync()) {
      errors.add('缺少定义目录：$relativeDirectory');
      return;
    }

    final files =
        directory
            .listSync(recursive: nestedEntry != null, followLinks: false)
            .whereType<File>()
            .where(
              (file) => nestedEntry == null
                  ? file.path.endsWith('.md')
                  : _basename(file.path) == nestedEntry,
            )
            .toList()
          ..sort((left, right) => left.path.compareTo(right.path));
    if (files.isEmpty) {
      errors.add('定义目录为空：$relativeDirectory');
      return;
    }

    for (final file in files) {
      final metadata = _frontmatter(file);
      if (metadata == null) {
        continue;
      }
      validate(file, metadata);

      final expectedName = nestedEntry == null
          ? _basename(file.path).replaceFirst(RegExp(r'\.md$'), '')
          : _basename(file.parent.path);
      final declaredName = metadata['name'];
      final name = declaredName is String ? declaredName : expectedName;
      if (declaredName is String && declaredName != expectedName) {
        errors.add(
          '${_relative(file)} 的 name=$declaredName 与路径 $expectedName 不一致',
        );
      }
      if (!names.add(name)) {
        errors.add('重复定义名称：$name');
      }
    }
  }

  void _validateWorkflowReferences() {
    final known = {..._agents, ..._commands, ..._skills, ..._mcpServers};
    final reference = RegExp(r'`([a-z][a-z0-9-]+)`');
    final trigger = RegExp(r'(使用|运行|加载|调用|交给|改为|值为)');

    for (final file in _markdownFiles(_directory('.claude/commands'))) {
      final content = file.readAsStringSync();
      for (final match in reference.allMatches(content)) {
        final prefixStart = match.start < 24 ? 0 : match.start - 24;
        final prefix = content.substring(prefixStart, match.start);
        final name = match.group(1)!;
        if (trigger.hasMatch(prefix) && !known.contains(name)) {
          errors.add('${_relative(file)} 引用不存在的 Harness 资产：$name');
        }
      }
    }

    for (final relativePath in const ['CLAUDE.md', 'AGENTS.md']) {
      final file = _file(relativePath);
      if (!file.existsSync()) {
        continue;
      }
      for (final match in RegExp(
        r'`/([a-z][a-z0-9-]+)`',
      ).allMatches(file.readAsStringSync())) {
        final name = match.group(1)!;
        if (!_commands.contains(name) && !_skills.contains(name)) {
          errors.add('$relativePath 引用不存在的命令或 Skill：/$name');
        }
      }
    }
  }
}
