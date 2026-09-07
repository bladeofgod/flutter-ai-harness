part of '../harness_validator.dart';

List<String>? _stringList(Object? value) =>
    value is YamlList && value.every((item) => item is String)
    ? value.cast<String>().toList(growable: false)
    : null;

bool _sameOrderedValues(List<String> actual, List<String> expected) =>
    actual.length == expected.length &&
    Iterable<int>.generate(
      actual.length,
    ).every((index) => actual[index] == expected[index]);

/// Shared repository readers, Markdown parsing, and safe path helpers.
extension _HarnessSupport on _HarnessChecker {
  void _validateJson(String relativePath) {
    final file = _file(relativePath);
    if (!file.existsSync()) {
      errors.add('缺少 JSON 配置：$relativePath');
      return;
    }
    try {
      jsonDecode(file.readAsStringSync());
    } on FormatException catch (error) {
      errors.add('$relativePath 不是有效 JSON：${error.message}');
    }
  }

  YamlMap? _frontmatter(File file) {
    final lines = file.readAsLinesSync();
    if (lines.isEmpty || lines.first.trim() != '---') {
      errors.add('${_relative(file)} 缺少 YAML frontmatter');
      return null;
    }
    final end = lines.indexWhere((line) => line.trim() == '---', 1);
    if (end < 0) {
      errors.add('${_relative(file)} 的 YAML frontmatter 未闭合');
      return null;
    }
    try {
      final metadata = loadYaml(lines.sublist(1, end).join('\n'));
      if (metadata is! YamlMap) {
        errors.add('${_relative(file)} 的 frontmatter 必须是 Map');
        return null;
      }
      return metadata;
    } on YamlException catch (error) {
      errors.add('${_relative(file)} 的 YAML 无效：${error.message}');
      return null;
    }
  }

  String? _requireString(File file, YamlMap metadata, String key) {
    final value = metadata[key];
    if (value is! String || value.trim().isEmpty) {
      errors.add('${_relative(file)} 缺少非空 $key');
      return null;
    }
    return value;
  }

  void _requireStringOrList(File file, YamlMap metadata, String key) {
    final value = metadata[key];
    final validString = value is String && value.trim().isNotEmpty;
    final validList =
        value is YamlList &&
        value.isNotEmpty &&
        value.every((item) => item is String && item.trim().isNotEmpty);
    if (!validString && !validList) {
      errors.add('${_relative(file)} 缺少非空 $key');
    }
  }

  bool _isRegularRepositoryFile(String relativePath) {
    if (!isCanonicalRepositoryRelativePath(relativePath) ||
        FileSystemEntity.typeSync(root.path, followLinks: false) !=
            FileSystemEntityType.directory) {
      return false;
    }

    var currentPath = root.path;
    final segments = relativePath.split('/');
    for (var index = 0; index < segments.length; index += 1) {
      final isFile = index == segments.length - 1;
      currentPath = '$currentPath${Platform.pathSeparator}${segments[index]}';
      final expected = isFile
          ? FileSystemEntityType.file
          : FileSystemEntityType.directory;
      if (FileSystemEntity.typeSync(currentPath, followLinks: false) !=
          expected) {
        return false;
      }
    }

    try {
      final rootPath = root.resolveSymbolicLinksSync();
      final filePath = File(currentPath).resolveSymbolicLinksSync();
      return filePath.startsWith('$rootPath${Platform.pathSeparator}');
    } on FileSystemException {
      return false;
    }
  }

  Map<String, Object?>? _readJsonObject(String path, String label) {
    final file = _file(path);
    if (!file.existsSync()) {
      errors.add('缺少$label：$path');
      return null;
    }
    try {
      final value = jsonDecode(file.readAsStringSync());
      if (value is! Map<String, Object?>) {
        errors.add('$path 的根节点必须是 JSON Object');
        return null;
      }
      return value;
    } on FormatException catch (error) {
      errors.add('$path 不是有效 JSON：${error.message}');
      return null;
    }
  }

  String? _markdownLevelTwoSection(String content, String heading) {
    final lines = content.split('\n');
    final start = lines.indexWhere((line) => line.trim() == '## $heading');
    if (start < 0) {
      return null;
    }
    final relativeEnd = lines
        .skip(start + 1)
        .toList()
        .indexWhere((line) => RegExp(r'^##\s+\S').hasMatch(line.trim()));
    final end = relativeEnd < 0 ? lines.length : start + 1 + relativeEnd;
    return lines.sublist(start + 1, end).join('\n');
  }

  bool _linksTo(File source, File target) {
    return _contentLinksTo(source, source.readAsStringSync(), target);
  }

  bool _contentLinksTo(File source, String content, File target) {
    final expected = target.uri.normalizePath();
    return _markdownLinkTargets(content).any((rawTarget) {
      if (_isExternalMarkdownTarget(rawTarget)) {
        return false;
      }
      final path = rawTarget.split('#').first;
      return path.isNotEmpty &&
          source.parent.uri.resolve(path).normalizePath() == expected;
    });
  }

  Iterable<String> _markdownLinkTargets(String content) sync* {
    final link = RegExp(r'!?\[[^\]]*\]\(([^)]+)\)');
    for (final match in link.allMatches(content)) {
      var target = match.group(1)!.trim();
      if (target.startsWith('<') && target.contains('>')) {
        target = target.substring(1, target.indexOf('>'));
      } else {
        target = target.split(RegExp(r'\s+')).first;
      }
      yield target;
    }
  }

  bool _isExternalMarkdownTarget(String target) =>
      target.startsWith('http://') ||
      target.startsWith('https://') ||
      target.startsWith('mailto:') ||
      target.startsWith('#');

  Iterable<File> _markdownFiles(Directory directory) =>
      _textFiles(directory).where((file) => file.path.endsWith('.md'));

  bool _isTextFile(File file) => const {
    '.dart',
    '.gradle',
    '.json',
    '.kts',
    '.log',
    '.md',
    '.pbxproj',
    '.plist',
    '.properties',
    '.sh',
    '.swift',
    '.xml',
    '.yaml',
    '.yml',
  }.any(file.path.endsWith);

  Iterable<File> _textFiles(Directory directory) sync* {
    if (!directory.existsSync()) {
      return;
    }
    for (final entity in directory.listSync(
      recursive: true,
      followLinks: false,
    )) {
      if (entity is! File || _isExcluded(entity.path)) {
        continue;
      }
      yield entity;
    }
  }

  bool _isExcluded(String path) {
    final normalized = path.replaceAll('\\', '/');
    return const [
      '/.git/',
      '/.dart_tool/',
      '/.fvm/',
      '/.idea/',
      '/build/',
      '/Pods/',
      '/android/local.properties',
      '/ios/Flutter/Generated.xcconfig',
      '/ios/Flutter/flutter_export_environment.sh',
      '/ios/Flutter/ephemeral/',
    ].any(normalized.contains);
  }

  File _file(String relativePath) =>
      File.fromUri(root.uri.resolve(relativePath));

  Directory _directory(String relativePath) => Directory.fromUri(
    root.uri.resolve(
      relativePath.endsWith('/') ? relativePath : '$relativePath/',
    ),
  );

  String _relative(File file) => file.path
      .substring(root.path.length)
      .replaceAll('\\', '/')
      .replaceFirst(RegExp(r'^/'), '');

  String _relativeEntity(FileSystemEntity entity) => entity.path
      .substring(root.path.length)
      .replaceAll('\\', '/')
      .replaceFirst(RegExp(r'^/'), '');

  String _basename(String path) => path.replaceAll('\\', '/').split('/').last;
}
