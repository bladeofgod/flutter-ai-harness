part of '../harness_validator.dart';

/// Native architecture documentation, layout, and dependency contracts.
extension _HarnessNativeArchitecture on _HarnessChecker {
  void _validateNativeArchitectureDocumentation() {
    const architecturePath = 'docs/native-architecture.md';
    final architecture = _file(architecturePath);

    final claude = _file('CLAUDE.md');
    if (!claude.existsSync()) {
      errors.add('缺少项目契约文档：CLAUDE.md');
    } else {
      final importantReferences = _markdownLevelTwoSection(
        claude.readAsStringSync(),
        '重要参考',
      );
      if (importantReferences == null) {
        errors.add('CLAUDE.md 缺少“## 重要参考”区段');
      } else if (!_contentLinksTo(claude, importantReferences, architecture)) {
        errors.add('CLAUDE.md 的“## 重要参考”必须链接 $architecturePath');
      }
    }

    for (final entry in const {
      'docs/architecture.md': '跨运行时总览',
      'docs/infrastructure-modules.md': '基础模块索引',
      'docs/bridge/README.md': 'Bridge 契约',
    }.entries) {
      final source = _file(entry.key);
      if (!source.existsSync()) {
        errors.add('缺少${entry.value}文档：${entry.key}');
      } else if (!_linksTo(source, architecture)) {
        errors.add('${entry.key} 必须链接 $architecturePath');
      }
    }

    if (!architecture.existsSync()) {
      errors.add('缺少原生架构文档：$architecturePath');
      return;
    }

    final contract = _readNativeArchitectureContract(architecture);
    if (contract == null) {
      return;
    }

    _validateExactJsonKeys(contract, const {
      'schemaVersion',
      'hosts',
      'nativeModules',
      'bridgePackages',
      'layoutTemplates',
      'components',
      'dependencyEdges',
      'forbiddenDependencyEdges',
    }, '原生架构契约');
    if (contract['schemaVersion'] != 1) {
      errors.add('$architecturePath 的 schemaVersion 必须是 1');
    }
    _validateNativeArchitectureHosts(contract['hosts']);
    _validateNativeModules(contract['nativeModules']);
    _validateNativeBridgePackages(contract['bridgePackages']);
    _validateNativeLayoutTemplates(contract['layoutTemplates']);
    _validateNativeComponents(contract['components']);

    final dependencies = _nativeDependencyEdges(
      contract['dependencyEdges'],
      'dependencyEdges',
    );
    final forbiddenDependencies = _nativeDependencyEdges(
      contract['forbiddenDependencyEdges'],
      'forbiddenDependencyEdges',
    );
    const requiredDependencies = {
      'android_native_consumer->android_native_module',
      'ios_native_consumer->ios_native_module',
      'flutter_consumer->dart_client',
      'dart_client->channel',
      'channel->android_bridge_adapter',
      'channel->ios_bridge_adapter',
      'android_bridge_adapter->android_native_module',
      'ios_bridge_adapter->ios_native_module',
      'host->native_module',
      'host->bridge_adapter_registration',
    };
    for (final dependency in requiredDependencies) {
      if (dependencies != null && !dependencies.contains(dependency)) {
        errors.add('$architecturePath 的 dependencyEdges 缺少：$dependency');
      }
    }
    if (dependencies != null) {
      for (final dependency in dependencies.difference(requiredDependencies)) {
        errors.add('$architecturePath 的 dependencyEdges 包含未允许边：$dependency');
      }
    }

    const requiredForbiddenDependencies = {'native_module->flutter'};
    if (forbiddenDependencies != null) {
      for (final dependency in requiredForbiddenDependencies) {
        if (!forbiddenDependencies.contains(dependency)) {
          errors.add(
            '$architecturePath 的 forbiddenDependencyEdges 缺少：$dependency',
          );
        }
      }
      for (final dependency in forbiddenDependencies.difference(
        requiredForbiddenDependencies,
      )) {
        errors.add(
          '$architecturePath 的 forbiddenDependencyEdges 包含未声明边：$dependency',
        );
      }
    }
    const nativeModuleMustNotDependOnFlutter = 'native_module->flutter';
    if (dependencies != null &&
        dependencies.contains(nativeModuleMustNotDependOnFlutter)) {
      errors.add(
        '$architecturePath 的 dependencyEdges 不得包含禁止边：'
        '$nativeModuleMustNotDependOnFlutter',
      );
    }
  }

