import 'dart:io';

import 'package:yaml/yaml.dart';

import 'implementation_digest.dart';

/// Explicit claims are immutable task records, separate from historical Review
/// counts. Archived claims still require artifact validation before use.
final class MaintenanceFollowUps {
  MaintenanceFollowUps({
    required Map<String, String> claimedFindings,
    required Set<String> archivedResolutionTaskSlugs,
  }) : claimedFindings = Map.unmodifiable(claimedFindings),
       archivedResolutionTaskSlugs = Set.unmodifiable(
         archivedResolutionTaskSlugs,
       );

  final Map<String, String> claimedFindings;
  final Set<String> archivedResolutionTaskSlugs;

  Set<String> resolvedFindingIdsFor(String sourceSlug) => {
    for (final entry in claimedFindings.entries)
      if (entry.key.startsWith('$sourceSlug#') &&
          archivedResolutionTaskSlugs.contains(entry.value))
        entry.key.substring(sourceSlug.length + 1),
  };
}

/// Validates explicit resolution references without reinterpreting report text.
/// Callers must validate [MaintenanceFollowUps.archivedResolutionTaskSlugs]
/// through the Harness artifact rules before treating those claims as closed.
MaintenanceFollowUps loadMaintenanceFollowUps(Directory root) {
  final claimedFindings = <String, String>{};
  final archivedResolutionTaskSlugs = <String>{};
  final tasks = <String, ({File file, bool archived})>{};
  for (final directory in const ['docs/tasks', 'docs/tasks/done']) {
    for (final file in listMaintenanceMarkdownFiles(root, directory)) {
      final slug = _basename(file.path).replaceFirst(RegExp(r'\.md$'), '');
      if (tasks.containsKey(slug)) {
        throw FormatException('重复任务 slug：$slug');
      }
      tasks[slug] = (file: file, archived: directory.endsWith('/done'));
    }
  }

  for (final entry in tasks.entries) {
    final task = entry.value;
    final metadata = readMaintenanceFrontmatter(task.file);
    if (metadata == null || !metadata.containsKey('resolvesReviewFindings')) {
      continue;
    }
    final slug = entry.key;
    final taskPath = 'docs/tasks/${task.archived ? 'done/' : ''}$slug.md';
    if (!_slugPattern.hasMatch(slug)) {
      throw FormatException('任务卡路径无效：$taskPath');
    }
    final rawReferences = metadata['resolvesReviewFindings'];
    if (rawReferences is! YamlList ||
        rawReferences.isEmpty ||
        rawReferences.any((value) => value is! String)) {
      throw FormatException(
        '$taskPath 的 resolvesReviewFindings 必须是非空问题引用字符串列表',
      );
    }
    for (final reference in rawReferences.cast<String>()) {
      final match = _referencePattern.firstMatch(reference);
      if (match == null) {
        throw FormatException('$taskPath 的 Review 问题引用格式无效：$reference');
      }
      final sourceSlug = match.group(1)!;
      if (sourceSlug == slug) {
        throw FormatException('$taskPath 的 Review 问题引用不得指向自身：$reference');
      }
      final previous = claimedFindings[reference];
      if (previous != null) {
        throw FormatException(
          '$taskPath 的 Review 问题引用重复：$reference（已由 $previous 声明）',
        );
      }
      if (tasks[sourceSlug]?.archived != true) {
        throw FormatException('$taskPath 的 Review 问题来源必须是已归档任务：$reference');
      }
      final reviewPath = 'docs/reviews/execute-$sourceSlug.md';
      final review = maintenanceRepositoryFile(root, reviewPath);
      final source = readMaintenanceFrontmatter(review);
      if (source == null ||
          source['task'] != sourceSlug ||
          source['status'] != 'passed' ||
          source['p0'] != 0 ||
          source['p1'] != 0 ||
          source['p2'] is! int ||
          (source['p2'] as int) < 0) {
        throw FormatException('$reviewPath 的问题来源必须声明合法的已通过 Review 计数');
      }
      final ordinal = int.tryParse(match.group(2)!);
      if (ordinal == null || ordinal > (source['p2'] as int)) {
        throw FormatException('$taskPath 的 Review 问题引用不存在或越界：$reference');
      }
      claimedFindings[reference] = slug;
    }
    if (task.archived) {
      archivedResolutionTaskSlugs.add(slug);
    }
  }
  return MaintenanceFollowUps(
    claimedFindings: claimedFindings,
    archivedResolutionTaskSlugs: archivedResolutionTaskSlugs,
  );
}

