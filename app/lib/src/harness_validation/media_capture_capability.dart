part of '../harness_validator.dart';

/// Media Capture capability registration and approved version/platform policy.
extension _HarnessMediaCaptureCapability on _HarnessChecker {
  void _validateCapabilityContracts() {
    const schemaPath = 'docs/native/contracts/capability.schema.json';
    const contractPath =
        'docs/infrastructure/contracts/media-capture.capability.json';
    const indexPath = 'docs/infrastructure-modules.md';
    const detailPath = 'docs/infrastructure/media-capture.md';

    final schema = _readJsonObject(schemaPath, 'Capability JSON Schema');
    final contract = _readJsonObject(
      contractPath,
      'Media Capture Capability Contract',
    );
    final index = _file(indexPath);
    final detail = _file(detailPath);

    if (!index.existsSync()) {
      errors.add('缺少基础模块索引：$indexPath');
    } else {
      _validateMediaCaptureIndex(index, detail);
    }
    if (!detail.existsSync()) {
      errors.add('缺少 Media Capture 能力文档：$detailPath');
    } else {
      for (final target in [
        index,
        _file(schemaPath),
        _file(contractPath),
        _file('docs/native-architecture.md'),
      ]) {
        if (!_linksTo(detail, target)) {
          errors.add('$detailPath 必须链接 ${_relative(target)}');
        }
      }
    }

    if (schema != null) {
      _validateCapabilitySchema(schema, schemaPath);
    }
    if (contract != null) {
      _validateMediaCaptureCapability(contract, contractPath);
    }
  }

  void _validateMediaCaptureIndex(File index, File detail) {
    final rows = index
        .readAsLinesSync()
        .where((line) => line.startsWith('| 原生媒体拍摄 |'))
        .toList();
    if (rows.length != 1) {
      errors.add('docs/infrastructure-modules.md 必须且只能登记一条原生媒体拍摄能力');
      return;
    }
    final row = rows.single;
    for (final requiredValue in const [
      'app/native/android/media_capture/',
      'app/native/ios/MediaCapture/',
      'Android/iOS Media Capture Native Module',
      '已批准',
      '已实现',
      'Customer Support',
      'Shoppe 订单评价',
    ]) {
      if (!row.contains(requiredValue)) {
        errors.add('原生媒体拍摄索引行缺少：$requiredValue');
      }
    }
    if (!_contentLinksTo(index, row, detail)) {
      errors.add('原生媒体拍摄索引行必须链接 docs/infrastructure/media-capture.md');
    }
  }