  Map<String, Object?>? _readNativeArchitectureContract(File file) {
    const startMarker = '<!-- native-architecture-contract:start -->';
    const endMarker = '<!-- native-architecture-contract:end -->';
    final content = file.readAsStringSync();
    final start = content.indexOf(startMarker);
    if (start < 0 || content.indexOf(startMarker, start + 1) >= 0) {
      errors.add('${_relative(file)} 必须包含唯一的原生架构契约 start marker');
      return null;
    }
    final end = content.indexOf(endMarker, start + startMarker.length);
    if (end < 0 || content.indexOf(endMarker, end + 1) >= 0) {
      errors.add('${_relative(file)} 必须包含唯一的原生架构契约 end marker');
      return null;
    }

    final lines = content
        .substring(start + startMarker.length, end)
        .trim()
        .split('\n');
    if (lines.length < 3 ||
        lines.first.trim() != '```json' ||
        lines.last.trim() != '```') {
      errors.add('${_relative(file)} 的原生架构契约必须是 JSON fenced block');
      return null;
    }

    try {
      final decoded = jsonDecode(lines.sublist(1, lines.length - 1).join('\n'));
      if (decoded is! Map<String, Object?>) {
        errors.add('${_relative(file)} 的原生架构契约根节点必须是 JSON Object');
        return null;
      }
      return decoded;
    } on FormatException catch (error) {
      errors.add('${_relative(file)} 的原生架构契约不是有效 JSON：${error.message}');
      return null;
    }
  }

  void _validateNativeArchitectureHosts(Object? value) {
    const pathByPlatform = {
      'android': 'app/apps/demo/android/',
      'ios': 'app/apps/demo/ios/',
    };
    final hosts = _nativeContractObjectList(value, 'hosts');
    if (hosts == null) {
      return;
    }
    if (hosts.length != pathByPlatform.length) {
      errors.add('docs/native-architecture.md 的 hosts 必须只声明 Android/iOS Host');
    }

    final seenPlatforms = <String>{};
    for (final host in hosts) {
      _validateExactJsonKeys(host, const {
        'platform',
        'path',
        'status',
      }, 'hosts entry');
      final platform = host['platform'];
      final path = host['path'];
      if (platform is! String || !pathByPlatform.containsKey(platform)) {
        errors.add(
          'docs/native-architecture.md 的 Host platform 必须是 android 或 ios',
        );
        continue;
      }
      if (!seenPlatforms.add(platform)) {
        errors.add('docs/native-architecture.md 的 hosts 重复声明：$platform');
      }
      final expectedPath = pathByPlatform[platform]!;
      if (path != expectedPath) {
        errors.add(
          'docs/native-architecture.md 的 $platform Host path 必须是 $expectedPath',
        );
      } else {
        _validateImplementedDirectory(expectedPath, '$platform Host');
      }
      if (host['status'] != 'implemented') {
        errors.add(
          'docs/native-architecture.md 的 $platform Host 必须标记 implemented',
        );
      }
    }
    for (final platform in pathByPlatform.keys) {
      if (!seenPlatforms.contains(platform)) {
        errors.add('docs/native-architecture.md 的 hosts 缺少：$platform');
      }
    }
  }

  void _validateNativeModules(Object? value) {
    final modules = _nativeContractObjectList(value, 'nativeModules');
    if (modules == null) {
      return;
    }
    for (final module in modules) {
      _validateExactJsonKeys(module, const {
        'platform',
        'path',
        'status',
      }, 'nativeModules entry');
      final platform = module['platform'];
      final path = module['path'];
      final validPath = switch (platform) {
        'android' =>
          path is String &&
              RegExp(r'^app/native/android/[a-z][a-z0-9_-]*/$').hasMatch(path),
        'ios' =>
          path is String &&
              RegExp(
                r'^app/native/ios/[A-Za-z][A-Za-z0-9_-]*/$',
              ).hasMatch(path),
        _ => false,
      };
      if (!validPath) {
        errors.add('docs/native-architecture.md 的 Native Module 必须声明匹配平台的具体路径');
      } else {
        _validateImplementedDirectory(path as String, 'Native Module');
      }
      if (module['status'] != 'implemented') {
        errors.add(
          'docs/native-architecture.md 的 Native Module 必须标记 implemented',
        );
      }
    }
  }

