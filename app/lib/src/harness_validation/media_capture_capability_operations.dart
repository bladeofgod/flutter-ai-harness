part of '../harness_validator.dart';

/// Media Capture operations and their permission policies.
extension _HarnessMediaCaptureCapabilityOperations on _HarnessChecker {
  Set<String> _validateCapabilityOperations(
    Object? value,
    Set<String> requests,
    Set<String> results,
    Set<String> events,
    Set<String> failures,
    String path,
  ) {
    const expectedIds = {
      'start_session',
      'take_photo',
      'start_recording',
      'stop_recording',
      'switch_camera',
      'set_flash_mode',
      'set_focus_point',
      'set_zoom',
      'retake',
      'confirm',
      'cancel',
      'open_media_read',
      'release_media',
      'attach_live_preview',
      'detach_live_preview',
      'attach_unconfirmed_preview_render',
      'detach_unconfirmed_preview_render',
      'read_media_thumbnail',
      'copy_confirmed_media_to_sink',
    };
    const expectedRequestByOperation = {
      'start_session': 'start_session_request',
      'take_photo': 'session_action_request',
      'start_recording': 'session_action_request',
      'stop_recording': 'session_action_request',
      'switch_camera': 'session_action_request',
      'set_flash_mode': 'flash_mode_request',
      'set_focus_point': 'focus_point_request',
      'set_zoom': 'zoom_request',
      'retake': 'media_handle_request',
      'confirm': 'media_handle_request',
      'cancel': 'session_action_request',
      'open_media_read': 'media_handle_request',
      'release_media': 'media_handle_request',
      'attach_live_preview': 'live_preview_attachment_request',
      'detach_live_preview': 'live_preview_detach_request',
      'attach_unconfirmed_preview_render':
          'unconfirmed_preview_attachment_request',
      'detach_unconfirmed_preview_render': 'unconfirmed_preview_detach_request',
      'read_media_thumbnail': 'media_thumbnail_request',
      'copy_confirmed_media_to_sink': 'media_export_request',
    };
    const expectedResultByOperation = {
      'start_session': 'session_created',
      'take_photo': 'media_preview',
      'start_recording': 'recording_started',
      'stop_recording': 'media_preview',
      'switch_camera': 'control_applied',
      'set_flash_mode': 'control_applied',
      'set_focus_point': 'control_applied',
      'set_zoom': 'control_applied',
      'retake': 'retake_ready',
      'confirm': 'confirmed_media',
      'cancel': 'session_cancelled',
      'open_media_read': 'scoped_media_read',
      'release_media': 'media_released',
      'attach_live_preview': 'render_attachment_attached',
      'detach_live_preview': 'render_attachment_detached',
      'attach_unconfirmed_preview_render': 'render_attachment_attached',
      'detach_unconfirmed_preview_render': 'render_attachment_detached',
      'read_media_thumbnail': 'media_thumbnail',
      'copy_confirmed_media_to_sink': 'media_export_result',
    };
    const expectedScopesByOperation = <String, Set<String>>{
      'start_session': {'session'},
      'take_photo': {'session'},
      'start_recording': {'session'},
      'stop_recording': {'session'},
      'switch_camera': {'session'},
      'set_flash_mode': {'session'},
      'set_focus_point': {'session'},
      'set_zoom': {'session'},
      'retake': {'session', 'media'},
      'confirm': {'session', 'media'},
      'cancel': {'session'},
      'open_media_read': {'media'},
      'release_media': {'media'},
      'attach_live_preview': {'session'},
      'detach_live_preview': {'session'},
      'attach_unconfirmed_preview_render': {'media'},
      'detach_unconfirmed_preview_render': {'media'},
      'read_media_thumbnail': {'media'},
      'copy_confirmed_media_to_sink': {'media'},
    };
    const expectedResultScopeByOperation = <String, String>{
      'start_session': 'session',
      'take_photo': 'session',
      'start_recording': 'session',
      'stop_recording': 'session',
      'switch_camera': 'session',
      'set_flash_mode': 'session',
      'set_focus_point': 'session',
      'set_zoom': 'session',
      'retake': 'session',
      'confirm': 'session',
      'cancel': 'session',
      'open_media_read': 'media',
      'release_media': 'media',
      'attach_live_preview': 'session',
      'detach_live_preview': 'session',
      'attach_unconfirmed_preview_render': 'media',
      'detach_unconfirmed_preview_render': 'media',
      'read_media_thumbnail': 'media',
      'copy_confirmed_media_to_sink': 'media',
    };
    const expectedEventsByOperation = <String, Set<String>>{
      'start_session': {'session_ready', 'session_failed'},
      'take_photo': {'session_failed'},
      'start_recording': {'media_preview_ready', 'session_failed'},
      'stop_recording': {'session_failed'},
      'switch_camera': {'session_failed'},
      'set_flash_mode': {'session_failed'},
      'set_focus_point': {'session_failed'},
      'set_zoom': {'session_failed'},
      'retake': {},
      'confirm': {'media_lease_expired', 'media_read_revoked'},
      'cancel': {},
      'open_media_read': {'media_read_revoked'},
      'release_media': {'media_read_revoked'},
      'attach_live_preview': {'render_attachment_revoked'},
      'detach_live_preview': {},
      'attach_unconfirmed_preview_render': {'render_attachment_revoked'},
      'detach_unconfirmed_preview_render': {},
      'read_media_thumbnail': {},
      'copy_confirmed_media_to_sink': {},
    };
    const expectedFailuresByOperation = <String, Set<String>>{
      'start_session': {
        'invalid_argument',
        'permission_denied',
        'permission_restricted',
        'permission_permanently_denied',
        'resource_in_use',
        'storage_full',
        'unsupported_capability',
        'system_interrupted',
        'session_conflict',
      },
      'take_photo': {
        'session_invalid',
        'invalid_state',
        'invalid_argument',
        'storage_full',
        'encoding_failed',
        'unsupported_capability',
        'system_interrupted',
      },
      'start_recording': {
        'session_invalid',
        'invalid_state',
        'invalid_argument',
        'permission_denied',
        'permission_restricted',
        'permission_permanently_denied',
        'resource_in_use',
        'storage_full',
        'encoding_failed',
        'unsupported_capability',
        'system_interrupted',
      },
      'stop_recording': {
        'session_invalid',
        'invalid_state',
        'invalid_argument',
        'encoding_failed',
        'system_interrupted',
      },
      'switch_camera': {
        'session_invalid',
        'invalid_state',
        'invalid_argument',
        'resource_in_use',
        'unsupported_capability',
        'system_interrupted',
      },
      'set_flash_mode': {
        'session_invalid',
        'invalid_state',
        'invalid_argument',
        'unsupported_capability',
        'system_interrupted',
      },
      'set_focus_point': {
        'session_invalid',
        'invalid_state',
        'invalid_argument',
        'unsupported_capability',
        'system_interrupted',
      },
      'set_zoom': {
        'session_invalid',
        'invalid_state',
        'invalid_argument',
        'unsupported_capability',
        'system_interrupted',
      },
      'retake': {
        'session_invalid',
        'media_invalid',
        'invalid_state',
        'invalid_argument',
      },
      'confirm': {
        'session_invalid',
        'media_invalid',
        'invalid_state',
        'invalid_argument',
      },
      'cancel': {'session_invalid', 'invalid_state', 'invalid_argument'},
      'open_media_read': {'media_invalid', 'invalid_state', 'invalid_argument'},
      'release_media': {'media_invalid', 'invalid_state', 'invalid_argument'},
      'attach_live_preview': {
        'session_invalid',
        'invalid_state',
        'invalid_argument',
        'attachment_generation_retired',
        'attachment_target_conflict',
        'system_interrupted',
      },
      'detach_live_preview': {
        'session_invalid',
        'invalid_state',
        'invalid_argument',
      },
      'attach_unconfirmed_preview_render': {
        'media_invalid',
        'invalid_state',
        'invalid_argument',
        'attachment_generation_retired',
        'attachment_target_conflict',
        'system_interrupted',
      },
      'detach_unconfirmed_preview_render': {
        'media_invalid',
        'invalid_state',
        'invalid_argument',
      },
      'read_media_thumbnail': {
        'media_invalid',
        'invalid_state',
        'invalid_argument',
        'thumbnail_generation_failed',
        'thumbnail_generation_cancelled',
        'thumbnail_overloaded',
      },
      'copy_confirmed_media_to_sink': {
        'media_invalid',
        'invalid_state',
        'invalid_argument',
        'system_interrupted',
        'media_export_conflict',
        'media_export_overloaded',
        'media_export_too_large',
        'media_export_sink_rejected',
        'media_export_read_failed',
        'media_export_write_failed',
        'media_export_cancelled',
        'media_export_timed_out',
      },
    };
    final operations = _capabilityObjectList(value, '$path operation');
    final ids = <String>{};
    if (operations == null) {
      return ids;
    }
    for (final operation in operations) {
      _validateCapabilityExactKeys(operation, const {
        'id',
        'description',
        'requestId',
        'resultId',
        'resultScope',
        'eventIds',
        'failureIds',
        'scopes',
        'validFrom',
      }, '$path operation entry');
      _addStableCapabilityId(ids, operation['id'], '$path operation');
      _validateCapabilityDescription(operation, '$path operation entry');
      final operationId = operation['id'];
      if (!requests.contains(operation['requestId'])) {
        errors.add('$path operation 引用了未知 requestId：${operation['requestId']}');
      }
      if (!results.contains(operation['resultId'])) {
        errors.add('$path operation 引用了未知 resultId：${operation['resultId']}');
      }
      final eventIds = _capabilityStringSet(
        operation['eventIds'],
        '$path operation.eventIds',
      );
      final failureIds = _capabilityStringSet(
        operation['failureIds'],
        '$path operation.failureIds',
      );
      for (final eventId in eventIds ?? const <String>{}) {
        if (!events.contains(eventId)) {
          errors.add('$path operation 引用了未知 eventId：$eventId');
        }
      }
      for (final failureId in failureIds ?? const <String>{}) {
        if (!failures.contains(failureId)) {
          errors.add('$path operation 引用了未知 failureId：$failureId');
        }
      }
      final scopes = _capabilityStringSet(
        operation['scopes'],
        '$path operation.scopes',
      );
      if (scopes != null &&
          (scopes.isEmpty || !const {'session', 'media'}.containsAll(scopes))) {
        errors.add('$path operation.scopes 必须是非空 session/media 集合');
      }
      if (operationId is String &&
          (operation['requestId'] != expectedRequestByOperation[operationId] ||
              operation['resultId'] != expectedResultByOperation[operationId] ||
              operation['resultScope'] !=
                  expectedResultScopeByOperation[operationId] ||
              scopes == null ||
              !_sameStringSet(
                scopes,
                expectedScopesByOperation[operationId] ?? const <String>{},
              ) ||
              eventIds == null ||
              !_sameStringSet(
                eventIds,
                expectedEventsByOperation[operationId] ?? const <String>{},
              ) ||
              failureIds == null ||
              !_sameStringSet(
                failureIds,
                expectedFailuresByOperation[operationId] ?? const <String>{},
              ))) {
        errors.add(
          '$path operation $operationId 的 request/result/event/failure/scope 不正确',
        );
      }
      final validFrom = _capabilityObjectList(
        operation['validFrom'],
        '$path operation.validFrom',
      );
      final validFromScopes = <String>{};
      for (final entry in validFrom ?? const <Map<String, Object?>>[]) {
        _validateCapabilityExactKeys(entry, const {
          'scope',
          'states',
        }, '$path operation.validFrom entry');
        final scope = entry['scope'];
        if (scope is! String ||
            !const {'session', 'media'}.contains(scope) ||
            scopes == null ||
            !scopes.contains(scope)) {
          errors.add('$path operation.validFrom 使用未声明 scope：$scope');
        } else if (!validFromScopes.add(scope)) {
          errors.add('$path operation.validFrom 重复 scope：$scope');
        }
        final states = _capabilityStringSet(
          entry['states'],
          '$path operation.validFrom.states',
        );
        if (states != null && states.isEmpty) {
          errors.add('$path operation.validFrom.states 不得为空');
        }
        for (final state in states ?? const <String>{}) {
          _validateStableCapabilityId(state, '$path operation.validFrom');
        }
      }
      if (scopes != null && !_sameStringSet(validFromScopes, scopes)) {
        errors.add('$path operation 的 scopes 与 validFrom scopes 必须精确一致');
      }
      if (scopes != null && !scopes.contains(operation['resultScope'])) {
        errors.add('$path operation.resultScope 必须属于 scopes');
      }
    }
    if (!_sameStringSet(ids, expectedIds)) {
      errors.add('$path 的 operation ID 与已批准 V4 范围不一致');
    }
    return ids;
  }

