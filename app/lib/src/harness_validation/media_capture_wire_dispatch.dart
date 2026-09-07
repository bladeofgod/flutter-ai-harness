part of '../harness_validator.dart';

/// Media Capture Wire method/event dispatch and error mapping.
extension _HarnessMediaCaptureWireDispatch on _HarnessChecker {
  Map<String, Map<String, Object?>> _validateWireMethods(
    Object? value,
    Map<String, Object?> capability,
    Map<String, Map<String, Object?>> payloads,
    Map<String, Map<String, Object?>> failureDelivery,
    String path,
  ) {
    final methods = _wireObjectsById(value, 'id', '$path methods');
    final operations = _wireObjectsById(
      capability['operation'],
      'id',
      '$path Capability operations',
    );
    final directOperationIds = operations.keys.toSet()
      ..removeAll(const {
        'open_media_read',
        'copy_confirmed_media_to_sink',
        'attach_live_preview',
        'detach_live_preview',
        'attach_unconfirmed_preview_render',
        'detach_unconfirmed_preview_render',
      });
    final expectedIds = {
      ...directOperationIds,
      if (operations.containsKey('copy_confirmed_media_to_sink'))
        'materialize_media_resource',
      if (operations.containsKey('copy_confirmed_media_to_sink'))
        'release_materialized_media',
      if (operations.containsKey('copy_confirmed_media_to_sink'))
        'dismiss_capture_flow',
      'present_capture_flow',
    };
    if (!_sameStringSet(methods.keys.toSet(), expectedIds)) {
      errors.add('$path methods 必须精确包含可传输 Capability operation 与 presentation');
    }
    const protocolErrors = {
      'incompatible_wire_version',
      'invalid_wire_payload',
      'duplicate_request',
      'bridge_unavailable',
      'bridge_overloaded',
      'wire_encoding_failed',
    };
    for (final entry in methods.entries) {
      final method = entry.value;
      final label = '$path method ${entry.key}';
      if (entry.key == 'present_capture_flow') {
        _validateMediaCapturePresentationMethod(
          method,
          operations,
          payloads,
          protocolErrors,
          label,
        );
        continue;
      }
      if (entry.key == 'materialize_media_resource') {
        _validateMediaCaptureMaterializeMethod(
          method,
          operations,
          payloads,
          failureDelivery,
          protocolErrors,
          label,
        );
        continue;
      }
      if (entry.key == 'release_materialized_media') {
        _validateMediaCaptureReleaseMaterializedMethod(
          method,
          payloads,
          protocolErrors,
          label,
        );
        continue;
      }
      if (entry.key == 'dismiss_capture_flow') {
        _validateMediaCaptureDismissMethod(
          method,
          payloads,
          protocolErrors,
          label,
        );
        continue;
      }
      _validateCapabilityExactKeys(method, const {
        'id',
        'kind',
        'channelId',
        'capabilityOperationId',
        'requestPayloadId',
        'resultPayloadId',
        'resultType',
        'errorCodes',
        'completion',
        'platformSupport',
      }, label);
      final operation = operations[entry.key];
      if (operation == null || !directOperationIds.contains(entry.key)) {
        errors.add('$label 引用了未知 Capability operation');
        continue;
      }
      final expectedRequest = '${operation['requestId']}_payload';
      final expectedResult = '${operation['resultId']}_result_payload';
      final capabilityFailures =
          _capabilityStringSet(
            failureDelivery[entry.key]?['directFailureIds'],
            '$label directFailureIds',
          ) ??
          <String>{};
      final expectedErrors = {...capabilityFailures, ...protocolErrors};
      final actualErrors =
          _capabilityStringSet(method['errorCodes'], '$label errorCodes') ??
          <String>{};
      if (method['kind'] != 'direct_operation' ||
          method['capabilityOperationId'] != entry.key ||
          method['channelId'] != 'commands' ||
          method['requestPayloadId'] != expectedRequest ||
          method['resultPayloadId'] != expectedResult ||
          method['resultType'] != operation['resultId'] ||
          !payloads.containsKey(expectedRequest) ||
          !payloads.containsKey(expectedResult) ||
          !_sameStringSet(actualErrors, expectedErrors) ||
          method['completion'] != 'exactly_once') {
        errors.add('$label 的 Capability/Payload/Error/完成映射不一致');
      }
      _validateWirePlatformSupport(method['platformSupport'], label);
    }
    return methods;
  }

