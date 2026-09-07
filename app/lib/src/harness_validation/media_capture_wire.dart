part of '../harness_validator.dart';

/// Media Capture Wire entry points, identity, platforms, and version history.
extension _HarnessMediaCaptureWire on _HarnessChecker {
  void _validateWireContracts() {
    const schemaPath = 'docs/bridge/contracts/wire.schema.json';
    const contractPath = 'docs/bridge/contracts/media-capture.wire.json';
    const capabilityPath =
        'docs/infrastructure/contracts/media-capture.capability.json';
    const detailPath = 'docs/bridge/media-capture.md';
    const goldenPath =
        'app/packages/app_media_capture_bridge/test/contracts/'
        'media-capture-v4-v3.golden.json';

    final schema = _readJsonObject(schemaPath, 'Wire JSON Schema');
    final contract = _readJsonObject(
      contractPath,
      'Media Capture Wire Contract',
    );
    final capability = _readJsonObject(
      capabilityPath,
      'Media Capture Capability Contract',
    );
    final golden = _readJsonObject(
      goldenPath,
      'Media Capture cross-runtime golden vectors',
    );
    final detail = _file(detailPath);

    if (!detail.existsSync()) {
      errors.add('缺少 Media Capture Bridge 文档：$detailPath');
    } else {
      for (final target in [
        _file(schemaPath),
        _file(contractPath),
        _file(capabilityPath),
        _file('docs/infrastructure/media-capture.md'),
        _file('docs/native-architecture.md'),
        _file('docs/bridge/README.md'),
      ]) {
        if (!_linksTo(detail, target)) {
          errors.add('$detailPath 必须链接 ${_relative(target)}');
        }
      }
    }

    if (schema != null) {
      _validateWireSchema(schema, schemaPath);
    }
    if (contract != null && capability != null) {
      _validateMediaCaptureWire(contract, capability, contractPath);
      final methods = _wireObjectsById(
        contract['methods'],
        'id',
        '$contractPath methods',
      );
      if (detail.existsSync() &&
          !detail.readAsStringSync().contains('${methods.length} 个 method')) {
        errors.add('$detailPath 的平台一致性 method 数量必须与 Wire current shape 一致');
      }
      if (golden != null) {
        _validateMediaCaptureCrossRuntimeGolden(
          golden,
          contract,
          capability,
          goldenPath,
        );
      }
    }
    _validateMediaCaptureIntegrationHost();
  }

  void _validateMediaCaptureWire(
    Map<String, Object?> wire,
    Map<String, Object?> capability,
    String path,
  ) {
    _validateCapabilityExactKeys(wire, const {
      r'$schema',
      'contractId',
      'wireVersion',
      'capability',
      'payloadKeyStyle',
      'channels',
      'fieldMappings',
      'transportConstraints',
      'payloads',
      'failurePayloads',
      'methods',
      'failureDelivery',
      'events',
      'asyncFailures',
      'errors',
      'errorDetailFields',
      'coverage',
      'platform',
      'lifecycle',
      'transferStore',
      'security',
      'changeLog',
      'codeGeneration',
    }, '$path 根节点');
    if (wire[r'$schema'] != './wire.schema.json' ||
        wire['contractId'] != 'media_capture_wire') {
      errors.add('$path 必须引用固定 Wire Schema 并声明 media_capture_wire');
    }
    if (wire['wireVersion'] != 3 || wire.containsKey('capabilityVersion')) {
      errors.add('$path 必须独立声明 wireVersion 3，且不得用 capabilityVersion 替代');
    }
    if (wire['payloadKeyStyle'] != 'lower_camel_case') {
      errors.add('$path Payload key 必须统一使用 lowerCamelCase');
    }
    final wireCapability = _validateWireCapabilityReference(
      wire['capability'],
      wire['wireVersion'],
      capability,
      path,
    );
    _validateWireChannels(wire['channels'], path);
    _validateWireCodeGeneration(wire['codeGeneration'], wire, path);

    final v3Transport = _validateMediaCaptureWireTransportProjection(
      wire,
      wireCapability,
      '$path Capability V4 transfer projection',
    );
    _validateWireTransferStore(wire['transferStore'], path);
    final v3Capability = _buildMediaCaptureV3TransportProjection(
      wireCapability,
      path,
    );
    _validateMediaCaptureV3ProjectionIsolation(v3Capability, path);
    final v2Projection = _buildMediaCaptureV2TransportProjection(
      wire,
      v3Capability,
      path,
    );
    _validateMediaCaptureWireTransportProjection(
      v2Projection.wire,
      v2Projection.capability,
      '$path Capability V2 transport projection',
    );
    _validateWirePlatform(wire['platform'], path);
    _validateWireLifecycle(
      wire['lifecycle'],
      wireCapability,
      v3Transport.methods,
      path,
    );
    _validateWireSecurity(wire['security'], v3Transport.fieldMappings, path);
    _validateWireChangeLog(wire['changeLog'], path);
  }

