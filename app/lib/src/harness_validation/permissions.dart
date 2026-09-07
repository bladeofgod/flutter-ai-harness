part of '../harness_validator.dart';

const _claudeRequiredHarnessAllowRules = [
  'Edit(.claude/agents/**)',
  'Edit(.claude/commands/**)',
  'Edit(.claude/memories/**)',
  'Edit(.claude/skills/**)',
];

const _claudeApprovedDefaultFileRules = {
  'Edit(app/**)',
  'Edit(protos/**)',
  'Edit(docs/**)',
  'Edit(README.md)',
  ..._claudeRequiredHarnessAllowRules,
};

const _claudeApprovedAllowRules = {
  'Read(**)',
  ..._claudeApprovedDefaultFileRules,
};

const _claudeRequiredAskRules = [
  'Edit(CLAUDE.md)',
  'Edit(Makefile)',
  'Edit(scripts/**)',
  'Edit(docs/reviews/**)',
  'Edit(docs/tasks/done/**)',
  'Edit(app/lib/src/harness_validator.dart)',
  'Edit(app/tool/**)',
  'Edit(.claude/settings.json)',
  'Edit(.mcp.json)',
  'Edit(.github/**)',
  'Edit(.claude/agents/security-reviewer.md)',
  'Edit(.claude/agents/harness-reviewer.md)',
  'Edit(.claude/agents/task-executor.md)',
  'Edit(.claude/commands/execute-tasks.md)',
  'Edit(.claude/commands/review-changes.md)',
  'Edit(.claude/commands/review-security.md)',
  'Edit(.claude/commands/fix-review-findings.md)',
  'Edit(.claude/commands/check-release.md)',
  'Bash(bash *)',
  'Bash(sh *)',
  'Bash(zsh *)',
  'Bash(python *)',
  'Bash(python3 *)',
  'Bash(node *)',
  'Bash(ruby *)',
  'Bash(perl *)',
  'Bash(curl *)',
  'Bash(wget *)',
  'Bash(rm *)',
  'Bash(mv *)',
  'Bash(cp *)',
  'Bash(tee *)',
  'Bash(sed *)',
  'Bash(find *)',
  'Bash(xargs *)',
  'Bash(git *)',
  'Bash(make *)',
  'Bash(dart *)',
  'Bash(flutter *)',
  'Bash(fvm *)',
  'Bash(melos *)',
  'Bash(marionette_mcp *)',
  'Bash(protoc *)',
];

const _claudeRequiredDenyRules = [
  'Edit(AGENTS.md)',
  'Edit(**/AGENTS.md)',
  'Edit(.agents/**)',
  'Edit(.codex/**)',
  'Read(**/.env*)',
  'Edit(**/.env*)',
  'Bash(rm -rf *)',
  'Bash(git reset *)',
  'Bash(git clean *)',
  'Bash(git checkout -- *)',
  'Bash(git restore *)',
];

const _claudePermissionPathRoots = [
  '.claude',
  '.github',
  '.mcp.json',
  'app/.fvmrc',
  'app/lib/src/harness_validation',
  'app/lib/src/maintenance_follow_ups.dart',
  'CLAUDE.md',
  'Makefile',
];