  Map<String, Map<String, Object?>> _validateWireEvents(
    Object? value,
    Map<String, Object?> capability,
    Map<String, Map<String, Object?>> payloads,
    String path,
  ) {
    final events = _wireObjectsById(value, 'id', '$path events');
    final capabilityEvents = _wireObjectsById(
      capability['event'],
      'id',
      '$path Capability events',
    );
    final expectedEventIds = capabilityEvents.keys.toSet()
      ..remove('render_attachment_revoked');
    if (!_sameStringSet(events.keys.toSet(), expectedEventIds)) {
      errors.add('$path events 必须映射全部可跨 Channel 的 Capability events');
    }
    for (final entry in events.entries) {
      final event = entry.value;
      final label = '$path event ${entry.key}';
      _validateCapabilityExactKeys(event, const {
        'id',
        'channelId',
        'capabilityEventId',
        'payloadId',
        'platformSupport',
      }, label);
      final expectedPayload = '${entry.key}_event_payload';
      if (!expectedEventIds.contains(entry.key) ||
          event['capabilityEventId'] != entry.key ||
          event['channelId'] != 'events' ||
          event['payloadId'] != expectedPayload ||
          !payloads.containsKey(expectedPayload)) {
        errors.add('$label 的 Capability/Payload 映射不一致');
      }
      _validateWirePlatformSupport(event['platformSupport'], label);
    }
    return events;
  }

  void _validateWireAsyncFailures(
    Object? value,
    Map<String, Object?> capability,
    Map<String, Map<String, Object?>> failurePayloads,
    String path,
  ) {
    final asyncFailures = _wireObjectsById(value, 'id', '$path asyncFailures');
    final capabilityFailureEmissions = <String>{};
    final machines = _wireObjectsById(
      capability['stateMachines'],
      'id',
      '$path Capability stateMachines',
    );
    for (final machine in machines.entries) {
      final transitions = _capabilityObjectList(
        machine.value['transitions'],
        '$path Capability ${machine.key}.transitions',
      );
      if (transitions == null) {
        continue;
      }
      for (final transition in transitions) {
        final emission = _capabilityObject(
          transition['emission'],
          '$path Capability ${machine.key}.emission',
        );
        if (emission?['kind'] == 'failure') {
          capabilityFailureEmissions.add(
            '${machine.key}|${transition['triggerId']}|${emission?['id']}',
          );
        }
      }
    }
    if (!_sameStringSet(capabilityFailureEmissions, const {
      'session|preview_timed_out|session_timeout',
    })) {
      errors.add('$path Capability failure emission 集合与 Wire V2 映射不一致');
    }
    if (!_sameStringSet(asyncFailures.keys.toSet(), const {
      'session_timeout',
    })) {
      errors.add('$path asyncFailures 必须完整映射 Capability failure emission');
    }
    final failure = asyncFailures['session_timeout'];
    if (failure == null) {
      return;
    }
    _validateCapabilityExactKeys(failure, const {
      'id',
      'channelId',
      'capabilityFailureId',
      'capabilityStateMachineId',
      'capabilityTriggerId',
      'payloadId',
      'failureType',
      'callbackThread',
      'sinkBehavior',
      'platformSupport',
    }, '$path asyncFailure session_timeout');
    if (failure['channelId'] != 'events' ||
        failure['capabilityFailureId'] != 'session_timeout' ||
        failure['capabilityStateMachineId'] != 'session' ||
        failure['capabilityTriggerId'] != 'preview_timed_out' ||
        failure['payloadId'] != 'session_timeout_failure_payload' ||
        !failurePayloads.containsKey('session_timeout_failure_payload') ||
        failure['failureType'] != 'session_timeout' ||
        failure['callbackThread'] != 'platform_ui_thread' ||
        failure['sinkBehavior'] != 'continue') {
      errors.add('$path asyncFailure session_timeout 映射不一致');
    }
    _validateWirePlatformSupport(
      failure['platformSupport'],
      '$path asyncFailure session_timeout',
    );
  }

