part of '../harness_validator.dart';

/// Media Capture fields, payload shapes, and terminal failure semantics.
extension _HarnessMediaCaptureCapabilityShapes on _HarnessChecker {
  Map<String, String> _validateCapabilityFields(Object? value, String path) {
    final fields = _capabilityObjectList(value, '$path field');
    final signatures = <String, String>{};
    if (fields == null) {
      return signatures;
    }
    const valueTypes = {
      'boolean',
      'decimal',
      'enum',
      'integer',
      'bounded_copy',
      'callback_resource',
      'opaque_id',
      'sink_capability',
      'scoped_read_access',
      'string',
      'string_list',
      'timestamp',
    };
    const expectedTypes = {
      'enabled_media_types': 'string_list|true|false|photo,video',
      'preferred_camera': 'enum|true|false|front,rear',
      'audio_enabled': 'boolean|true|false|',
      'max_video_duration_millis': 'integer|true|false|',
      'session_handle': 'opaque_id|true|false|',
      'flash_mode': 'enum|true|false|auto,off,on,torch',
      'normalized_x': 'decimal|true|false|',
      'normalized_y': 'decimal|true|false|',
      'zoom_factor': 'decimal|true|false|',
      'media_handle': 'opaque_id|true|false|',
      'active_camera': 'enum|true|false|front,rear',
      'available_cameras': 'string_list|true|false|front,rear',
      'switch_camera_supported': 'boolean|true|false|',
      'supported_flash_modes': 'string_list|true|false|auto,off,on,torch',
      'focus_point_supported': 'boolean|true|false|',
      'min_zoom_factor': 'decimal|true|false|',
      'max_zoom_factor': 'decimal|true|false|',
      'audio_included': 'boolean|true|false|',
      'media_type': 'enum|true|false|photo,video',
      'pixel_width': 'integer|true|false|',
      'pixel_height': 'integer|true|false|',
      'duration_millis': 'integer|true|true|',
      'orientation_degrees': 'integer|true|false|',
      'byte_length': 'integer|true|false|',
      'lease_expires_at': 'timestamp|true|false|',
      'read_access': 'scoped_read_access|true|false|',
      'content_type': 'string|true|false|',
      'terminal_failure_id':
          'enum|true|false|encoding_failed,permission_denied,'
          'permission_permanently_denied,permission_restricted,'
          'resource_in_use,session_timeout,storage_full,system_interrupted',
      'render_target_adapter': 'callback_resource|true|false|',
      'owner_generation': 'integer|true|false|',
      'attachment_kind': 'enum|true|false|live_preview,unconfirmed_preview',
      'max_pixel_edge': 'integer|true|false|',
      'thumbnail_copy': 'bounded_copy|true|false|',
      'thumbnail_byte_length': 'integer|true|false|',
      'thumbnail_pixel_width': 'integer|true|false|',
      'thumbnail_pixel_height': 'integer|true|false|',
      'thumbnail_content_type': 'string|true|false|',
      'thumbnail_orientation_degrees': 'integer|true|false|',
      'poster_frame_millis': 'integer|true|true|',
      'media_copy_sink': 'sink_capability|true|false|',
      'media_export_max_length': 'integer|true|false|',
    };
    const expectedValidation = {
      'enabled_media_types': 'false|null|null||1|2|none|null|reject|',
      'preferred_camera':
          'false|null|null||null|null|none|null|not_applicable|',
      'audio_enabled': 'false|null|null||null|null|none|null|not_applicable|',
      'max_video_duration_millis':
          'true|1|60000||null|null|duration_millis|null|reject|',
      'session_handle':
          'false|null|null||null|null|opaque_handle|null|not_applicable|',
      'flash_mode': 'false|null|null||null|null|none|null|reject|',
      'normalized_x': 'true|0|1||null|null|normalized_coordinate|null|reject|',
      'normalized_y': 'true|0|1||null|null|normalized_coordinate|null|reject|',
      'zoom_factor':
          'true|null|null||null|null|zoom_factor|session_zoom_range|reject|',
      'media_handle':
          'false|null|null||null|null|opaque_handle|null|not_applicable|',
      'active_camera': 'false|null|null||null|null|none|null|not_applicable|',
      'available_cameras': 'false|null|null||1|2|none|null|not_applicable|',
      'switch_camera_supported':
          'false|null|null||null|null|none|null|not_applicable|',
      'supported_flash_modes': 'false|null|null||1|4|none|null|not_applicable|',
      'focus_point_supported':
          'false|null|null||null|null|none|null|not_applicable|',
      'min_zoom_factor': 'true|0.01|null||null|null|zoom_bound|null|reject|',
      'max_zoom_factor': 'true|0.01|null||null|null|zoom_bound|null|reject|',
      'audio_included': 'false|null|null||null|null|none|null|not_applicable|',
      'media_type': 'false|null|null||null|null|none|null|not_applicable|',
      'pixel_width': 'true|1|null||null|null|pixel_dimension|null|reject|',
      'pixel_height': 'true|1|null||null|null|pixel_dimension|null|reject|',
      'duration_millis':
          'true|1|60000||null|null|duration_millis|null|reject|'
          'media_type:equals:photo:must_be_null,'
          'media_type:equals:video:must_be_non_null',
      'orientation_degrees':
          'true|null|null|0,90,180,270|null|null|orientation_degrees|null|reject|',
      'byte_length': 'true|1|null||null|null|byte_length|null|reject|',
      'lease_expires_at':
          'true|0|null||null|null|unix_epoch_millis|null|reject|',
      'read_access':
          'false|null|null||null|null|scoped_read_access|null|not_applicable|',
      'content_type': 'false|null|null||null|null|mime_type|null|reject|',
      'terminal_failure_id':
          'false|null|null||null|null|none|null|not_applicable|',
      'render_target_adapter':
          'false|null|null||null|null|render_target_adapter|null|not_applicable|',
      'owner_generation':
          'true|1|9223372036854775807||null|null|owner_generation|null|reject|',
      'attachment_kind': 'false|null|null||null|null|none|null|reject|',
      'max_pixel_edge': 'true|64|512||null|null|pixel_dimension|null|reject|',
      'thumbnail_copy':
          'false|null|null||null|null|caller_owned_bounded_copy|null|not_applicable|',
      'thumbnail_byte_length':
          'true|1|524288||null|null|byte_length|null|reject|',
      'thumbnail_pixel_width':
          'true|1|512||null|null|pixel_dimension|max_pixel_edge|reject|',
      'thumbnail_pixel_height':
          'true|1|512||null|null|pixel_dimension|max_pixel_edge|reject|',
      'thumbnail_content_type':
          'false|null|null||null|null|image_jpeg_content_type|null|reject|',
      'thumbnail_orientation_degrees':
          'true|null|null|0|null|null|orientation_degrees|null|reject|',
      'poster_frame_millis':
          'true|0|60000||null|null|duration_millis|null|reject|'
          'media_type:equals:photo:must_be_null,'
          'media_type:equals:video:must_be_non_null',
      'media_copy_sink':
          'false|null|null||null|null|native_only_sink_capability|null|not_applicable|',
      'media_export_max_length':
          'true|1|52428800||null|null|byte_length|null|reject|',
    };

    for (final field in fields) {
      _validateCapabilityExactKeys(field, const {
        'id',
        'description',
        'valueType',
        'required',
        'nullable',
        'enumValues',
        'validation',
      }, '$path field entry');
      final id = field['id'];
      if (id is! String) {
        errors.add('$path field 必须声明字符串 id');
        continue;
      }
      _validateStableCapabilityId(id, '$path field');
      if (signatures.containsKey(id)) {
        errors.add('$path field 包含重复 id：$id');
      }
      _validateCapabilityDescription(field, '$path field entry');
      if (id == 'render_target_adapter' &&
          field['description'] !=
              'Native-only callback resource implemented by a module-defined '
                  'concrete platform surface; its outer lifecycle is '
                  'consumer-owned while backing target, source, renderer, '
                  'and mount binding remain module-private.') {
        errors.add(
          '$path render_target_adapter 必须允许 module-defined concrete surface 并保持内部 mount 私有',
        );
      }
      if (!valueTypes.contains(field['valueType']) ||
          field['required'] is! bool ||
          field['nullable'] is! bool) {
        errors.add('$path field $id 的类型/required/nullable 无效');
      }
      final enumValues = _capabilityStringSet(
        field['enumValues'],
        '$path field.$id.enumValues',
      );
      for (final value in enumValues ?? const <String>{}) {
        _validateStableCapabilityId(value, '$path field.$id.enumValues');
      }
      final sortedEnums = (enumValues ?? const <String>{}).toList()..sort();
      final typeSignature =
          '${field['valueType']}|${field['required']}|${field['nullable']}|'
          '${sortedEnums.join(',')}';
      if (expectedTypes[id] != typeSignature) {
        errors.add('$path field $id 的类型语义与 V4 Profile 不一致');
      }
      final validation = _capabilityObject(
        field['validation'],
        '$path field.$id.validation',
      );
      final validationSignature = _capabilityValidationSignature(
        validation,
        '$path field.$id.validation',
      );
      if (expectedValidation[id] != validationSignature) {
        errors.add('$path field $id 的结构化 validation 与 V4 Profile 不一致');
      }
      signatures[id] = '$typeSignature|$validationSignature';
    }
    if (!_sameStringSet(signatures.keys.toSet(), expectedTypes.keys.toSet())) {
      errors.add('$path 的 field ID 与 Media Capture V4 Profile 不一致');
    }
    if (!_sameStringSet(
      expectedValidation.keys.toSet(),
      expectedTypes.keys.toSet(),
    )) {
      errors.add('Harness 的 Media Capture field validation 快照不完整');
    }
    return signatures;
  }

