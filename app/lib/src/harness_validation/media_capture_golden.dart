part of '../harness_validator.dart';

/// Media Capture cross-runtime golden vectors and generation bindings.
extension _HarnessMediaCaptureGolden on _HarnessChecker {
  void _validateMediaCaptureCrossRuntimeGolden(
    Map<String, Object?> golden,
    Map<String, Object?> wire,
    Map<String, Object?> capability,
    String path,
  ) {
    _validateCapabilityExactKeys(golden, const {
      'schemaVersion',
      'contractId',
      'consumerBindings',
      'generation',
      'current',
      'history',
      'transfer',
      'lifecycle',
      'redaction',
    }, '$path 根节点');
    if (golden['schemaVersion'] != 1 ||
        golden['contractId'] != 'media_capture_cross_runtime_golden') {
      errors.add('$path 必须声明稳定 Schema 与 Contract ID');
    }

    final current = _capabilityObject(golden['current'], '$path current');
    _validateCapabilityExactKeys(current ?? const {}, const {
      'capabilityVersion',
      'wireVersion',
      'compatibleCapabilityVersions',
      'capabilityOperationIds',
      'capabilityEventIds',
      'capabilityFailureIds',
      'methodIds',
      'eventIds',
      'failureIds',
      'mappedCapabilityFailureIds',
      'wireProtocolFailureIds',
    }, '$path current');
    final methodIds = _capabilityStringSet(
      current?['methodIds'],
      '$path current.methodIds',
    );
    final eventIds = _capabilityStringSet(
      current?['eventIds'],
      '$path current.eventIds',
    );
    final failureIds = _capabilityStringSet(
      current?['failureIds'],
      '$path current.failureIds',
    );
    final capabilityOperationIds = _capabilityStringSet(
      current?['capabilityOperationIds'],
      '$path current.capabilityOperationIds',
    );
    final capabilityEventIds = _capabilityStringSet(
      current?['capabilityEventIds'],
      '$path current.capabilityEventIds',
    );
    final capabilityFailureIds = _capabilityStringSet(
      current?['capabilityFailureIds'],
      '$path current.capabilityFailureIds',
    );
    final mappedCapabilityFailureIds = _capabilityStringSet(
      current?['mappedCapabilityFailureIds'],
      '$path current.mappedCapabilityFailureIds',
    );
    final wireProtocolFailureIds = _capabilityStringSet(
      current?['wireProtocolFailureIds'],
      '$path current.wireProtocolFailureIds',
    );
    final wireMethodIds = _wireObjectsById(
      wire['methods'],
      'id',
      '$path Wire methods',
    ).keys.toSet();
    final wireEventIds = _wireObjectsById(
      wire['events'],
      'id',
      '$path Wire events',
    ).keys.toSet();
    final wireFailures = _wireObjectsById(
      wire['errors'],
      'code',
      '$path Wire failures',
    );
    final wireFailureIds = wireFailures.keys.toSet();
    final expectedMappedCapabilityFailures = wireFailures.entries
        .where((entry) => entry.value['source'] == 'capability_failure')
        .map((entry) => entry.key)
        .toSet();
    final expectedWireProtocolFailures = wireFailures.entries
        .where((entry) => entry.value['source'] == 'wire_protocol')
        .map((entry) => entry.key)
        .toSet();
    final nativeCapabilityOperationIds = _wireObjectsById(
      capability['operation'],
      'id',
      '$path Capability operations',
    ).keys.toSet();
    final nativeCapabilityEventIds = _wireObjectsById(
      capability['event'],
      'id',
      '$path Capability events',
    ).keys.toSet();
    final nativeCapabilityFailureIds = _wireObjectsById(
      capability['failure'],
      'id',
      '$path Capability failures',
    ).keys.toSet();
    if (current?['capabilityVersion'] != capability['capabilityVersion'] ||
        current?['wireVersion'] != wire['wireVersion'] ||
        !_wireJsonEquals(
          current?['compatibleCapabilityVersions'],
          wire['capability'] is Map<String, Object?>
              ? (wire['capability']
                    as Map<String, Object?>)['compatibleCapabilityVersions']
              : null,
        ) ||
        methodIds == null ||
        !_sameStringSet(methodIds, wireMethodIds) ||
        eventIds == null ||
        !_sameStringSet(eventIds, wireEventIds) ||
        failureIds == null ||
        !_sameStringSet(failureIds, wireFailureIds) ||
        capabilityOperationIds == null ||
        !_sameStringSet(capabilityOperationIds, nativeCapabilityOperationIds) ||
        capabilityEventIds == null ||
        !_sameStringSet(capabilityEventIds, nativeCapabilityEventIds) ||
        capabilityFailureIds == null ||
        !_sameStringSet(capabilityFailureIds, nativeCapabilityFailureIds) ||
        mappedCapabilityFailureIds == null ||
        !_sameStringSet(
          mappedCapabilityFailureIds,
          expectedMappedCapabilityFailures,
        ) ||
        wireProtocolFailureIds == null ||
        !_sameStringSet(wireProtocolFailureIds, expectedWireProtocolFailures)) {
      errors.add('$path current 必须精确绑定 Capability V4 与 Wire V3 shape');
    }

    final generation = _capabilityObject(
      golden['generation'],
      '$path generation',
    );
    _validateCapabilityExactKeys(generation ?? const {}, const {
      'generatorVersion',
      'normalizedDescriptorDigest',
      'wireVersion',
      'methodCount',
      'eventCount',
      'resultTypeCount',
      'failureTypeCount',
      'errorCount',
      'payloadDescriptorCount',
      'fieldDescriptorCount',
      'contractImplementationDigest',
      'outputImplementationDigests',
    }, '$path generation');
    final codeGeneration = _capabilityObject(
      wire['codeGeneration'],
      '$path Wire codeGeneration',
    );
    final generated = _capabilityObject(
      codeGeneration?['generated'],
      '$path Wire codeGeneration.generated',
    );
    int generatedCount(String key) => generated?[key] is List<Object?>
        ? (generated![key] as List<Object?>).length
        : -1;
    final descriptorDigest = generation?['normalizedDescriptorDigest'];
    if (generation?['generatorVersion'] !=
            codeGeneration?['generatorVersion'] ||
        generation?['wireVersion'] != wire['wireVersion'] ||
        generation?['methodCount'] != generatedCount('methodIds') ||
        generation?['eventCount'] != generatedCount('eventIds') ||
        generation?['resultTypeCount'] != generatedCount('resultTypeIds') ||
        generation?['failureTypeCount'] != generatedCount('failureTypeIds') ||
        generation?['errorCount'] != generatedCount('errorCodes') ||
        generation?['payloadDescriptorCount'] != generatedCount('payloadIds') ||
        generation?['fieldDescriptorCount'] != generatedCount('fieldIds') ||
        descriptorDigest is! String ||
        !RegExp(r'^[0-9a-f]{64}$').hasMatch(descriptorDigest)) {
      errors.add('$path generation 必须精确绑定当前生成 manifest 与 descriptor digest');
    }

    const contractPath = 'docs/bridge/contracts/media-capture.wire.json';
    final contractDigest = generation?['contractImplementationDigest'];
    if (contractDigest is! String ||
        !RegExp(r'^[0-9a-f]{64}$').hasMatch(contractDigest) ||
        calculateImplementationDigest(root, const [contractPath]) !=
            contractDigest) {
      errors.add('$path generation 必须绑定当前 Wire Contract 实现摘要');
    }

    final outputDigests = _capabilityObject(
      generation?['outputImplementationDigests'],
      '$path generation.outputImplementationDigests',
    );
    _validateCapabilityExactKeys(outputDigests ?? const {}, const {
      'dart',
      'android',
      'ios',
    }, '$path generation.outputImplementationDigests');
    const generatedOutputs = <String, String>{
      'dart':
          'app/packages/app_media_capture_bridge/lib/src/'
          'media_capture_wire.g.dart',
      'android':
          'app/packages/app_media_capture_bridge/android/src/main/kotlin/'
          'com/example/media_capture/MediaCaptureWire.g.kt',
      'ios':
          'app/packages/app_media_capture_bridge/ios/'
          'app_media_capture_bridge/Sources/MediaCaptureBridgeCore/'
          'MediaCaptureWire.generated.swift',
    };
    for (final output in generatedOutputs.entries) {
      final file = _file(output.value);
      final expectedDigest = outputDigests?[output.key];
      if (FileSystemEntity.typeSync(file.path, followLinks: false) !=
              FileSystemEntityType.file ||
          expectedDigest is! String ||
          !RegExp(r'^[0-9a-f]{64}$').hasMatch(expectedDigest)) {
        errors.add('$path generation ${output.key} 必须绑定普通生成文件及小写 SHA-256');
        continue;
      }
      final source = file.readAsStringSync();
      if (!source.startsWith('// GENERATED CODE - DO NOT MODIFY BY HAND.\n') ||
          !source.contains('// Generator: media_capture_wire/1\n') ||
          !source.contains('// Source digest (SHA-256): $descriptorDigest\n') ||
          calculateImplementationDigest(root, [output.value]) !=
              expectedDigest) {
        errors.add('${output.value} 与当前 Contract 生成摘要或标记不一致');
      }
    }

    final consumerBindings = _capabilityObjectList(
      golden['consumerBindings'],
      '$path consumerBindings',
    );
    const expectedConsumerPaths = {
      'app/packages/app_media_capture_bridge/test/media_capture_transfer_test.dart',
      'app/packages/app_media_capture_bridge/test/media_capture_generated_wire_test.dart',
      'app/native/android/media_capture_gate/src/adapterTest/kotlin/com/example/media_capture/AndroidContractVectorGateTest.kt',
      'app/packages/app_media_capture_bridge/android/src/test/kotlin/com/example/media_capture/MediaCaptureGeneratedWireTest.kt',
      'app/packages/app_media_capture_bridge/ios/app_media_capture_bridge/Tests/MediaCaptureBridgeCoreTests/MediaCaptureWireCodecTests.swift',
      'app/packages/app_media_capture_bridge/ios/tool/verify-core-tests.sh',
    };
    final boundConsumerPaths = <String>{};
    for (final binding in consumerBindings ?? const <Map<String, Object?>>[]) {
      _validateCapabilityExactKeys(binding, const {
        'path',
        'implementationDigest',
      }, '$path consumer binding');
      final consumerPath = binding['path'];
      final digest = binding['implementationDigest'];
      if (consumerPath is! String ||
          !expectedConsumerPaths.contains(consumerPath)) {
        errors.add('$path consumer binding 包含未知路径：$consumerPath');
        continue;
      }
      if (!boundConsumerPaths.add(consumerPath)) {
        errors.add('$path consumer binding 重复声明：$consumerPath');
        continue;
      }
      if (digest is! String || !RegExp(r'^[0-9a-f]{64}$').hasMatch(digest)) {
        errors.add('$path consumer binding 必须声明小写 SHA-256：$consumerPath');
        continue;
      }
      try {
        final actual = calculateImplementationDigest(root, [consumerPath]);
        if (actual != digest) {
          errors.add('$consumerPath 与跨 Runtime golden 的 consumer binding 不一致');
        }
      } on FileSystemException {
        errors.add('$consumerPath 必须存在并直接消费跨 Runtime golden vectors');
      } on FormatException catch (error) {
        errors.add('$path consumer binding 无效：${error.message}');
      }
    }
    if (!_sameStringSet(boundConsumerPaths, expectedConsumerPaths)) {
      errors.add('$path consumerBindings 必须精确绑定三端消费者、生成测试与 iOS loader');
    }

    final history = _capabilityObject(golden['history'], '$path history');
    final capabilityHistory = _capabilityObjectList(
      history?['capability'],
      '$path history.capability',
    );
    final wireHistory = _capabilityObjectList(
      history?['wire'],
      '$path history.wire',
    );
    const expectedCapabilityHistory = <Object?>[
      {
        'version': 1,
        'operationCount': 13,
        'eventCount': 5,
        'nativeReadScope': true,
        'nativeRenderScope': 'none',
        'boundedExport': false,
      },
      {
        'version': 2,
        'operationCount': 18,
        'eventCount': 6,
        'nativeReadScope': true,
        'nativeRenderScope': 'callback_adapter',
        'boundedExport': false,
      },
      {
        'version': 3,
        'operationCount': 18,
        'eventCount': 6,
        'nativeReadScope': true,
        'nativeRenderScope': 'module_concrete_surface',
        'boundedExport': false,
      },
      {
        'version': 4,
        'operationCount': 19,
        'eventCount': 6,
        'nativeReadScope': true,
        'nativeRenderScope': 'module_concrete_surface',
        'boundedExport': true,
      },
    ];
    const expectedWireHistory = <Object?>[
      {
        'version': 1,
        'compatibleCapabilityVersions': [1],
        'methodCount': 12,
        'eventCount': 5,
        'exposesNativeRead': false,
        'exposesNativeRender': false,
        'exposesTransfer': false,
      },
      {
        'version': 2,
        'compatibleCapabilityVersions': [2, 3],
        'methodCount': 14,
        'eventCount': 5,
        'exposesNativeRead': false,
        'exposesNativeRender': false,
        'exposesTransfer': false,
      },
      {
        'version': 3,
        'compatibleCapabilityVersions': [4],
        'methodCount': 17,
        'eventCount': 5,
        'exposesNativeRead': false,
        'exposesNativeRender': false,
        'exposesTransfer': true,
      },
    ];
    if (!_wireJsonEquals(capabilityHistory, expectedCapabilityHistory) ||
        !_wireJsonEquals(wireHistory, expectedWireHistory)) {
      errors.add('$path history 必须固定 V1-V4 Capability 与 V1-V3 Wire 投影边界');
    }

    final transfer = _capabilityObject(golden['transfer'], '$path transfer');
    final goldenLimits = _capabilityObject(
      transfer?['limits'],
      '$path transfer.limits',
    );
    final wireTransfer = _capabilityObject(
      wire['transferStore'],
      '$path Wire transferStore',
    );
    final wireLimits = _capabilityObject(
      wireTransfer?['limits'],
      '$path Wire transferStore.limits',
    );
    if (!_wireJsonEquals(transfer?['mimeCases'], const <Object?>[
          {'mediaType': 'photo', 'contentType': 'image/jpeg', 'valid': true},
          {'mediaType': 'photo', 'contentType': 'video/mp4', 'valid': false},
          {'mediaType': 'video', 'contentType': 'video/mp4', 'valid': true},
          {
            'mediaType': 'video',
            'contentType': 'video/quicktime',
            'valid': false,
          },
        ]) ||
        !_wireJsonEquals(transfer?['signed64Cases'], const <Object?>[
          {'decimal': '-9223372036854775808', 'valid': true},
          {'decimal': '9223372036854775807', 'valid': true},
          {'decimal': '-9223372036854775809', 'valid': false},
          {'decimal': '9223372036854775808', 'valid': false},
        ])) {
      errors.add('$path transfer 必须固定 MIME 与 signed-64 边界 vectors');
    }
    for (final key in const {
      'maxFileBytes',
      'ttlSeconds',
      'maxActiveExportsPerEngineAttachment',
      'maxActiveBytesPerEngineAttachment',
      'releaseTombstoneSeconds',
      'maxReleaseTombstones',
    }) {
      if (goldenLimits?[key] != wireLimits?[key]) {
        errors.add('$path transfer limit $key 与 Wire Contract 漂移');
      }
    }

    List<Object?> normalizedUriCases(Object? value, String label) => <Object?>[
      for (final item
          in _capabilityObjectList(value, label) ??
              const <Map<String, Object?>>[])
        {'id': item['id'], 'uri': item['uri'], 'valid': item['valid']},
    ];
    final goldenUriCases = normalizedUriCases(
      transfer?['fileUriCases'],
      '$path transfer.fileUriCases',
    );
    final contractUriCases = normalizedUriCases(
      wireTransfer?['fileUriGoldenVectors'],
      '$path Wire fileUriGoldenVectors',
    );
    if (!_wireJsonEquals(goldenUriCases, contractUriCases) ||
        !_wireJsonEquals(transfer?['fileUriLengthCases'], const <Object?>[
          {'totalLength': 4096, 'valid': true},
          {'totalLength': 4097, 'valid': false},
        ])) {
      errors.add('$path file URI vectors 必须与 Wire Contract 和 4096 边界一致');
    }

    final lifecycle = _capabilityObject(golden['lifecycle'], '$path lifecycle');
    if (!_wireJsonEquals(lifecycle?['cleanupOrder'], const [
          'import_store_commit',
          'release_transfer',
          'release_source_lease',
        ]) ||
        lifecycle?['lateCompletion'] != 'cleanup_without_delivery' ||
        lifecycle?['engineDetach'] !=
            'delete_transfer_before_boundary_completion' ||
        lifecycle?['releaseAfterTombstone'] != 'idempotent_success') {
      errors.add('$path lifecycle 必须固定 Store commit 后 transfer/source 清理顺序');
    }
    final redaction = _capabilityObject(golden['redaction'], '$path redaction');
    final forbiddenKeys = _capabilityStringSet(
      redaction?['forbiddenPersistentKeys'],
      '$path redaction.forbiddenPersistentKeys',
    );
    if (forbiddenKeys == null ||
        !_sameStringSet(forbiddenKeys, const {
          'fileUri',
          'mediaHandle',
          'exportHandle',
          'absolutePath',
        }) ||
        redaction?['failureDetailsMayContainLocator'] != false ||
        redaction?['logsMayContainLocator'] != false) {
      errors.add('$path redaction 必须拒绝 locator/handle 持久化与日志泄漏');
    }
  }
}