  void _validateCapabilityPermissions(
    Object? value,
    Set<String> operations,
    String path,
  ) {
    final permission = _capabilityObject(value, '$path permission');
    if (permission == null) {
      return;
    }
    _validateCapabilityExactKeys(permission, const {
      'requestTrigger',
      'resources',
      'states',
    }, '$path permission');
    if (permission['requestTrigger'] != 'explicit_user_action') {
      errors.add('$path 的权限请求必须由明确用户操作触发');
    }
    final resources = _capabilityObjectList(
      permission['resources'],
      '$path permission.resources',
    );
    final resourceIds = <String>{};
    final policies = <String, String>{};
    final operationsByResource = <String, Set<String>>{};
    if (resources != null) {
      for (final resource in resources) {
        _validateCapabilityExactKeys(resource, const {
          'id',
          'description',
          'requiredForOperations',
          'requestPolicy',
        }, '$path permission resource');
        _addStableCapabilityId(
          resourceIds,
          resource['id'],
          '$path permission resource',
        );
        _validateCapabilityDescription(resource, '$path permission resource');
        if (resource['id'] is String && resource['requestPolicy'] is String) {
          policies[resource['id'] as String] =
              resource['requestPolicy'] as String;
        }
        final requiredOperations = _capabilityStringSet(
          resource['requiredForOperations'],
          '$path permission.requiredForOperations',
        );
        if (resource['id'] is String && requiredOperations != null) {
          operationsByResource[resource['id'] as String] = requiredOperations;
        }
        for (final operation in requiredOperations ?? const <String>{}) {
          if (!operations.contains(operation)) {
            errors.add('$path permission 引用了未知 operation：$operation');
          }
        }
      }
    }
    if (!_sameStringSet(resourceIds, const {
      'camera',
      'microphone',
      'photo_library',
    })) {
      errors.add('$path 必须分离 Camera、Microphone 与 Photo Library 权限');
    }
    if (policies['camera'] != 'request_when_user_starts_capture' ||
        policies['microphone'] != 'request_when_user_starts_audio_recording' ||
        policies['photo_library'] != 'never_request_non_target') {
      errors.add('$path 的权限按需请求或 Photo Library 非目标策略不完整');
    }
    const expectedPermissionOperations = <String, Set<String>>{
      'camera': {'start_session', 'take_photo', 'start_recording'},
      'microphone': {'start_recording'},
      'photo_library': {},
    };
    for (final entry in expectedPermissionOperations.entries) {
      final actual = operationsByResource[entry.key];
      if (actual == null || !_sameStringSet(actual, entry.value)) {
        errors.add('$path 的 ${entry.key} requiredForOperations 不正确');
      }
    }

    final states = _capabilityObjectList(
      permission['states'],
      '$path permission.states',
    );
    final stateIds = <String>{};
    if (states != null) {
      for (final state in states) {
        _validateCapabilityExactKeys(state, const {
          'id',
          'description',
        }, '$path permission state');
        _addStableCapabilityId(stateIds, state['id'], '$path permission state');
        _validateCapabilityDescription(state, '$path permission state');
      }
    }
    const expectedStates = {
      'not_determined',
      'granted',
      'denied',
      'restricted',
      'permanently_denied',
      'unsupported',
    };
    if (!_sameStringSet(stateIds, expectedStates)) {
      errors.add('$path 的 permission state 与已批准语义不一致');
    }
  }
}