  void _validateMediaCaptureCapability(
    Map<String, Object?> contract,
    String path,
  ) {
    const topLevelFields = {
      r'$schema',
      'contractId',
      'capabilityVersion',
      'versionHistory',
      'platform',
      'operation',
      'field',
      'request',
      'result',
      'event',
      'stateMachines',
      'failure',
      'permission',
      'lifecycle',
      'resourcePolicy',
    };
    _validateCapabilityExactKeys(contract, topLevelFields, path);
    if (contract[r'$schema'] !=
        '../../native/contracts/capability.schema.json') {
      errors.add('$path 必须引用固定 Capability JSON Schema 路径');
    }
    if (contract['contractId'] != 'media_capture') {
      errors.add('$path 的 contractId 必须是 media_capture');
    }
    final version = contract['capabilityVersion'];
    if (version != 4) {
      errors.add('$path 必须声明当前 capabilityVersion 4');
    }
    if (contract.containsKey('wireVersion')) {
      errors.add('$path 不得用 wireVersion 替代 capabilityVersion');
    }
    _validateCapabilityVersionHistory(contract['versionHistory'], path);

    _validateCapabilityTransportNeutral(contract, path);
    _validateCapabilityPlatforms(contract['platform'], path);

    final fields = _validateCapabilityFields(contract['field'], path);

    final requests = _validateCapabilityDataShapes(
      contract['request'],
      'request',
      const {
        'start_session_request',
        'session_action_request',
        'flash_mode_request',
        'focus_point_request',
        'zoom_request',
        'media_handle_request',
        'live_preview_attachment_request',
        'live_preview_detach_request',
        'unconfirmed_preview_attachment_request',
        'unconfirmed_preview_detach_request',
        'media_thumbnail_request',
        'media_export_request',
      },
      fields,
      path,
    );
    final results = _validateCapabilityDataShapes(
      contract['result'],
      'result',
      const {
        'session_created',
        'control_applied',
        'recording_started',
        'media_preview',
        'retake_ready',
        'confirmed_media',
        'session_cancelled',
        'scoped_media_read',
        'media_released',
        'render_attachment_attached',
        'render_attachment_detached',
        'media_thumbnail',
        'media_export_result',
      },
      fields,
      path,
    );
    final events = _validateCapabilityDataShapes(
      contract['event'],
      'event',
      const {
        'session_ready',
        'session_failed',
        'media_preview_ready',
        'media_lease_expired',
        'media_read_revoked',
        'render_attachment_revoked',
      },
      fields,
      path,
    );
    final failures = _validateCapabilityFailures(contract['failure'], path);
    _validateCapabilityTerminalFailureField(
      contract['field'],
      contract['failure'],
      path,
    );
    final operations = _validateCapabilityOperations(
      contract['operation'],
      requests,
      results,
      events,
      failures,
      path,
    );
    final lifecycleRules = _validateCapabilityLifecycle(
      contract['lifecycle'],
      path,
    );
    final stateIds = _validateCapabilityStates(
      contract['stateMachines'],
      contract['operation'],
      operations,
      lifecycleRules,
      results,
      events,
      failures,
      path,
    );
    _validateCapabilityPermissions(contract['permission'], operations, path);
    _validateCapabilityResourcePolicy(
      contract['resourcePolicy'],
      fields,
      operations,
      stateIds,
      lifecycleRules,
      failures,
      path,
    );
  }

  void _validateCapabilityVersionHistory(Object? value, String path) {
    final entries = _capabilityObjectList(value, '$path versionHistory');
    if (entries == null) {
      return;
    }
    final signatures = <int, String>{};
    final descriptions = <int, String>{};
    for (final entry in entries) {
      _validateCapabilityExactKeys(entry, const {
        'version',
        'changeKind',
        'compatibleWith',
        'description',
      }, '$path versionHistory entry');
      final version = entry['version'];
      final compatible = entry['compatibleWith'];
      if (version is! int || version < 1 || signatures.containsKey(version)) {
        errors.add('$path versionHistory 必须使用唯一正整数 version');
        continue;
      }
      if (compatible is! List<Object?> ||
          compatible.isEmpty ||
          compatible.any((item) => item is! int || item < 1) ||
          compatible.toSet().length != compatible.length) {
        errors.add('$path versionHistory.compatibleWith 必须是非空唯一正整数数组');
        continue;
      }
      _validateCapabilityDescription(entry, '$path versionHistory entry');
      final sorted = compatible.cast<int>()..sort();
      signatures[version] = '${entry['changeKind']}|${sorted.join(',')}';
      if (entry['description'] is String) {
        descriptions[version] = entry['description'] as String;
      }
    }
    const expected = <int, String>{
      1: 'baseline|1',
      2: 'additive|1,2',
      3: 'additive|1,2,3',
      4: 'additive|1,2,3,4',
    };
    if (signatures.length != expected.length ||
        expected.entries.any((entry) => signatures[entry.key] != entry.value)) {
      errors.add('$path 必须保留 V1-V3 历史并声明兼容 1/2/3/4 的 V4 additive 演进');
    }
    const expectedDescriptions = {
      1:
          'Established capture sessions, confirmed media leases, '
          'callback-scoped native reads, ownership, permission, lifecycle, '
          'and stable failure semantics.',
      2:
          'Adds native-only render attachments and a sanitized bounded '
          'thumbnail copy while preserving every Version 1 operation and '
          'state semantic.',
      3:
          'Adds module-defined concrete platform render surfaces with actual '
          'mount, lifecycle gate, ownership, and revoke semantics while '
          'preserving every Version 1 and Version 2 operation, state, '
          'failure, lease, thumbnail, and handle semantic.',
      4:
          'Adds bounded streaming export from active confirmed media to a '
          'caller-scoped native sink while preserving every Version 1 '
          'through Version 3 operation, state, render, thumbnail, lease, '
          'and handle semantic.',
    };
    if (descriptions.length != expectedDescriptions.length ||
        expectedDescriptions.entries.any(
          (entry) => descriptions[entry.key] != entry.value,
        )) {
      errors.add('$path 的 V1/V2/V3/V4 history description 不得覆盖或改写');
    }
  }