  void _validateNativeBridgePackages(Object? value) {
    final packages = _nativeContractObjectList(value, 'bridgePackages');
    if (packages == null) {
      return;
    }
    for (final package in packages) {
      _validateExactJsonKeys(package, const {
        'path',
        'status',
      }, 'bridgePackages entry');
      final path = package['path'];
      if (path is! String ||
          !RegExp(r'^app/packages/app_[a-z0-9_]+_bridge/$').hasMatch(path)) {
        errors.add('docs/native-architecture.md 的 Bridge Package 路径无效');
      } else {
        _validateImplementedDirectory(path, 'Bridge Package');
      }
      if (package['status'] != 'implemented') {
        errors.add(
          'docs/native-architecture.md 的 Bridge Package 必须标记 implemented',
        );
      }
    }
  }

  void _validateNativeLayoutTemplates(Object? value) {
    if (value is! Map<String, Object?>) {
      errors.add(
        'docs/native-architecture.md 的 layoutTemplates 必须是 JSON Object',
      );
      return;
    }
    const expected = {
      'androidNativeModule': 'app/native/android/<module>/',
      'iosNativeModule': 'app/native/ios/<Module>/',
      'flutterBridgePackage': 'app/packages/app_<capability>_bridge/',
    };
    _validateExactJsonKeys(value, expected.keys.toSet(), 'layoutTemplates');
    for (final template in expected.entries) {
      if (value[template.key] != template.value) {
        errors.add(
          'docs/native-architecture.md 的 ${template.key} 模板必须是 ${template.value}',
        );
      }
    }
  }

  void _validateNativeComponents(Object? value) {
    const required = {
      'host',
      'native_module',
      'dart_client',
      'android_bridge_adapter',
      'ios_bridge_adapter',
    };
    final components = _jsonStringSet(value);
    if (components == null) {
      errors.add('docs/native-architecture.md 的 components 必须是字符串列表');
      return;
    }
    if (value is List<Object?> && components.length != value.length) {
      errors.add('docs/native-architecture.md 的 components 不得重复');
    }
    for (final component in required) {
      if (!components.contains(component)) {
        errors.add('docs/native-architecture.md 的 components 缺少：$component');
      }
    }
    for (final component in components.difference(required)) {
      errors.add('docs/native-architecture.md 的 components 包含未知项：$component');
    }
  }

  Set<String>? _nativeDependencyEdges(Object? value, String field) {
    final items = _nativeContractObjectList(value, field);
    if (items == null) {
      return null;
    }
    final edges = <String>{};
    for (final item in items) {
      _validateExactJsonKeys(item, const {'from', 'to'}, '$field entry');
      final from = item['from'];
      final to = item['to'];
      if (from is! String || from.isEmpty || to is! String || to.isEmpty) {
        errors.add('docs/native-architecture.md 的 $field 必须声明非空 from/to');
        continue;
      }
      final edge = '$from->$to';
      if (!edges.add(edge)) {
        errors.add('docs/native-architecture.md 的 $field 不得重复：$edge');
      }
    }
    return edges;
  }

  List<Map<String, Object?>>? _nativeContractObjectList(
    Object? value,
    String field,
  ) {
    if (value is! List<Object?>) {
      errors.add('docs/native-architecture.md 的 $field 必须是 JSON Array');
      return null;
    }
    final result = <Map<String, Object?>>[];
    for (final item in value) {
      if (item is! Map<String, Object?>) {
        errors.add('docs/native-architecture.md 的 $field 元素必须是 JSON Object');
      } else {
        result.add(item);
      }
    }
    return result;
  }

  void _validateExactJsonKeys(
    Map<String, Object?> value,
    Set<String> expected,
    String label,
  ) {
    final actual = value.keys.toSet();
    for (final key in expected.difference(actual)) {
      errors.add('docs/native-architecture.md 的 $label 缺少字段：$key');
    }
    for (final key in actual.difference(expected)) {
      errors.add('docs/native-architecture.md 的 $label 包含未知字段：$key');
    }
  }

  void _validateImplementedDirectory(String path, String label) {
    if (!_directory(path).existsSync()) {
      errors.add('docs/native-architecture.md 声明的 $label 实现路径不存在：$path');
    }
  }
}