  Set<String> _validateCapabilityDataShapes(
    Object? value,
    String field,
    Set<String> expectedIds,
    Map<String, String> definedFields,
    String path,
  ) {
    final shapes = _capabilityObjectList(value, '$path $field');
    final ids = <String>{};
    if (shapes == null) {
      return ids;
    }
    const requestFieldIds = <String, Set<String>>{
      'start_session_request': {
        'enabled_media_types',
        'preferred_camera',
        'audio_enabled',
        'max_video_duration_millis',
      },
      'session_action_request': {'session_handle'},
      'flash_mode_request': {'session_handle', 'flash_mode'},
      'focus_point_request': {'session_handle', 'normalized_x', 'normalized_y'},
      'zoom_request': {'session_handle', 'zoom_factor'},
      'media_handle_request': {'media_handle'},
      'live_preview_attachment_request': {
        'session_handle',
        'render_target_adapter',
        'owner_generation',
      },
      'live_preview_detach_request': {
        'session_handle',
        'render_target_adapter',
        'owner_generation',
      },
      'unconfirmed_preview_attachment_request': {
        'media_handle',
        'render_target_adapter',
        'owner_generation',
      },
      'unconfirmed_preview_detach_request': {
        'media_handle',
        'render_target_adapter',
        'owner_generation',
      },
      'media_thumbnail_request': {'media_handle', 'max_pixel_edge'},
      'media_export_request': {
        'media_handle',
        'media_copy_sink',
        'media_export_max_length',
      },
    };
    const resultFieldIds = <String, Set<String>>{
      'session_created': {'session_handle'},
      'control_applied': {'session_handle'},
      'recording_started': {'session_handle', 'audio_included'},
      'media_preview': {
        'media_handle',
        'media_type',
        'pixel_width',
        'pixel_height',
        'duration_millis',
        'orientation_degrees',
        'byte_length',
      },
      'retake_ready': {'session_handle'},
      'confirmed_media': {
        'media_handle',
        'media_type',
        'pixel_width',
        'pixel_height',
        'duration_millis',
        'orientation_degrees',
        'byte_length',
        'lease_expires_at',
      },
      'session_cancelled': {'session_handle'},
      'scoped_media_read': {
        'media_handle',
        'read_access',
        'byte_length',
        'content_type',
      },
      'media_released': {'media_handle'},
      'render_attachment_attached': {'attachment_kind', 'owner_generation'},
      'render_attachment_detached': {'attachment_kind', 'owner_generation'},
      'media_thumbnail': {
        'media_handle',
        'thumbnail_copy',
        'thumbnail_byte_length',
        'thumbnail_pixel_width',
        'thumbnail_pixel_height',
        'thumbnail_content_type',
        'thumbnail_orientation_degrees',
        'media_type',
        'poster_frame_millis',
      },
      'media_export_result': {
        'media_handle',
        'media_type',
        'content_type',
        'byte_length',
      },
    };
    const eventFieldIds = <String, Set<String>>{
      'session_ready': {
        'session_handle',
        'active_camera',
        'available_cameras',
        'switch_camera_supported',
        'supported_flash_modes',
        'focus_point_supported',
        'min_zoom_factor',
        'max_zoom_factor',
      },
      'session_failed': {'session_handle', 'terminal_failure_id'},
      'media_preview_ready': {
        'session_handle',
        'media_handle',
        'media_type',
        'pixel_width',
        'pixel_height',
        'duration_millis',
        'orientation_degrees',
        'byte_length',
      },
      'media_lease_expired': {'media_handle'},
      'media_read_revoked': {'media_handle'},
      'render_attachment_revoked': {'attachment_kind', 'owner_generation'},
    };
    final expectedFieldIds = switch (field) {
      'request' => requestFieldIds,
      'result' => resultFieldIds,
      'event' => eventFieldIds,
      _ => const <String, Set<String>>{},
    };
    for (final shape in shapes) {
      _validateCapabilityExactKeys(shape, const {
        'id',
        'description',
        'fieldIds',
      }, '$path $field entry');
      _addStableCapabilityId(ids, shape['id'], '$path $field');
      _validateCapabilityDescription(shape, '$path $field entry');
      final fieldIds = _capabilityStringSet(
        shape['fieldIds'],
        '$path $field.fieldIds',
      );
      if (fieldIds == null) {
        continue;
      }
      for (final fieldId in fieldIds) {
        _validateStableCapabilityId(fieldId, '$path $field.fieldIds');
        if (!definedFields.containsKey(fieldId)) {
          errors.add('$path 的 $field 引用了未知 field：$fieldId');
        }
      }
      final shapeId = shape['id'];
      final expectedShapeFields = shapeId is String
          ? expectedFieldIds[shapeId]
          : null;
      if (shapeId is String &&
          (expectedShapeFields == null ||
              !_sameStringSet(expectedShapeFields, fieldIds))) {
        errors.add('$path 的 $field.$shapeId fieldIds 与已批准 V4 快照不一致');
      }
    }
    if (!_sameStringSet(ids, expectedIds)) {
      errors.add('$path 的 $field ID 与已批准 V4 快照不一致');
    }
    return ids;
  }

