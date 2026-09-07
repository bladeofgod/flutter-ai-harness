part of '../harness_validator.dart';

/// Media Capture Wire field mappings, payloads, and failure delivery.
extension _HarnessMediaCaptureWirePayloads on _HarnessChecker {
  Map<String, Map<String, Object?>> _validateWireFieldMappings(
    Object? value,
    Map<String, Map<String, Object?>> capabilityFields,
    String path,
  ) {
    final mappings = _wireObjectsById(
      value,
      'capabilityFieldId',
      '$path fieldMappings',
    );
    final hasTransferExport = capabilityFields.containsKey('media_copy_sink');
    final expectedIds = capabilityFields.keys.toSet()
      ..removeAll(const {
        'read_access',
        'render_target_adapter',
        'owner_generation',
        'attachment_kind',
        'media_copy_sink',
        'media_export_max_length',
      });
    if (!hasTransferExport) {
      expectedIds.remove('content_type');
    } else {
      expectedIds.addAll(const {
        'export_handle',
        'file_uri',
        'expires_at',
        'integrity_sha256',
        'presentation_request_id',
      });
    }
    if (!_sameStringSet(mappings.keys.toSet(), expectedIds)) {
      errors.add('$path fieldMappings 必须精确映射可跨 Channel 的 Capability fields');
    }
    const typeMappings = {
      'boolean': 'bool',
      'bounded_copy': 'bytes',
      'decimal': 'double',
      'enum': 'string',
      'integer': 'int',
      'opaque_id': 'string',
      'string': 'string',
      'string_list': 'list_string',
      'timestamp': 'int',
    };
    const wireOnlyMappings =
        <
          String,
          ({
            String key,
            String wireType,
            bool required,
            bool nullable,
            String format,
            num? minimum,
            num? maximum,
          })
        >{
          'export_handle': (
            key: 'exportHandle',
            wireType: 'string',
            required: true,
            nullable: false,
            format: 'opaque_handle',
            minimum: null,
            maximum: null,
          ),
          'file_uri': (
            key: 'fileUri',
            wireType: 'string',
            required: true,
            nullable: false,
            format: 'canonical_file_uri',
            minimum: null,
            maximum: null,
          ),
          'expires_at': (
            key: 'expiresAt',
            wireType: 'int',
            required: true,
            nullable: false,
            format: 'unix_epoch_millis',
            minimum: 0,
            maximum: null,
          ),
          'integrity_sha256': (
            key: 'integritySha256',
            wireType: 'string',
            required: false,
            nullable: false,
            format: 'lowercase_sha256_hex',
            minimum: null,
            maximum: null,
          ),
          'presentation_request_id': (
            key: 'presentationRequestId',
            wireType: 'string',
            required: true,
            nullable: false,
            format: 'opaque_request_id',
            minimum: null,
            maximum: null,
          ),
        };
    final wireKeys = <String>{};
    for (final entry in mappings.entries) {
      final label = '$path fieldMapping ${entry.key}';
      final mapping = entry.value;
      _validateCapabilityExactKeys(mapping, const {
        'capabilityFieldId',
        'key',
        'wireType',
        'required',
        'nullable',
        'enumValues',
        'validation',
      }, label);
      final capabilityField = capabilityFields[entry.key];
      final wireOnlyField = wireOnlyMappings[entry.key];
      if (capabilityField == null && wireOnlyField == null) {
        errors.add('$label 引用了未知 Capability field');
        continue;
      }
      final key = mapping['key'];
      if (key is! String ||
          !RegExp(r'^[a-z][a-zA-Z0-9]*$').hasMatch(key) ||
          key != (wireOnlyField?.key ?? _wireLowerCamel(entry.key)) ||
          !wireKeys.add(key)) {
        errors.add('$label 必须声明唯一且确定性的 lowerCamelCase key');
      }
      if (wireOnlyField != null) {
        final validation = _capabilityObject(
          mapping['validation'],
          '$label validation',
        );
        if (mapping['wireType'] != wireOnlyField.wireType ||
            mapping['required'] != wireOnlyField.required ||
            mapping['nullable'] != wireOnlyField.nullable ||
            !_wireJsonEquals(mapping['enumValues'], const <Object?>[]) ||
            validation?['format'] != wireOnlyField.format ||
            validation?['minimum'] != wireOnlyField.minimum ||
            validation?['maximum'] != wireOnlyField.maximum ||
            validation?['outOfRangePolicy'] is! String) {
          errors.add('$label 必须闭合声明 Adapter 生成 transfer 字段');
        }
        continue;
      }
      if (mapping['wireType'] != typeMappings[capabilityField!['valueType']] ||
          mapping['required'] != capabilityField['required'] ||
          mapping['nullable'] != capabilityField['nullable'] ||
          !_wireJsonEquals(
            mapping['enumValues'],
            capabilityField['enumValues'],
          ) ||
          !_wireJsonEquals(
            mapping['validation'],
            capabilityField['validation'],
          )) {
        errors.add('$label 必须完整保留 Capability 类型、可选性与 validation');
      }
      final enumValues = _capabilityStringSet(
        mapping['enumValues'],
        '$label enumValues',
      );
      if (enumValues != null &&
          enumValues.any(
            (item) => !RegExp(r'^[a-z][a-z0-9_]*$').hasMatch(item),
          )) {
        errors.add('$label enum wire value 必须使用小写 snake_case');
      }
    }
    return mappings;
  }