  Map<String, Map<String, Object?>> _validateWireErrorDetailFields(
    Object? value,
    Map<String, Object?> capability,
    Map<String, Map<String, Object?>> fieldMappings,
    Map<String, Map<String, Object?>> methods,
    String path,
  ) {
    final details = _wireObjectsByWireKey(
      value,
      'key',
      '$path errorDetailFields',
    );
    const expectedKeys = {
      'operation',
      'capabilityFailureId',
      'actualWireVersion',
      'expectedWireVersion',
      'field',
      'reason',
      'lifecycleReason',
      'capacity',
    };
    if (!_sameStringSet(details.keys.toSet(), expectedKeys)) {
      errors.add('$path errorDetailFields 必须精确声明安全 details 字段');
    }
    final failureIds = _wireObjectsById(
      capability['failure'],
      'id',
      '$path Capability failures',
    ).keys.toSet();
    final hasTransferExport = methods.containsKey('materialize_media_resource');
    final expectedEnums = <String, Set<String>>{
      'operation': {...methods.keys, 'unknown_operation'},
      'capabilityFailureId': failureIds,
      'actualWireVersion': {},
      'expectedWireVersion': {},
      'field': {
        ...fieldMappings.values
            .map((mapping) => mapping['key'])
            .whereType<String>(),
        'wireVersion',
        'requestId',
        'payload',
        'resultType',
        'eventType',
        'failureType',
        'unknown_field',
      },
      'reason': {
        'missing_required_field',
        'unknown_field',
        'type_mismatch',
        'null_not_allowed',
        'non_finite',
        'out_of_range',
        'invalid_enum',
        'invalid_format',
        'integer_overflow',
        'result_type_mismatch',
        'native_value_unencodable',
      },
      'lifecycleReason': {
        'engine_detached',
        'activity_destroyed',
        'view_controller_destroyed',
        'adapter_disposed',
      },
      'capacity': {
        'pending_requests',
        'completed_request_tombstones',
        'active_presentation',
        if (hasTransferExport) 'active_exports',
        if (hasTransferExport) 'active_export_bytes',
        if (hasTransferExport) 'release_tombstones',
      },
    };
    const expectedSources = {
      'operation': 'method_id_or_unknown',
      'capabilityFailureId': 'capability_failure_id',
      'actualWireVersion': 'request_wire_version',
      'expectedWireVersion': 'contract_wire_version',
      'field': 'declared_field_key_or_unknown',
      'reason': 'closed_reason_code',
      'lifecycleReason': 'closed_lifecycle_reason',
      'capacity': 'closed_capacity_code',
    };
    for (final entry in details.entries) {
      final detail = entry.value;
      final label = '$path error detail ${entry.key}';
      _validateCapabilityExactKeys(detail, const {
        'key',
        'wireType',
        'source',
        'enumValues',
        'minLength',
        'maxLength',
        'minimum',
        'maximum',
        'redaction',
      }, label);
      final enumValues =
          _capabilityStringSet(detail['enumValues'], '$label enumValues') ??
          <String>{};
      if (!_sameStringSet(enumValues, expectedEnums[entry.key] ?? const {}) ||
          detail['source'] != expectedSources[entry.key] ||
          detail['redaction'] != 'allowlisted_value_only') {
        errors.add('$label 的 source/enum/redaction 不满足闭合集合');
      }
      final isVersion =
          entry.key == 'actualWireVersion' ||
          entry.key == 'expectedWireVersion';
      if (isVersion) {
        if (detail['wireType'] != 'int' ||
            detail['minLength'] != null ||
            detail['maxLength'] != null ||
            detail['minimum'] is! int ||
            detail['minimum'] != -9223372036854775808 ||
            detail['maximum'] is! int ||
            detail['maximum'] != 9223372036854775807) {
          errors.add('$label 必须使用 signed-64 int');
        }
      } else if (detail['wireType'] != 'string' ||
          detail['minLength'] != 1 ||
          detail['maxLength'] != 64 ||
          detail['minimum'] != null ||
          detail['maximum'] != null) {
        errors.add('$label 必须使用最长 64 字符的 allowlisted string');
      }
    }
    return details;
  }

