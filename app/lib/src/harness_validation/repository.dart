part of '../harness_validator.dart';

/// Repository links, shell syntax, hosts, dependencies, and private paths.
extension _HarnessRepository on _HarnessChecker {
  void _validateMarkdownLinks() {
    for (final file in _markdownFiles(root)) {
      final content = file.readAsStringSync();
      for (var target in _markdownLinkTargets(content)) {
        if (_isExternalMarkdownTarget(target)) {
          continue;
        }
        target = target.split('#').first;
        if (target.isEmpty) {
          continue;
        }
        final resolved = File.fromUri(file.parent.uri.resolve(target));
        if (!resolved.existsSync() && !Directory(resolved.path).existsSync()) {
          errors.add('${_relative(file)} 包含失效本地链接：$target');
        }
      }
    }
  }

  void _validateShellSyntax() {
    final scripts = _directory('scripts');
    if (!scripts.existsSync()) {
      errors.add('缺少 scripts/');
      return;
    }
    final shellFiles = scripts
        .listSync(recursive: true, followLinks: false)
        .whereType<File>()
        .where(
          (file) =>
              file.path.endsWith('.sh') ||
              const {'pre-commit', 'pre-push'}.contains(_basename(file.path)),
        );
    for (final file in shellFiles) {
      final result = Process.runSync('bash', ['-n', file.path]);
      if (result.exitCode != 0) {
        errors.add('${_relative(file)} 未通过 bash -n');
      }
    }
  }

  void _validateMobileHosts() {
    for (final path in const [
      'app/apps/demo/android/app/build.gradle.kts',
      'app/apps/demo/android/app/src/main/AndroidManifest.xml',
      'app/apps/demo/ios/Runner.xcodeproj/project.pbxproj',
      'app/apps/demo/ios/Runner/Info.plist',
    ]) {
      if (!_file(path).existsSync()) {
        errors.add('缺少声明支持的平台宿主文件：$path');
      }
    }

    final project = _file('app/apps/demo/ios/Runner.xcodeproj/project.pbxproj');
    if (project.existsSync() &&
        project.readAsStringSync().contains('DEVELOPMENT_TEAM')) {
      errors.add('iOS 模板不得提交本机 DEVELOPMENT_TEAM');
    }
  }

  void _validateDependencySources() {
    final app = _directory('app');
    if (!app.existsSync()) {
      return;
    }
    final pubspecs =
        app
            .listSync(recursive: true, followLinks: false)
            .whereType<File>()
            .where(
              (file) =>
                  _basename(file.path) == 'pubspec.yaml' &&
                  !_isExcluded(file.path),
            )
            .toList()
          ..sort((left, right) => left.path.compareTo(right.path));

    for (final pubspec in pubspecs) {
      final relative = _relative(pubspec);
      final YamlMap document;
      try {
        final parsed = loadYaml(pubspec.readAsStringSync());
        if (parsed is! YamlMap) {
          errors.add('$relative 的根节点必须是 Map');
          continue;
        }
        document = parsed;
      } on YamlException catch (error) {
        errors.add('$relative 的 YAML 无效：${error.message}');
        continue;
      }

      for (final section in const [
        'dependencies',
        'dev_dependencies',
        'dependency_overrides',
      ]) {
        final dependencies = document[section];
        if (dependencies == null) {
          continue;
        }
        if (dependencies is! YamlMap) {
          errors.add('$relative 的 $section 必须是 Map');
          continue;
        }
        for (final entry in dependencies.entries) {
          if (entry.key == 'get') {
            _validateGetxDependency(
              pubspec,
              '$section.${entry.key}',
              entry.value,
            );
          }
          _validateDependencySource(
            pubspec,
            '$section.${entry.key}',
            entry.value,
          );
        }
      }
    }
  }

  void _validateGetxDependency(File pubspec, String name, Object? value) {
    const expectedUrl = 'https://github.com/bladeofgod/getx.git';
    const expectedRef = '7bfcd9c3711c8880ee730579724dabe54f4e2598';
    final relative = _relative(pubspec);
    final git = value is YamlMap ? value['git'] : null;
    if (git is! YamlMap ||
        git['url'] != expectedUrl ||
        git['ref'] != expectedRef) {
      errors.add('$relative 的 $name 必须使用仓库约定的 GetX 精简 fork，并锁定完整 Commit');
    }
  }