  void _validateWireTransportConstraints(
    Object? value,
    Map<String, Object?> capability,
    String path,
  ) {
    final constraints = _capabilityObject(value, '$path transportConstraints');
    if (constraints == null) {
      return;
    }
    _validateCapabilityExactKeys(constraints, const {
      'signedInteger',
      'opaqueHandles',
    }, '$path transportConstraints');
    final integer = _capabilityObject(
      constraints['signedInteger'],
      '$path transportConstraints.signedInteger',
    );
    if (integer != null) {
      _validateCapabilityExactKeys(integer, const {
        'wireType',
        'bits',
        'minimum',
        'maximum',
        'inboundOutOfRange',
        'outboundOutOfRange',
      }, '$path transportConstraints.signedInteger');
      if (integer['wireType'] != 'int' ||
          integer['bits'] != 64 ||
          integer['minimum'] is! int ||
          integer['minimum'] != -9223372036854775808 ||
          integer['maximum'] is! int ||
          integer['maximum'] != 9223372036854775807 ||
          integer['inboundOutOfRange'] != 'invalid_wire_payload' ||
          integer['outboundOutOfRange'] != 'wire_encoding_failed') {
        errors.add('$path Wire int 必须使用共同 signed 64-bit 边界');
      }
    }

    final policy = _capabilityObject(
      capability['resourcePolicy'],
      '$path Capability resourcePolicy',
    );
    final handlePolicies = _wireObjectsById(
      policy?['handles'],
      'id',
      '$path Capability handle policies',
    );
    final handles = _wireObjectsById(
      constraints['opaqueHandles'],
      'capabilityFieldId',
      '$path transportConstraints.opaqueHandles',
    );
    final expectedFields = {
      'session_handle',
      'media_handle',
      if (handlePolicies.containsKey('media_export_job_policy'))
        'export_handle',
    };
    if (capability['capabilityVersion'] == 4) {
      expectedFields.add('export_handle');
    }
    if (!_sameStringSet(handles.keys.toSet(), expectedFields)) {
      errors.add('$path 必须约束 Session 与 Media opaque handle');
    }
    for (final entry in handles.entries) {
      final handle = entry.value;
      final label = '$path opaque handle ${entry.key}';
      _validateCapabilityExactKeys(handle, const {
        'capabilityFieldId',
        'capabilityHandlePolicyId',
        'wireType',
        'minLength',
        'maxLength',
        'format',
        'inboundOutOfRange',
        'outboundOutOfRange',
      }, label);
      final expectedPolicyId = '${entry.key}_policy';
      final isExportHandle = entry.key == 'export_handle';
      final capabilityPolicy = handlePolicies[expectedPolicyId];
      if (handle['capabilityHandlePolicyId'] != expectedPolicyId ||
          (!isExportHandle && capabilityPolicy == null) ||
          handle['wireType'] != 'string' ||
          handle['minLength'] != (isExportHandle ? 22 : 1) ||
          handle['maxLength'] !=
              (isExportHandle ? 64 : capabilityPolicy?['maxLength']) ||
          handle['format'] != 'opaque_string' ||
          handle['inboundOutOfRange'] != 'invalid_wire_payload' ||
          handle['outboundOutOfRange'] != 'wire_encoding_failed') {
        errors.add('$label 必须从 Capability/transfer handle policy 派生有界长度');
      }
    }
  }