/// Claude permission tiers and protected-path preflight.
extension _HarnessPermissions on _HarnessChecker {
  void _validateClaudePermissions() {
    const path = '.claude/settings.json';
    final file = _file(path);
    if (!file.existsSync()) {
      return;
    }
    try {
      final document = jsonDecode(file.readAsStringSync());
      if (document is! Map<String, Object?> ||
          document['permissions'] is! Map<String, Object?>) {
        errors.add('$path 必须声明 permissions');
        return;
      }
      final permissions = document['permissions'] as Map<String, Object?>;
      final allow = _jsonStringSet(permissions['allow']);
      final ask = _jsonStringSet(permissions['ask']);
      final deny = _jsonStringSet(permissions['deny']);
      if (allow == null || ask == null || deny == null) {
        errors.add('$path 的 permissions.allow/ask/deny 必须是字符串列表');
        return;
      }
      if (allow.contains('Bash(git *)')) {
        errors.add('$path 不得无条件允许全部 Git 命令');
      }
      final unexpectedBashRules =
          allow
              .where((rule) => rule == 'Bash' || rule.startsWith('Bash('))
              .where((rule) => rule != 'Bash(git *)')
              .toList()
            ..sort();
      for (final rule in unexpectedBashRules) {
        errors.add('$path 不得默认允许未登记的 Bash 命令：$rule');
      }
      final unexpectedToolRules =
          allow
              .where((rule) => !_claudeApprovedAllowRules.contains(rule))
              .where(
                (rule) =>
                    rule != 'Bash(git *)' &&
                    !(rule == 'Bash' || rule.startsWith('Bash(')) &&
                    !_isClaudeFileModificationRule(rule),
              )
              .toList()
            ..sort();
      for (final rule in unexpectedToolRules) {
        errors.add('$path 不得默认允许未登记的工具权限：$rule');
      }
      final unexpectedFileRules =
          allow
              .where(_isClaudeFileModificationRule)
              .where((rule) => !_claudeApprovedDefaultFileRules.contains(rule))
              .toList()
            ..sort();
      for (final rule in unexpectedFileRules) {
        errors.add('$path 不得默认允许未分层文件修改：$rule');
      }
      for (final required in _claudeRequiredHarnessAllowRules) {
        if (!allow.contains(required)) {
          errors.add('$path 缺少 Harness 事实源默认维护规则：$required');
        }
      }
      for (final required in _claudeRequiredAskRules) {
        if (!ask.contains(required)) {
          errors.add('$path 缺少受保护配置显式授权规则：$required');
        }
      }
      // Legacy fixture roots do not ship these implementations. Once deployed,
      // every extracted rule and resolution reader retains explicit approval.
      const implementationRules = {
        'app/lib/src/harness_validation':
            'Edit(app/lib/src/harness_validation/**)',
        'app/lib/src/maintenance_follow_ups.dart':
            'Edit(app/lib/src/maintenance_follow_ups.dart)',
      };
      for (final entry in implementationRules.entries) {
        if (FileSystemEntity.typeSync(
                  _file(entry.key).path,
                  followLinks: false,
                ) !=
                FileSystemEntityType.notFound &&
            !ask.contains(entry.value)) {
          errors.add('$path 缺少受保护配置显式授权规则：${entry.value}');
        }
      }
      for (final required in _claudeRequiredDenyRules) {
        if (!deny.contains(required)) {
          errors.add(
            required.startsWith('Bash(git ')
                ? '$path 缺少破坏性 Git 拒绝规则：$required'
                : '$path 缺少强制拒绝规则：$required',
          );
        }
      }
    } on FormatException {
      // _validateJson reports the actionable syntax error.
    }
  }

  Set<String>? _jsonStringSet(Object? value) {
    if (value is! List<Object?> || value.any((item) => item is! String)) {
      return null;
    }
    return value.cast<String>().toSet();
  }

  bool _isClaudeFileModificationRule(String rule) =>
      rule == 'Edit' ||
      rule.startsWith('Edit(') ||
      rule == 'Write' ||
      rule.startsWith('Write(');

  bool _validateClaudePermissionPathNodes() {
    final reported = <String>{};
    var valid = true;
    for (final relativeRoot in _claudePermissionPathRoots) {
      final segments = relativeRoot.split('/');
      var currentPath = root.path;
      FileSystemEntityType? terminalType;
      var missing = false;
      for (var index = 0; index < segments.length; index += 1) {
        currentPath = '$currentPath${Platform.pathSeparator}${segments[index]}';
        final type = FileSystemEntity.typeSync(currentPath, followLinks: false);
        if (type == FileSystemEntityType.notFound) {
          missing = true;
          break;
        }
        if (type == FileSystemEntityType.link ||
            (type != FileSystemEntityType.directory &&
                type != FileSystemEntityType.file)) {
          _reportPermissionPathNode(currentPath, reported);
          valid = false;
          missing = true;
          break;
        }
        terminalType = type;
        if (index < segments.length - 1 &&
            type != FileSystemEntityType.directory) {
          missing = true;
          break;
        }
      }
      if (missing || terminalType != FileSystemEntityType.directory) {
        continue;
      }
      try {
        for (final entity in Directory(
          currentPath,
        ).listSync(recursive: true, followLinks: false)) {
          final type = FileSystemEntity.typeSync(
            entity.path,
            followLinks: false,
          );
          if (type == FileSystemEntityType.link ||
              (type != FileSystemEntityType.directory &&
                  type != FileSystemEntityType.file)) {
            _reportPermissionPathNode(entity.path, reported);
            valid = false;
          }
        }
      } on FileSystemException {
        errors.add('权限控制路径无法读取：$relativeRoot');
        valid = false;
      }
    }
    return valid;
  }

  void _reportPermissionPathNode(String path, Set<String> reported) {
    final relative = path
        .substring(root.path.length)
        .replaceAll('\\', '/')
        .replaceFirst(RegExp(r'^/'), '');
    if (reported.add(relative)) {
      errors.add('权限控制路径不得包含符号链接或特殊文件：$relative');
    }
  }
}