  Map<String, Object?> _validateWireCapabilityReference(
    Object? value,
    Object? wireVersion,
    Map<String, Object?> capability,
    String path,
  ) {
    final reference = _capabilityObject(value, '$path capability');
    if (reference == null) {
      return capability;
    }
    _validateCapabilityExactKeys(reference, const {
      'contractId',
      'contractPath',
      'compatibleCapabilityVersions',
    }, '$path capability');
    if (reference['contractId'] != capability['contractId'] ||
        reference['contractPath'] !=
            '../../infrastructure/contracts/media-capture.capability.json') {
      errors.add('$path capability 引用必须指向当前 Media Capture Capability');
    }
    final versionsValue = reference['compatibleCapabilityVersions'];
    if (versionsValue is! List<Object?> ||
        versionsValue.isEmpty ||
        versionsValue.any((item) => item is! int || item < 1) ||
        versionsValue.toSet().length != versionsValue.length) {
      errors.add('$path 必须声明非空且唯一的正整数 Capability 兼容版本');
      return capability;
    }
    final versions = versionsValue.cast<int>().toSet();
    if (wireVersion != 3 ||
        capability['capabilityVersion'] != 4 ||
        !_sameStringSet(versions.map((item) => '$item').toSet(), const {'4'})) {
      errors.add('$path Wire V3 必须精确兼容 Capability V4');
    }
    return capability;
  }

  void _validateWireChannels(Object? value, String path) {
    final channels = _wireObjectsById(value, 'id', '$path channels');
    const expected = {
      'commands': 'method_channel|com.example.media_capture.commands',
      'events': 'event_channel|com.example.media_capture.events',
    };
    if (!_sameStringSet(channels.keys.toSet(), expected.keys.toSet())) {
      errors.add('$path 必须精确声明 commands 与 events Channel');
    }
    for (final entry in channels.entries) {
      _validateCapabilityExactKeys(entry.value, const {
        'id',
        'kind',
        'name',
      }, '$path channel ${entry.key}');
      final signature = '${entry.value['kind']}|${entry.value['name']}';
      if (expected[entry.key] != signature) {
        errors.add('$path channel ${entry.key} 的 kind/name 不匹配');
      }
    }
  }

  void _validateWirePlatformSupport(Object? value, String label) {
    final support = _capabilityObject(value, '$label platformSupport');
    if (support == null) {
      return;
    }
    _validateCapabilityExactKeys(support, const {
      'android',
      'ios',
    }, '$label platformSupport');
    if (support['android'] != 'supported' || support['ios'] != 'supported') {
      errors.add('$label 必须显式支持 Android 与 iOS');
    }
  }