  Map<String, Map<String, Object?>> _validateWireErrors(
    Object? value,
    Map<String, Object?> capability,
    Map<String, Map<String, Object?>> errorDetailFields,
    String path,
  ) {
    final wireErrors = _wireObjectsById(value, 'code', '$path errors');
    final failures = _wireObjectsById(
      capability['failure'],
      'id',
      '$path Capability failures',
    );
    final hasTransferExport = _wireObjectsById(
      capability['operation'],
      'id',
      '$path Capability operations',
    ).containsKey('copy_confirmed_media_to_sink');
    final protocolCodes = {
      'incompatible_wire_version',
      'invalid_wire_payload',
      'duplicate_request',
      'bridge_unavailable',
      'bridge_overloaded',
      'wire_encoding_failed',
      'listener_already_active',
      'presentation_conflict',
      if (hasTransferExport) 'transfer_store_overloaded',
      if (hasTransferExport) 'transfer_store_unavailable',
      if (hasTransferExport) 'materialized_media_invalid',
    };
    final mappedFailureIds = failures.keys.toSet()
      ..removeAll(const {
        'attachment_generation_retired',
        'attachment_target_conflict',
      });
    final expectedCodes = {...mappedFailureIds, ...protocolCodes};
    if (!_sameStringSet(wireErrors.keys.toSet(), expectedCodes)) {
      errors.add('$path errors 必须完整映射 Capability Failure 和固定 Wire error');
    }
    for (final entry in wireErrors.entries) {
      final error = entry.value;
      final label = '$path error ${entry.key}';
      _validateCapabilityExactKeys(error, const {
        'code',
        'source',
        'capabilityFailureId',
        'recoverable',
        'terminal',
        'messagePolicy',
        'detailsAllowedKeys',
      }, label);
      final details =
          _capabilityStringSet(
            error['detailsAllowedKeys'],
            '$label detailsAllowedKeys',
          ) ??
          <String>{};
      if (error['messagePolicy'] != 'static_redacted' ||
          !errorDetailFields.keys.toSet().containsAll(details) ||
          details.any((key) => !RegExp(r'^[a-z][a-zA-Z0-9]*$').hasMatch(key))) {
        errors.add('$label 必须使用脱敏 message 和 lowerCamelCase details key');
      }
      final failure = failures[entry.key];
      if (failure != null) {
        if (error['source'] != 'capability_failure' ||
            error['capabilityFailureId'] != entry.key ||
            error['recoverable'] != failure['recoverable'] ||
            error['terminal'] != failure['terminal'] ||
            !_sameStringSet(details, const {
              'operation',
              'capabilityFailureId',
            })) {
          errors.add('$label 必须原样映射 Capability Failure');
        }
        continue;
      }
      final expected = switch (entry.key) {
        'incompatible_wire_version' => (
          recoverable: false,
          details: {'actualWireVersion', 'expectedWireVersion'},
        ),
        'invalid_wire_payload' => (
          recoverable: true,
          details: {'operation', 'field', 'reason'},
        ),
        'duplicate_request' => (recoverable: true, details: {'operation'}),
        'bridge_unavailable' => (
          recoverable: true,
          details: {'operation', 'lifecycleReason'},
        ),
        'bridge_overloaded' => (
          recoverable: true,
          details: {'operation', 'capacity'},
        ),
        'wire_encoding_failed' => (
          recoverable: false,
          details: {'operation', 'field', 'reason'},
        ),
        'listener_already_active' => (recoverable: true, details: <String>{}),
        'presentation_conflict' => (
          recoverable: true,
          details: {'operation', 'capacity'},
        ),
        'transfer_store_overloaded' => (
          recoverable: true,
          details: {'operation', 'capacity'},
        ),
        'transfer_store_unavailable' => (
          recoverable: true,
          details: {'operation', 'lifecycleReason'},
        ),
        'materialized_media_invalid' => (
          recoverable: true,
          details: {'operation'},
        ),
        _ => null,
      };
      if (expected == null ||
          error['source'] != 'wire_protocol' ||
          error['capabilityFailureId'] != null ||
          error['recoverable'] != expected.recoverable ||
          error['terminal'] != false ||
          !_sameStringSet(details, expected.details)) {
        errors.add('$label 不是固定的 Wire protocol error');
      }
    }
    return wireErrors;
  }
}