  void _validateCapabilityTerminalFailureField(
    Object? fieldValue,
    Object? failureValue,
    String path,
  ) {
    final fields = _capabilityObjectList(fieldValue, '$path field');
    final failures = _capabilityObjectList(failureValue, '$path failure');
    if (fields == null || failures == null) {
      return;
    }
    final terminalField = fields.where(
      (field) => field['id'] == 'terminal_failure_id',
    );
    if (terminalField.length != 1) {
      return;
    }
    final declaredIds = _capabilityStringSet(
      terminalField.single['enumValues'],
      '$path terminal_failure_id.enumValues',
    );
    final terminalIds = <String>{};
    for (final failure in failures) {
      if (failure['terminal'] == true && failure['id'] is String) {
        terminalIds.add(failure['id'] as String);
      }
    }
    if (declaredIds != null && !_sameStringSet(declaredIds, terminalIds)) {
      errors.add('$path terminal_failure_id 必须精确枚举 terminal Failure ID');
    }
  }

  Set<String> _validateCapabilityFailures(Object? value, String path) {
    const expectedIds = {
      'permission_denied',
      'permission_restricted',
      'permission_permanently_denied',
      'resource_in_use',
      'storage_full',
      'encoding_failed',
      'media_invalid',
      'session_invalid',
      'unsupported_capability',
      'system_interrupted',
      'session_conflict',
      'invalid_state',
      'invalid_argument',
      'session_timeout',
      'thumbnail_generation_failed',
      'thumbnail_generation_cancelled',
      'thumbnail_overloaded',
      'attachment_generation_retired',
      'attachment_target_conflict',
      'media_export_conflict',
      'media_export_overloaded',
      'media_export_too_large',
      'media_export_sink_rejected',
      'media_export_read_failed',
      'media_export_write_failed',
      'media_export_cancelled',
      'media_export_timed_out',
    };
    const expectedBehavior = {
      'permission_denied': 'true|true',
      'permission_restricted': 'false|true',
      'permission_permanently_denied': 'false|true',
      'resource_in_use': 'true|true',
      'storage_full': 'true|true',
      'encoding_failed': 'true|true',
      'media_invalid': 'false|false',
      'session_invalid': 'false|false',
      'unsupported_capability': 'true|false',
      'system_interrupted': 'true|true',
      'session_conflict': 'true|false',
      'invalid_state': 'true|false',
      'invalid_argument': 'true|false',
      'session_timeout': 'true|true',
      'thumbnail_generation_failed': 'true|false',
      'thumbnail_generation_cancelled': 'true|false',
      'thumbnail_overloaded': 'true|false',
      'attachment_generation_retired': 'false|false',
      'attachment_target_conflict': 'true|false',
      'media_export_conflict': 'true|false',
      'media_export_overloaded': 'true|false',
      'media_export_too_large': 'true|false',
      'media_export_sink_rejected': 'true|false',
      'media_export_read_failed': 'true|false',
      'media_export_write_failed': 'true|false',
      'media_export_cancelled': 'true|false',
      'media_export_timed_out': 'true|false',
    };
    final failures = _capabilityObjectList(value, '$path failure');
    final ids = <String>{};
    if (failures == null) {
      return ids;
    }
    for (final failure in failures) {
      _validateCapabilityExactKeys(failure, const {
        'id',
        'description',
        'recoverable',
        'terminal',
      }, '$path failure entry');
      _addStableCapabilityId(ids, failure['id'], '$path failure');
      _validateCapabilityDescription(failure, '$path failure entry');
      if (failure['recoverable'] is! bool || failure['terminal'] is! bool) {
        errors.add('$path failure 的 recoverable/terminal 必须是 bool');
      }
      if (failure['id'] is String &&
          expectedBehavior[failure['id']] !=
              '${failure['recoverable']}|${failure['terminal']}') {
        errors.add('$path failure ${failure['id']} 的恢复/终止语义不正确');
      }
    }
    if (!_sameStringSet(ids, expectedIds)) {
      errors.add('$path 的 failure ID 与已批准 V4 语义不一致');
    }
    if (ids.contains('cancel') || ids.contains('session_cancelled')) {
      errors.add('$path 不得把用户取消定义为 failure');
    }
    return ids;
  }
}