  Map<String, Map<String, Object?>> _validateWirePayloads(
    Object? value,
    Map<String, Object?> capability,
    Map<String, Map<String, Object?>> fieldMappings,
    String path,
  ) {
    final payloads = _wireObjectsById(value, 'id', '$path payloads');
    final expectedShapes = <String, ({String kind, Set<String> fields})>{};
    const nativeOnlyShapes = {
      'live_preview_attachment_request',
      'live_preview_detach_request',
      'unconfirmed_preview_attachment_request',
      'unconfirmed_preview_detach_request',
      'render_attachment_attached',
      'render_attachment_detached',
      'render_attachment_revoked',
    };
    final hasTransferExport = _wireObjectsById(
      capability['operation'],
      'id',
      '$path Capability operation',
    ).containsKey('copy_confirmed_media_to_sink');
    for (final kind in const ['request', 'result', 'event']) {
      final shapes = _wireObjectsById(
        capability[kind],
        'id',
        '$path Capability $kind',
      );
      for (final shape in shapes.entries) {
        if ((kind == 'result' && shape.key == 'scoped_media_read') ||
            (hasTransferExport &&
                const {
                  'media_export_request',
                  'media_export_result',
                }.contains(shape.key)) ||
            nativeOnlyShapes.contains(shape.key)) {
          continue;
        }
        expectedShapes[shape.key] = (
          kind: kind,
          fields:
              _capabilityStringSet(
                shape.value['fieldIds'],
                '$path Capability ${shape.key}.fieldIds',
              ) ??
              <String>{},
        );
      }
    }
    if (hasTransferExport) {
      expectedShapes.addAll(const {
        'materialize_media_resource_request': (
          kind: 'request',
          fields: {'media_handle'},
        ),
        'materialized_media_resource': (
          kind: 'result',
          fields: {
            'export_handle',
            'file_uri',
            'media_type',
            'content_type',
            'byte_length',
            'duration_millis',
            'expires_at',
            'integrity_sha256',
          },
        ),
        'release_materialized_media_request': (
          kind: 'request',
          fields: {'export_handle'},
        ),
        'materialized_media_released': (kind: 'result', fields: <String>{}),
        'dismiss_capture_flow_request': (
          kind: 'request',
          fields: {'presentation_request_id'},
        ),
        'capture_flow_dismissed': (kind: 'result', fields: <String>{}),
      });
    }
    final seenShapes = <String>{};
    for (final entry in payloads.entries) {
      final payload = entry.value;
      final label = '$path payload ${entry.key}';
      _validateCapabilityExactKeys(payload, const {
        'id',
        'kind',
        'capabilityShapeId',
        'fieldIds',
        'unknownFieldPolicy',
      }, label);
      final shapeId = payload['capabilityShapeId'];
      if (shapeId is! String || !seenShapes.add(shapeId)) {
        errors.add('$label 必须唯一引用一个 Capability shape');
        continue;
      }
      final expected = expectedShapes[shapeId];
      if (expected == null) {
        errors.add('$label 引用了未映射或不存在的 Capability shape');
        continue;
      }
      final fields =
          _capabilityStringSet(payload['fieldIds'], '$label fieldIds') ??
          <String>{};
      final expectedPayloadId = switch (shapeId) {
        'materialize_media_resource_request' =>
          'materialize_media_resource_request_payload',
        'materialized_media_resource' => 'materialized_media_result_payload',
        'release_materialized_media_request' =>
          'release_materialized_media_request_payload',
        'materialized_media_released' =>
          'materialized_media_released_result_payload',
        'dismiss_capture_flow_request' =>
          'dismiss_capture_flow_request_payload',
        'capture_flow_dismissed' => 'capture_flow_dismissed_result_payload',
        _ =>
          expected.kind == 'request'
              ? '${shapeId}_payload'
              : '${shapeId}_${expected.kind}_payload',
      };
      if (payload['kind'] != expected.kind ||
          entry.key != expectedPayloadId ||
          !_sameStringSet(fields, expected.fields) ||
          !fieldMappings.keys.toSet().containsAll(fields) ||
          payload['unknownFieldPolicy'] != 'reject') {
        errors.add('$label 必须从 Capability shape 确定性派生并拒绝未知字段');
      }
    }
    if (!_sameStringSet(seenShapes, expectedShapes.keys.toSet())) {
      errors.add('$path payloads 未完整覆盖可传输 Capability shapes');
    }
    return payloads;
  }

