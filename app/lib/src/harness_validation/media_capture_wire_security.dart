part of '../harness_validator.dart';

/// Media Capture Wire privacy, redaction, and storage boundaries.
extension _HarnessMediaCaptureWireSecurity on _HarnessChecker {
  void _validateWireSecurity(
    Object? value,
    Map<String, Map<String, Object?>> fieldMappings,
    String path,
  ) {
    final security = _capabilityObject(value, '$path security');
    if (security == null) {
      return;
    }
    _validateCapabilityExactKeys(security, const {
      'dataClassifications',
      'policies',
    }, '$path security');
    final classifications = _wireObjectsById(
      security['dataClassifications'],
      'id',
      '$path security.dataClassifications',
    );
    final hasTransferExport = fieldMappings.containsKey('file_uri');
    final expectedClassifications =
        <
          String,
          ({
            Set<String> fields,
            Set<String> wireKeys,
            String classification,
            String policy,
          })
        >{
          'opaque_handles': (
            fields: {'session_handle', 'media_handle'},
            wireKeys: <String>{},
            classification: 'sensitive_identifier',
            policy: 'capability_created_opaque_only',
          ),
          'capture_configuration': (
            fields: {
              'enabled_media_types',
              'preferred_camera',
              'audio_enabled',
              'max_video_duration_millis',
              'flash_mode',
              'normalized_x',
              'normalized_y',
              'zoom_factor',
            },
            wireKeys: <String>{},
            classification: 'user_configuration',
            policy: 'operation_scoped',
          ),
          'capability_snapshot': (
            fields: {
              'active_camera',
              'available_cameras',
              'switch_camera_supported',
              'supported_flash_modes',
              'focus_point_supported',
              'min_zoom_factor',
              'max_zoom_factor',
            },
            wireKeys: <String>{},
            classification: 'operational_metadata',
            policy: 'minimal_metadata_only',
          ),
          'media_metadata': (
            fields: {
              'audio_included',
              'media_type',
              'pixel_width',
              'pixel_height',
              'duration_millis',
              'orientation_degrees',
              'byte_length',
              'lease_expires_at',
            },
            wireKeys: <String>{},
            classification: 'media_metadata',
            policy: 'minimal_metadata_only',
          ),
          'thumbnail_request': (
            fields: {'max_pixel_edge'},
            wireKeys: <String>{},
            classification: 'user_configuration',
            policy: 'operation_scoped',
          ),
          'sanitized_thumbnail_copy': (
            fields: {
              'thumbnail_copy',
              'thumbnail_byte_length',
              'thumbnail_pixel_width',
              'thumbnail_pixel_height',
              'thumbnail_content_type',
              'thumbnail_orientation_degrees',
              'poster_frame_millis',
            },
            wireKeys: <String>{},
            classification: 'sanitized_bounded_media_copy',
            policy: 'confirmed_active_lease_only',
          ),
          'failure_metadata': (
            fields: {'terminal_failure_id'},
            wireKeys: <String>{},
            classification: 'failure_metadata',
            policy: 'allowlisted_only',
          ),
          'protocol_metadata': (
            fields: <String>{},
            wireKeys: {
              'wireVersion',
              'requestId',
              'resultType',
              'eventType',
              'failureType',
            },
            classification: 'protocol_metadata',
            policy: 'allowlisted_only',
          ),
          'native_render_artifacts': (
            fields: <String>{},
            wireKeys: <String>{},
            classification: 'native_lifecycle_resource',
            policy: 'native_consumer_only',
          ),
          if (hasTransferExport)
            'transfer_locator': (
              fields: {'export_handle', 'file_uri', 'expires_at'},
              wireKeys: <String>{},
              classification: 'sensitive_local_locator',
              policy: 'immediate_infrastructure_import_only',
            ),
          if (hasTransferExport)
            'transfer_metadata': (
              fields: {'content_type', 'integrity_sha256'},
              wireKeys: <String>{},
              classification: 'media_metadata',
              policy: 'minimal_metadata_only',
            ),
          if (hasTransferExport)
            'presentation_control': (
              fields: {'presentation_request_id'},
              wireKeys: <String>{},
              classification: 'sensitive_identifier',
              policy: 'originating_client_cancel_only',
            ),
        };
    if (!_sameStringSet(
      classifications.keys.toSet(),
      expectedClassifications.keys.toSet(),
    )) {
      errors.add('$path security data classifications 不完整');
    }
    final classifiedFields = <String>{};
    for (final entry in classifications.entries) {
      final classification = entry.value;
      final label = '$path security classification ${entry.key}';
      _validateCapabilityExactKeys(classification, const {
        'id',
        'description',
        'fieldIds',
        'wireKeys',
        'classification',
        'transferPolicy',
      }, label);
      final fields =
          _capabilityStringSet(classification['fieldIds'], '$label fieldIds') ??
          <String>{};
      final wireKeys =
          _capabilityStringSet(classification['wireKeys'], '$label wireKeys') ??
          <String>{};
      classifiedFields.addAll(fields);
      final expected = expectedClassifications[entry.key];
      if (expected == null ||
          !_sameStringSet(fields, expected.fields) ||
          !_sameStringSet(wireKeys, expected.wireKeys) ||
          classification['classification'] != expected.classification ||
          classification['transferPolicy'] != expected.policy ||
          !_wireNonEmpty(classification['description'])) {
        errors.add('$label 与 Media Capture Wire V2/V3 数据分类不一致');
      }
    }
    if (!_sameStringSet(classifiedFields, fieldMappings.keys.toSet())) {
      errors.add('$path security 必须分类全部 Wire field mappings');
    }
    final policies = _wireObjectsById(
      security['policies'],
      'id',
      '$path security.policies',
    );
    final expectedPolicies = {
      'metadata_opaque_handle_and_bounded_thumbnail_only',
      'capability_created_opaque_handle_only',
      if (!hasTransferExport) 'path_transfer_forbidden',
      'free_form_payload_forbidden',
      'unknown_fields_rejected',
      'error_details_allowlisted',
      'sensitive_logging_redacted',
      'native_render_scope_channel_forbidden',
      'native_render_surface_artifacts_channel_forbidden',
      'native_render_diagnostics_redacted_no_projection',
      'no_native_render_path_bytes_fallback',
      'thumbnail_uint8list_only',
      'thumbnail_length_matches_bytes',
      'thumbnail_upright_jpeg_only',
      'thumbnail_exif_and_source_metadata_stripped',
      'thumbnail_confirmed_active_lease_only',
      'thumbnail_video_poster_deterministic',
      'no_media_path_uri_fallback',
      if (hasTransferExport) 'caller_path_forbidden',
      if (hasTransferExport) 'scoped_transfer_file_uri_only',
      if (hasTransferExport) 'transfer_locator_redacted',
      if (hasTransferExport) 'transfer_capacity_bounded',
      if (hasTransferExport) 'transfer_cleanup_exactly_once',
      if (hasTransferExport) 'source_media_release_order',
      if (hasTransferExport) 'no_raw_media_channel_transfer',
    };
    if (!_sameStringSet(policies.keys.toSet(), expectedPolicies)) {
      errors.add('$path security policies 不完整');
    }
    for (final entry in policies.entries) {
      _validateCapabilityExactKeys(entry.value, const {
        'id',
        'description',
      }, '$path security policy ${entry.key}');
      if (!_wireNonEmpty(entry.value['description'])) {
        errors.add('$path security policy ${entry.key} 必须有说明');
      }
    }
  }
}