  void _validateDependencySource(File pubspec, String name, Object? value) {
    if (value == null || value is String) {
      return;
    }
    final relative = _relative(pubspec);
    if (value is! YamlMap) {
      errors.add('$relative 的 $name 依赖声明无效');
      return;
    }

    final sourceKeys = const {
      'sdk',
      'path',
      'git',
      'hosted',
    }.where(value.containsKey).toList();
    if (sourceKeys.length > 1) {
      errors.add('$relative 的 $name 不能声明多个依赖来源');
      return;
    }
    if (sourceKeys.isEmpty) {
      if (value.keys.any((key) => key != 'version')) {
        errors.add('$relative 的 $name 包含未知依赖来源');
      }
      return;
    }

    switch (sourceKeys.single) {
      case 'sdk':
        final sdk = value['sdk'];
        if (sdk is! String || !const {'flutter', 'dart'}.contains(sdk)) {
          errors.add('$relative 的 $name 使用不支持的 SDK 依赖');
        }
      case 'path':
        _validatePathDependency(pubspec, name, value['path']);
      case 'git':
        _validateGitDependency(pubspec, name, value['git']);
      case 'hosted':
        _validateHostedDependency(pubspec, name, value['hosted']);
    }
  }

  void _validatePathDependency(File pubspec, String name, Object? value) {
    final relative = _relative(pubspec);
    if (value is! String || value.trim().isEmpty || File(value).isAbsolute) {
      errors.add('$relative 的 $name 不得使用本机绝对 path 依赖');
      return;
    }
    final target = Directory.fromUri(pubspec.parent.uri.resolve('$value/'));
    final targetPubspec = File.fromUri(target.uri.resolve('pubspec.yaml'));
    if (!target.existsSync() || !targetPubspec.existsSync()) {
      errors.add('$relative 的 $name path 依赖不存在或缺少 pubspec.yaml');
      return;
    }
    final rootPath =
        '${root.resolveSymbolicLinksSync()}${Platform.pathSeparator}';
    final targetPath =
        '${target.resolveSymbolicLinksSync()}${Platform.pathSeparator}';
    if (!targetPath.startsWith(rootPath)) {
      errors.add('$relative 的 $name path 依赖越出仓库');
    }
  }

  void _validateGitDependency(File pubspec, String name, Object? value) {
    final relative = _relative(pubspec);
    if (value is! YamlMap) {
      errors.add('$relative 的 $name Git 依赖必须声明 url 和完整 Commit ref');
      return;
    }
    final url = value['url'];
    final ref = value['ref'];
    final uri = url is String ? Uri.tryParse(url) : null;
    if (uri == null ||
        uri.scheme != 'https' ||
        uri.host.isEmpty ||
        uri.userInfo.isNotEmpty) {
      errors.add('$relative 的 $name Git 依赖必须使用无凭据 HTTPS URL');
    }
    if (ref is! String || !RegExp(r'^[0-9a-fA-F]{40}$').hasMatch(ref)) {
      errors.add('$relative 的 $name Git 依赖必须锁定完整 Commit ref');
    }
  }

  void _validateHostedDependency(File pubspec, String name, Object? value) {
    final relative = _relative(pubspec);
    final Object? url = value is YamlMap ? value['url'] : value;
    final uri = url is String ? Uri.tryParse(url) : null;
    if (uri == null ||
        uri.scheme != 'https' ||
        uri.host != 'pub.dev' ||
        (uri.path.isNotEmpty && uri.path != '/')) {
      errors.add('$relative 的 $name 不得使用非 Pub.dev Hosted 来源');
    }
  }

  void _validatePrivatePaths() {
    final usersRoot =
        '/Use'
        'rs/';
    final linuxHome =
        '/ho'
        'me/';
    final patterns = [
      RegExp('${RegExp.escape(usersRoot)}[^/\\s]+/'),
      RegExp('${RegExp.escape(linuxHome)}[^/\\s]+/'),
      RegExp(r'[A-Za-z]:\\Users\\[^\\\s]+\\', caseSensitive: false),
    ];
    final candidates = <File>[
      for (final path in const [
        'README.md',
        'CLAUDE.md',
        'AGENTS.md',
        'Makefile',
        '.gitignore',
        '.mcp.json',
        'app/apps/demo/ios/Runner.xcodeproj/project.pbxproj',
        'app/apps/demo/android/app/build.gradle.kts',
      ])
        if (_file(path).existsSync()) _file(path),
      ..._textFiles(_directory('.claude')).where(_isTextFile),
      ..._textFiles(_directory('.github')).where(_isTextFile),
      ..._textFiles(_directory('app')).where(_isTextFile),
      ..._textFiles(_directory('docs')).where(_isTextFile),
      ..._textFiles(_directory('scripts')).where(_isTextFile),
    ];
    final seen = <String>{};
    for (final file in candidates) {
      if (!seen.add(file.path)) {
        continue;
      }
      final content = file.readAsStringSync();
      if (patterns.any((pattern) => pattern.hasMatch(content))) {
        errors.add('${_relative(file)} 包含本机用户绝对路径');
      }
    }
  }
}