  Map<String, Map<String, Object?>> _validateWireFailurePayloads(
    Object? value,
    Map<String, Object?> capability,
    Map<String, Map<String, Object?>> fieldMappings,
    String path,
  ) {
    final payloads = _wireObjectsById(value, 'id', '$path failurePayloads');
    final failures = _wireObjectsById(
      capability['failure'],
      'id',
      '$path Capability failures',
    );
    if (!_sameStringSet(payloads.keys.toSet(), const {
      'session_timeout_failure_payload',
    })) {
      errors.add('$path failurePayloads 必须映射异步 session_timeout');
    }
    final payload = payloads['session_timeout_failure_payload'];
    if (payload != null) {
      _validateCapabilityExactKeys(payload, const {
        'id',
        'capabilityFailureId',
        'contextFieldIds',
        'unknownFieldPolicy',
      }, '$path session_timeout failure payload');
      final contextFields =
          _capabilityStringSet(
            payload['contextFieldIds'],
            '$path session_timeout contextFieldIds',
          ) ??
          <String>{};
      if (payload['capabilityFailureId'] != 'session_timeout' ||
          !failures.containsKey('session_timeout') ||
          !_sameStringSet(contextFields, const {'session_handle'}) ||
          !fieldMappings.keys.toSet().containsAll(contextFields) ||
          payload['unknownFieldPolicy'] != 'reject') {
        errors.add('$path session_timeout failure payload 映射不一致');
      }
    }
    return payloads;
  }

  Map<String, Map<String, Object?>> _validateWireFailureDelivery(
    Object? value,
    Map<String, Object?> capability,
    String path,
  ) {
    final delivery = _wireObjectsById(
      value,
      'capabilityOperationId',
      '$path failureDelivery',
    );
    final operations = _wireObjectsById(
      capability['operation'],
      'id',
      '$path Capability operations',
    );
    final expectedIds = operations.keys.toSet()
      ..removeAll(const {
        'open_media_read',
        'attach_live_preview',
        'detach_live_preview',
        'attach_unconfirmed_preview_render',
        'detach_unconfirmed_preview_render',
      });
    if (!_sameStringSet(delivery.keys.toSet(), expectedIds)) {
      errors.add('$path failureDelivery 必须覆盖全部暴露 method');
    }
    for (final entry in delivery.entries) {
      final rule = entry.value;
      final label = '$path failureDelivery ${entry.key}';
      _validateCapabilityExactKeys(rule, const {
        'capabilityOperationId',
        'directFailureIds',
        'deferredEventId',
        'deferredFailureIds',
      }, label);
      final operation = operations[entry.key];
      if (operation == null) {
        errors.add('$label 引用了未知 Capability operation');
        continue;
      }
      final declared =
          _capabilityStringSet(operation['failureIds'], '$label failureIds') ??
          <String>{};
      final direct =
          _capabilityStringSet(
            rule['directFailureIds'],
            '$label directFailureIds',
          ) ??
          <String>{};
      final deferred =
          _capabilityStringSet(
            rule['deferredFailureIds'],
            '$label deferredFailureIds',
          ) ??
          <String>{};
      final overlap = direct.intersection(deferred);
      final combined = {...direct, ...deferred};
      final eventIds =
          _capabilityStringSet(operation['eventIds'], '$label eventIds') ??
          <String>{};
      final deferredEvent = rule['deferredEventId'];
      if (overlap.isNotEmpty || !_sameStringSet(combined, declared)) {
        errors.add('$label direct/deferred 必须无重叠地覆盖 operation Failure');
      }
      if (deferred.isEmpty) {
        if (deferredEvent != null) {
          errors.add('$label 没有 deferred Failure 时 event 必须为 null');
        }
      } else if (deferredEvent != 'session_failed' ||
          !eventIds.contains('session_failed')) {
        errors.add('$label deferred Failure 必须通过已声明 session_failed 交付');
      }
      if (entry.key == 'start_session') {
        if (!_sameStringSet(direct, const {
              'invalid_argument',
              'unsupported_capability',
              'session_conflict',
            }) ||
            !_sameStringSet(deferred, const {
              'permission_denied',
              'permission_restricted',
              'permission_permanently_denied',
              'resource_in_use',
              'storage_full',
              'system_interrupted',
            })) {
          errors.add('$label 必须固定立即结果之前/之后的 Failure 分流');
        }
      } else if (!_sameStringSet(direct, declared) || deferred.isNotEmpty) {
        errors.add('$label 必须由 pending method 直接且只交付一次 operation Failure');
      }
    }
    return delivery;
  }
}