  void _validateCapabilityTransportNeutral(Object? value, String path) {
    final forbidden = RegExp(
      r'(^|[^a-z])(flutter|methodchannel|eventchannel|channel|wire|protobuf|proto|camerax|avfoundation)([^a-z]|$)',
      caseSensitive: false,
    );

    void inspect(Object? node, String location) {
      if (node is Map<String, Object?>) {
        for (final entry in node.entries) {
          if (forbidden.hasMatch(entry.key)) {
            errors.add('$path 包含传输或平台 SDK 字段：$location.${entry.key}');
          }
          inspect(entry.value, '$location.${entry.key}');
        }
      } else if (node is List<Object?>) {
        for (var index = 0; index < node.length; index += 1) {
          inspect(node[index], '$location[$index]');
        }
      } else if (node is String && forbidden.hasMatch(node)) {
        errors.add('$path 包含传输或平台 SDK 语义：$location');
      }
    }

    inspect(value, r'$');
  }

  void _validateCapabilityPlatforms(Object? value, String path) {
    final platform = _capabilityObject(value, '$path platform');
    if (platform == null) {
      return;
    }
    _validateCapabilityExactKeys(platform, const {
      'supported',
      'semanticParity',
      'differences',
    }, '$path platform');
    final supported = _capabilityStringSet(
      platform['supported'],
      '$path platform.supported',
    );
    if (supported != null &&
        !_sameStringSet(supported, const {'android', 'ios'})) {
      errors.add('$path 必须且只能支持 android 与 ios');
    }
    if (platform['semanticParity'] != 'required') {
      errors.add('$path 必须要求 Android/iOS 公共语义一致');
    }
    final differences = _capabilityObjectList(
      platform['differences'],
      '$path platform.differences',
    );
    if (differences == null) {
      return;
    }
    final ids = <String>{};
    final seenPlatforms = <String>{};
    final platformByDifferenceId = <String, String>{};
    for (final difference in differences) {
      _validateCapabilityExactKeys(difference, const {
        'platform',
        'id',
        'description',
      }, '$path platform difference');
      final platformId = difference['platform'];
      if (platformId is String) {
        seenPlatforms.add(platformId);
      }
      _addStableCapabilityId(
        ids,
        difference['id'],
        '$path platform difference',
      );
      _validateCapabilityDescription(difference, '$path platform difference');
      if (difference['id'] is String && platformId is String) {
        platformByDifferenceId[difference['id'] as String] = platformId;
      }
    }
    if (!_sameStringSet(seenPlatforms, const {'android', 'ios'})) {
      errors.add('$path 必须为 Android/iOS 都声明允许的平台差异');
    }
    const expectedIds = {
      'android_permission_retry_resolution',
      'android_private_cache_mapping',
      'android_module_render_surface',
      'ios_permission_retry_resolution',
      'ios_private_cache_mapping',
      'ios_module_render_surface',
    };
    if (!_sameStringSet(ids, expectedIds)) {
      errors.add('$path 的平台差异 ID 与已批准快照不一致');
    }
    for (final id in expectedIds) {
      final expectedPlatform = id.startsWith('android_') ? 'android' : 'ios';
      if (platformByDifferenceId[id] != expectedPlatform) {
        errors.add('$path 的平台差异 $id 必须属于 $expectedPlatform');
      }
    }
  }
}
