part of '../harness_validator.dart';

/// Media Capture code generation manifest and renderer integrity.
extension _HarnessMediaCaptureWireGeneration on _HarnessChecker {
  void _validateWireCodeGeneration(
    Object? value,
    Map<String, Object?> wire,
    String path,
  ) {
    final manifest = _capabilityObject(value, '$path codeGeneration');
    if (manifest == null) {
      return;
    }
    _validateCapabilityExactKeys(manifest, const {
      'generatorVersion',
      'sourceDigestAlgorithm',
      'outputs',
      'generated',
      'manualOnly',
    }, '$path codeGeneration');
    if (manifest['generatorVersion'] != 1 ||
        manifest['sourceDigestAlgorithm'] != 'sha256') {
      errors.add('$path codeGeneration 必须固定 generator Version 1 与 SHA-256');
    }

    const generatorPath = 'app/tool/generate_media_capture_wire.dart';
    const rendererPath = 'app/tool/src/media_capture_wire_generation.dart';
    final generator = _file(generatorPath);
    final renderer = _file(rendererPath);
    if (FileSystemEntity.typeSync(generator.path, followLinks: false) !=
            FileSystemEntityType.file ||
        !generator.readAsStringSync().contains(
          "import 'src/media_capture_wire_generation.dart';",
        )) {
      errors.add('$path codeGeneration 缺少普通文件形式的 generator 入口');
    }
    if (FileSystemEntity.typeSync(renderer.path, followLinks: false) !=
            FileSystemEntityType.file ||
        const [
          '_renderDart(',
          '_renderKotlin(',
          '_renderSwift(',
        ].any((marker) => !renderer.readAsStringSync().contains(marker))) {
      errors.add('$path codeGeneration 缺少 Dart、Kotlin 或 Swift renderer 实现');
    }

    final outputs = _wireObjectsByWireKey(
      manifest['outputs'],
      'runtime',
      '$path codeGeneration.outputs',
    );
    const expectedOutputs = <String, Map<String, Object?>>{
      'dart': <String, Object?>{
        'runtime': 'dart',
        'language': 'dart',
        'path':
            'app/packages/app_media_capture_bridge/lib/src/'
            'media_capture_wire.g.dart',
        'identifierStyle': 'lower_camel_case',
        'typeStyle': 'upper_camel_case',
      },
      'android': <String, Object?>{
        'runtime': 'android',
        'language': 'kotlin',
        'path':
            'app/packages/app_media_capture_bridge/android/src/main/kotlin/'
            'com/example/media_capture/MediaCaptureWire.g.kt',
        'identifierStyle': 'lower_camel_case',
        'typeStyle': 'upper_camel_case',
      },
      'ios': <String, Object?>{
        'runtime': 'ios',
        'language': 'swift',
        'path':
            'app/packages/app_media_capture_bridge/ios/'
            'app_media_capture_bridge/Sources/MediaCaptureBridgeCore/'
            'MediaCaptureWire.generated.swift',
        'identifierStyle': 'lower_camel_case',
        'typeStyle': 'upper_camel_case',
      },
    };
    if (!_sameStringSet(outputs.keys.toSet(), expectedOutputs.keys.toSet())) {
      errors.add('$path codeGeneration 必须逐一登记 Dart、Android 与 iOS 输出');
    }
    for (final entry in expectedOutputs.entries) {
      final actual = outputs[entry.key];
      if (actual == null ||
          actual.length != entry.value.length ||
          entry.value.entries.any(
            (property) => actual[property.key] != property.value,
          )) {
        errors.add('$path codeGeneration ${entry.key} 输出路径或名称映射漂移');
      }
    }

    final generated = _capabilityObject(
      manifest['generated'],
      '$path codeGeneration.generated',
    );
    if (generated == null) {
      return;
    }
    _validateCapabilityExactKeys(generated, const {
      'wireVersionPointer',
      'channelIds',
      'methodIds',
      'eventIds',
      'resultTypeIds',
      'failureTypeIds',
      'errorCodes',
      'errorPropertyNames',
      'errorDetailKeys',
      'payloadIds',
      'fieldIds',
      'envelopePointers',
      'transportConstraintPointers',
    }, '$path codeGeneration.generated');
    if (generated['wireVersionPointer'] != '/wireVersion') {
      errors.add('$path codeGeneration 必须引用当前 wireVersion');
    }

    Set<String> ids(Object? source, String key, String label) =>
        _wireObjectsById(source, key, label).keys.toSet();

    final methods = _wireObjectsById(wire['methods'], 'id', '$path methods');
    final resultTypes = <String>{};
    for (final method in methods.values) {
      final resultType = method['resultType'];
      if (resultType is String) {
        resultTypes.add(resultType);
      }
      final outcomes = method.containsKey('terminalOutcomes')
          ? _capabilityObjectList(
              method['terminalOutcomes'],
              '$path method terminalOutcomes',
            )
          : null;
      if (outcomes != null) {
        resultTypes.addAll(
          outcomes.map((outcome) => outcome['resultType']).whereType<String>(),
        );
      }
    }
    final payloadIds = <String>{
      ...ids(wire['payloads'], 'id', '$path payloads'),
      ...ids(wire['failurePayloads'], 'id', '$path failurePayloads'),
    };
    final expectedReferences = <String, Set<String>>{
      'channelIds': ids(wire['channels'], 'id', '$path channels'),
      'methodIds': methods.keys.toSet(),
      'eventIds': ids(wire['events'], 'id', '$path events'),
      'resultTypeIds': resultTypes,
      'failureTypeIds': ids(wire['asyncFailures'], 'id', '$path asyncFailures'),
      'errorCodes': ids(wire['errors'], 'code', '$path errors'),
      'errorDetailKeys': _wireObjectsByWireKey(
        wire['errorDetailFields'],
        'key',
        '$path errorDetailFields',
      ).keys.toSet(),
      'payloadIds': payloadIds,
      'fieldIds': ids(
        wire['fieldMappings'],
        'capabilityFieldId',
        '$path fieldMappings',
      ),
    };
    for (final reference in expectedReferences.entries) {
      final actual = _capabilityStringSet(
        generated[reference.key],
        '$path codeGeneration.generated.${reference.key}',
      );
      if (actual == null || !_sameStringSet(actual, reference.value)) {
        errors.add(
          '$path codeGeneration.generated.${reference.key} '
          '必须精确引用当前 Contract ID 集',
        );
      }
    }
    final errorProperties = _capabilityStringSet(
      generated['errorPropertyNames'],
      '$path codeGeneration.generated.errorPropertyNames',
    );
    if (errorProperties == null ||
        !_sameStringSet(errorProperties, const {
          'source',
          'capabilityFailureId',
          'recoverable',
          'terminal',
          'messagePolicy',
          'detailsAllowedKeys',
        })) {
      errors.add('$path codeGeneration 必须生成全部 error 属性');
    }
    const expectedEnvelopePointers = <String>{
      '/lifecycle/requestEnvelope',
      '/lifecycle/resultEnvelope',
      '/lifecycle/eventListenEnvelope',
      '/lifecycle/eventEnvelope',
      '/lifecycle/failureEnvelope',
      '/lifecycle/requestIdPolicy',
    };
    const expectedTransportPointers = <String>{
      '/transportConstraints/signedInteger',
      '/transportConstraints/opaqueHandles',
    };
    for (final entry in <String, Set<String>>{
      'envelopePointers': expectedEnvelopePointers,
      'transportConstraintPointers': expectedTransportPointers,
    }.entries) {
      final actual = _capabilityStringSet(
        generated[entry.key],
        '$path codeGeneration.generated.${entry.key}',
      );
      if (actual == null || !_sameStringSet(actual, entry.value)) {
        errors.add('$path codeGeneration.generated.${entry.key} 不完整');
      }
    }

    final manualOnly = _wireObjectsById(
      manifest['manualOnly'],
      'id',
      '$path codeGeneration.manualOnly',
    );
    const expectedManualPointers = <String, Set<String>>{
      'capability_model_mapping': {'/capability', '/coverage'},
      'method_dispatch': {'/methods', '/failureDelivery'},
      'async_completion_and_lifecycle': {
        '/lifecycle/linearizationPolicy',
        '/lifecycle/resultCompletionPolicies',
        '/lifecycle/lateResultPolicies',
      },
      'listener_and_owner_generation': {
        '/lifecycle/listenerPolicy',
        '/lifecycle/boundaries',
      },
      'platform_thread_dispatch': {'/lifecycle/callbackThread', '/platform'},
      'resource_and_transfer_ownership': {
        '/lifecycle/resourceAdoptionPolicies',
        '/transferStore',
      },
      'file_uri_and_native_sdk_behavior': {
        '/transferStore/fileUriPolicy',
        '/coverage/nativeArtifacts',
      },
      'cross_field_validation': {'/fieldMappings'},
      'logging_and_redaction': {'/security', '/transferStore/redaction'},
    };
    if (!_sameStringSet(
      manualOnly.keys.toSet(),
      expectedManualPointers.keys.toSet(),
    )) {
      errors.add('$path codeGeneration.manualOnly 必须覆盖全部不可生成行为');
    }
    for (final entry in manualOnly.entries) {
      _validateCapabilityExactKeys(entry.value, const {
        'id',
        'contractPointers',
        'reason',
      }, '$path codeGeneration.manualOnly.${entry.key}');
      final pointers = _capabilityStringSet(
        entry.value['contractPointers'],
        '$path codeGeneration.manualOnly.${entry.key}.contractPointers',
      );
      final expectedPointers = expectedManualPointers[entry.key];
      if (pointers == null ||
          expectedPointers == null ||
          !_sameStringSet(pointers, expectedPointers)) {
        errors.add(
          '$path codeGeneration.manualOnly.${entry.key} 必须精确引用批准的 coverage pointer',
        );
      } else {
        for (final pointer in pointers) {
          if (!_wireContractPointerExists(wire, pointer)) {
            errors.add('$path codeGeneration manual-only pointer 不存在：$pointer');
          }
        }
      }
      if (!_wireNonEmpty(entry.value['reason'])) {
        errors.add('$path codeGeneration.manualOnly.${entry.key} 缺少原因');
      }
    }
  }

  bool _wireContractPointerExists(Map<String, Object?> wire, String pointer) {
    if (!pointer.startsWith('/') || pointer.contains('~')) {
      return false;
    }
    Object? current = wire;
    for (final segment in pointer.substring(1).split('/')) {
      if (current is! Map<String, Object?> || !current.containsKey(segment)) {
        return false;
      }
      current = current[segment];
    }
    return true;
  }
}
