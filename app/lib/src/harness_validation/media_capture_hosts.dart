part of '../harness_validator.dart';

/// Media Capture Android/iOS host registration and build integration.
extension _HarnessMediaCaptureHosts on _HarnessChecker {
  void _validateMediaCaptureIntegrationHost() {
    const pubspecPath = 'app/apps/demo/pubspec.yaml';
    const plistPath = 'app/apps/demo/ios/Runner/Info.plist';
    const projectPath = 'app/apps/demo/ios/Runner.xcodeproj/project.pbxproj';
    const appDelegatePath = 'app/apps/demo/ios/Runner/AppDelegate.swift';
    const ignorePath = 'app/apps/demo/ios/.gitignore';
    const androidManifestPath =
        'app/apps/demo/android/app/src/main/AndroidManifest.xml';
    const androidActivityPath =
        'app/apps/demo/android/app/src/main/kotlin/com/example/demo_app/MainActivity.kt';

    final pubspec = _file(pubspecPath);
    if (!pubspec.existsSync()) {
      errors.add('缺少 Demo Host pubspec：$pubspecPath');
    } else {
      try {
        final value = loadYaml(pubspec.readAsStringSync());
        if (value is! YamlMap ||
            value['flutter'] is! YamlMap ||
            (value['flutter'] as YamlMap)['config'] is! YamlMap ||
            ((value['flutter'] as YamlMap)['config']
                    as YamlMap)['enable-swift-package-manager'] !=
                true) {
          errors.add('$pubspecPath 必须启用项目级 Flutter Swift Package Manager');
        }
      } on YamlException catch (error) {
        errors.add('$pubspecPath YAML 无效：${error.message}');
      }
    }

    final plist = _file(plistPath);
    if (!plist.existsSync()) {
      errors.add('缺少 Demo Host Info.plist：$plistPath');
    } else {
      try {
        final document = XmlDocument.parse(plist.readAsStringSync());
        final plistElements = document.findAllElements('plist').toList();
        final dictionaries = plistElements.length == 1
            ? plistElements.single.children
                  .whereType<XmlElement>()
                  .where((element) => element.name.local == 'dict')
                  .toList()
            : const <XmlElement>[];
        if (dictionaries.length != 1) {
          errors.add('$plistPath 必须包含唯一的 plist/dict 根节点');
        } else {
          final entries = dictionaries.single.children
              .whereType<XmlElement>()
              .toList();
          for (final key in const [
            'NSCameraUsageDescription',
            'NSMicrophoneUsageDescription',
          ]) {
            final indexes = <int>[
              for (var index = 0; index < entries.length; index += 1)
                if (entries[index].name.local == 'key' &&
                    entries[index].innerText == key)
                  index,
            ];
            final valid =
                indexes.length == 1 &&
                indexes.single + 1 < entries.length &&
                entries[indexes.single + 1].name.local == 'string' &&
                entries[indexes.single + 1].innerText.trim().isNotEmpty;
            if (!valid) {
              errors.add('$plistPath 必须精确声明一个非空 String $key');
            }
          }
        }
      } on XmlParserException catch (error) {
        errors.add('$plistPath XML 无效：${error.message}');
      }
    }

    final project = _file(projectPath);
    final projectContent = project.existsSync()
        ? project.readAsStringSync()
        : '';
    for (final required in const [
      'FlutterGeneratedPluginSwiftPackage in Frameworks',
      'XCLocalSwiftPackageReference "Flutter/ephemeral/Packages/FlutterGeneratedPluginSwiftPackage"',
      'productName = FlutterGeneratedPluginSwiftPackage;',
    ]) {
      if (!projectContent.contains(required)) {
        errors.add('$projectPath 缺少真实 Runner SwiftPM 接线：$required');
      }
    }
    if (RegExp(
      r'/(Users|home)/|Flutter\.xcframework',
    ).hasMatch(projectContent)) {
      errors.add('$projectPath 不得包含本机绝对路径或 Flutter binary 手工接线');
    }

    final appDelegate = _file(appDelegatePath);
    final appDelegateContent = appDelegate.existsSync()
        ? appDelegate.readAsStringSync()
        : '';
    final registrantCalls = RegExp(
      r'GeneratedPluginRegistrant\.register\(',
    ).allMatches(appDelegateContent).length;
    final implicitEngineRegistrations = RegExp(
      r'GeneratedPluginRegistrant\.register\(\s*with:\s*engineBridge\.pluginRegistry\s*\)',
    ).allMatches(appDelegateContent).length;
    final implicitEngineCallbacks = RegExp(
      r'func\s+didInitializeImplicitFlutterEngine\(\s*_\s+engineBridge:\s*FlutterImplicitEngineBridge\s*\)',
    ).allMatches(appDelegateContent).length;
    final implicitEngineDelegates = RegExp(
      r'\bFlutterImplicitEngineDelegate\b',
    ).allMatches(appDelegateContent).length;
    if (registrantCalls != 1 ||
        implicitEngineRegistrations != 1 ||
        implicitEngineCallbacks != 1 ||
        implicitEngineDelegates != 1) {
      errors.add(
        '$appDelegatePath 必须只使用 Flutter 3.41 UIScene 标准 '
        'GeneratedPluginRegistrant 装配',
      );
    }
    for (final forbidden in const [
      'MethodChannel',
      'fileUri',
      'mediaHandle',
      'exportHandle',
      'MediaCaptureCore',
    ]) {
      if (appDelegateContent.contains(forbidden)) {
        errors.add('$appDelegatePath 不得处理 Media Capture 状态、Wire 或 locator');
      }
    }

    final ignore = _file(ignorePath);
    if (!ignore.existsSync() ||
        !ignore.readAsStringSync().contains('Flutter/ephemeral/')) {
      errors.add('$ignorePath 必须排除 Flutter ephemeral package');
    }

    final androidManifest = _file(androidManifestPath);
    final androidManifestContent = androidManifest.existsSync()
        ? androidManifest.readAsStringSync()
        : '';
    for (final permission in const [
      'android.permission.CAMERA',
      'android.permission.RECORD_AUDIO',
    ]) {
      if (RegExp(
            RegExp.escape(permission),
          ).allMatches(androidManifestContent).length !=
          1) {
        errors.add('$androidManifestPath 必须精确声明一个 $permission');
      }
    }
    if (RegExp(
      r'READ_EXTERNAL_STORAGE|WRITE_EXTERNAL_STORAGE|READ_MEDIA_',
    ).hasMatch(androidManifestContent)) {
      errors.add('$androidManifestPath 不得为 Media Capture 增加共享存储权限');
    }
    final androidActivity = _file(androidActivityPath);
    final activityContent = androidActivity.existsSync()
        ? androidActivity.readAsStringSync()
        : '';
    if (!activityContent.contains('class MainActivity : FlutterActivity()') ||
        RegExp(
          r'MethodChannel|fileUri|mediaHandle|exportHandle|MediaCapture',
        ).hasMatch(activityContent)) {
      errors.add('$androidActivityPath 必须保持纯 FlutterActivity Host 装配边界');
    }

    final makefile = _file('Makefile');
    final makefileContent = makefile.existsSync()
        ? makefile.readAsStringSync()
        : '';
    for (final required in const [
      'media-capture-android:\n\tbash scripts/quality/media-capture-android.sh',
      'media-capture-ios:\n\tbash scripts/quality/media-capture-ios.sh',
    ]) {
      if (!makefileContent.contains(required)) {
        errors.add('Makefile 缺少独立 Media Capture 平台门禁');
      }
    }
  }
}