  void _validateWirePlatform(Object? value, String path) {
    final platform = _capabilityObject(value, '$path platform');
    if (platform == null) {
      return;
    }
    _validateCapabilityExactKeys(platform, const {
      'supported',
      'semanticParity',
      'differences',
    }, '$path platform');
    final supported =
        _capabilityStringSet(
          platform['supported'],
          '$path platform.supported',
        ) ??
        <String>{};
    if (!_sameStringSet(supported, const {'android', 'ios'}) ||
        platform['semanticParity'] != 'required') {
      errors.add('$path platform 必须要求 Android/iOS 语义一致');
    }
    final differences = _wireObjectsById(
      platform['differences'],
      'id',
      '$path platform.differences',
    );
    const Map<String, ({String platform, String description})> expected = {
      'android_ui_thread_dispatch': (
        platform: 'android',
        description:
            'The Android Adapter dispatches Channel results and events through the Android main thread.',
      ),
      'ios_main_actor_dispatch': (
        platform: 'ios',
        description:
            'The iOS Adapter dispatches Channel results and events through the main actor or main queue.',
      ),
      'android_private_cache_transfer_root': (
        platform: 'android',
        description:
            'The Android Adapter creates transfer files under a plugin-owned application-private cache transfer root.',
      ),
      'ios_private_cache_transfer_root': (
        platform: 'ios',
        description:
            'The iOS Adapter creates transfer files under a plugin-owned application-private cache transfer root.',
      ),
    };
    if (!_sameStringSet(differences.keys.toSet(), expected.keys.toSet())) {
      errors.add(
        '$path platform differences 必须只描述两端 callback 调度和私有 cache transfer root',
      );
    }
    for (final entry in differences.entries) {
      _validateCapabilityExactKeys(entry.value, const {
        'platform',
        'id',
        'description',
      }, '$path platform difference ${entry.key}');
      if (entry.value['platform'] != expected[entry.key]?.platform ||
          entry.value['description'] != expected[entry.key]?.description) {
        errors.add('$path platform difference ${entry.key} 不完整');
      }
    }
  }

  void _validateWireChangeLog(Object? value, String path) {
    final entries = _capabilityObjectList(value, '$path changeLog');
    if (entries == null || entries.length != 3) {
      errors.add('$path changeLog 必须包含 Wire V1/V2 历史和当前 Wire V3 记录');
      return;
    }
    final byVersion = <int, Map<String, Object?>>{};
    for (final entry in entries) {
      _validateCapabilityExactKeys(entry, const {
        'wireVersion',
        'compatibleCapabilityVersions',
        'description',
      }, '$path changeLog');
      final version = entry['wireVersion'];
      if (version is int) {
        byVersion[version] = entry;
      }
    }
    final expected = <int, ({List<int> versions, String description})>{
      1: (
        versions: [1],
        description:
            'Initial typed Media Capture mapping with bounded transport, typed error details, listener and host lifecycle policy, and direct Capability failure-emission coverage; callback-scoped native media reads are intentionally not exposed.',
      ),
      2: (
        versions: [2, 3],
        description:
            'Adds a full-screen presentation method and sanitized bounded thumbnail bytes; Capability V3 module-defined render surfaces and internals remain Native-only, so the existing Version 2 Channel shape is unchanged while supporting Capability Versions 2 and 3.',
      ),
      3: (
        versions: [4],
        description:
            'Adds scoped one-time materialize and release methods for Capability V4 bounded export using an Adapter-owned private cache store, plus a request-correlated Adapter presentation dismiss method for Flutter lifecycle cleanup. Transfer uses 128-bit CSPRNG export handles, fixed native sink and length bindings, canonical short-lived file URI locators, closed media metadata, optional SHA-256 integrity, bounded tombstones, and ordered cleanup while preserving Wire V1/V2 history; dismiss is supported by both Android and iOS adapters.',
      ),
    };
    if (byVersion.length != 3 ||
        !byVersion.containsKey(1) ||
        !byVersion.containsKey(2) ||
        !byVersion.containsKey(3)) {
      errors.add('$path changeLog 必须精确保留 Wire V1/V2/V3 版本集合');
    }
    for (final expectedEntry in expected.entries) {
      final entry = byVersion[expectedEntry.key];
      if (entry == null ||
          !_wireJsonEquals(
            entry['compatibleCapabilityVersions'],
            expectedEntry.value.versions,
          ) ||
          entry['description'] != expectedEntry.value.description) {
        errors.add(
          '$path changeLog 必须保留 Wire V1 history，并精确记录 Wire V2 对 Capability V2/V3 的同形兼容',
        );
      }
    }
  }
}