const _slug = r'[a-z][a-z0-9]*(?:-[a-z0-9]+)*';
final _slugPattern = RegExp('^$_slug\$');
final _referencePattern = RegExp('^($_slug)#p2-([1-9][0-9]*)\$');

/// Lists matching direct files only, rejecting symbolic links and special nodes
/// before any content is read. Missing optional directories yield no files.
List<File> listMaintenanceMarkdownFiles(
  Directory root,
  String relativeDirectory, {
  String prefix = '',
}) {
  if (!_validateRepositoryNode(
    root,
    relativeDirectory,
    FileSystemEntityType.directory,
    allowMissing: true,
  )) {
    return const [];
  }
  final directory = Directory.fromUri(root.uri.resolve('$relativeDirectory/'));
  final result = <File>[];
  for (final entity in directory.listSync(followLinks: false)) {
    final name = _basename(entity.path);
    if (name.startsWith(prefix) && name.endsWith('.md')) {
      result.add(maintenanceRepositoryFile(root, '$relativeDirectory/$name'));
    }
  }
  result.sort((left, right) => left.path.compareTo(right.path));
  return result;
}

File maintenanceRepositoryFile(Directory root, String relativePath) {
  _validateRepositoryNode(root, relativePath, FileSystemEntityType.file);
  return File.fromUri(root.uri.resolve(relativePath));
}

bool isRegularMaintenanceRepositoryFile(Directory root, String relativePath) {
  try {
    maintenanceRepositoryFile(root, relativePath);
    return true;
  } on FormatException {
    return false;
  } on FileSystemException {
    return false;
  }
}

bool _validateRepositoryNode(
  Directory root,
  String relativePath,
  FileSystemEntityType expectedType, {
  bool allowMissing = false,
}) {
  if (!isCanonicalRepositoryRelativePath(relativePath)) {
    throw const FormatException('维护索引路径必须是规范的仓库相对路径');
  }
  if (FileSystemEntity.typeSync(root.path, followLinks: false) !=
      FileSystemEntityType.directory) {
    throw const FormatException('维护索引仓库根目录必须是普通非符号链接目录');
  }
  final segments = relativePath.split('/');
  var current = root.path;
  for (var index = 0; index < segments.length; index += 1) {
    current = '$current${Platform.pathSeparator}${segments[index]}';
    final type = FileSystemEntity.typeSync(current, followLinks: false);
    if (type == FileSystemEntityType.notFound && allowMissing) {
      return false;
    }
    final expected = index == segments.length - 1
        ? expectedType
        : FileSystemEntityType.directory;
    if (type != expected) {
      throw FormatException('$relativePath 必须是仓库内普通非符号链接路径');
    }
  }
  return true;
}

/// Legacy metadata remains optional. Malformed metadata that attempts to
/// declare the new resolution field is rejected instead of silently ignored.
YamlMap? readMaintenanceFrontmatter(File file) {
  final lines = file.readAsLinesSync();
  final declaresResolution = lines.any(
    (line) => line.contains('resolvesReviewFindings'),
  );
  if (lines.isEmpty || lines.first.trim() != '---') {
    if (declaresResolution) {
      throw FormatException(
        '${_basename(file.path)} 的问题关闭声明缺少 YAML frontmatter',
      );
    }
    return null;
  }
  final end = lines.indexWhere((line) => line.trim() == '---', 1);
  if (end < 0) {
    if (declaresResolution) {
      throw FormatException('${_basename(file.path)} 的问题关闭声明 frontmatter 未闭合');
    }
    return null;
  }
  try {
    final metadata = loadYaml(lines.sublist(1, end).join('\n'));
    if (metadata is YamlMap) {
      return metadata;
    }
    if (declaresResolution) {
      throw FormatException(
        '${_basename(file.path)} 的问题关闭声明 frontmatter 必须是 Map',
      );
    }
    return null;
  } on YamlException {
    if (declaresResolution) {
      throw FormatException('${_basename(file.path)} 的问题关闭声明 YAML 无效');
    }
    return null;
  }
}

String _basename(String path) => path.replaceAll('\\', '/').split('/').last;
