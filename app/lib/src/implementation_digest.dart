import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';

bool isCanonicalRepositoryRelativePath(String path) {
  if (path.isEmpty ||
      path != path.trim() ||
      File(path).isAbsolute ||
      path.contains('\\') ||
      path.contains('%') ||
      path.contains(':') ||
      path.codeUnits.any((unit) => unit < 0x20 || unit > 0x7e) ||
      RegExp(r'[*?\[\]{}]').hasMatch(path)) {
    return false;
  }
  final segments = path.split('/');
  return segments.every(
    (segment) =>
        segment.isNotEmpty &&
        segment != '.' &&
        segment != '..' &&
        !segment.endsWith('.') &&
        !segment.endsWith(' '),
  );
}

String canonicalImplementationPathKey(String path) => path.toLowerCase();

bool isCanonicalImplementationPath(String path) {
  if (!isCanonicalRepositoryRelativePath(path)) {
    return false;
  }
  final key = canonicalImplementationPathKey(path);
  return key != 'docs/reviews' && !key.startsWith('docs/reviews/');
}

String calculateImplementationDigest(
  Directory root,
  Iterable<String> relativePaths,
) {
  final paths = relativePaths.toList(growable: false);
  if (paths.isEmpty) {
    throw const FormatException('实现摘要至少需要一个文件');
  }
  if (paths.any((path) => !isCanonicalImplementationPath(path))) {
    throw const FormatException('实现文件必须使用规范的仓库相对路径');
  }
  final canonicalKeys = paths.map(canonicalImplementationPathKey).toSet();
  if (canonicalKeys.length != paths.length) {
    throw const FormatException('实现文件路径不得重复或使用大小写别名');
  }
  final sortedPaths = paths.toList()..sort();

  final bytes = BytesBuilder(copy: false);
  final resolvedRoot = root.resolveSymbolicLinksSync();
  final rootPrefix = '$resolvedRoot${Platform.pathSeparator}';
  for (final path in sortedPaths) {
    final platformPath = path.split('/').join(Platform.pathSeparator);
    final file = File('$resolvedRoot${Platform.pathSeparator}$platformPath');
    if (!file.existsSync()) {
      throw FormatException('实现文件不存在：$path');
    }
    if (!file.resolveSymbolicLinksSync().startsWith(rootPrefix)) {
      throw FormatException('实现文件不得越出仓库：$path');
    }
    bytes
      ..add(utf8.encode(path))
      ..addByte(0)
      ..add(file.readAsBytesSync())
      ..addByte(0);
  }
  return sha256.convert(bytes.takeBytes()).toString();
}
