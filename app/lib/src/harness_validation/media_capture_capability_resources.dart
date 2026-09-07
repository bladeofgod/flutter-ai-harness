part of '../harness_validator.dart';

/// Media Capture resource ownership, cleanup, and render attachments.
extension _HarnessMediaCaptureCapabilityResources on _HarnessChecker {
  void _validateCapabilityResourcePolicy(
    Object? value,
    Map<String, String> fields,
    Set<String> operations,
    Set<String> stateIds,
    Set<String> lifecycleRules,
    Set<String> failures,
    String path,
  ) {
    final policy = _capabilityObject(value, '$path resourcePolicy');
    if (policy == null) {
      return;
    }
    _validateCapabilityExactKeys(policy, const {
      'resources',
      'ownershipPhases',
      'handles',
      'leases',
      'attachments',
      'renderSurfaces',
      'boundedCopies',
      'streamingCopies',
      'cleanup',
      'privacy',
    }, '$path resourcePolicy');

    final resources = _capabilityObjectList(
      policy['resources'],
      '$path resourcePolicy.resources',
    );
    final resourceIds = <String>{};
    const expectedResources = {
      'capture_session': 'managed_session|native_module|memory_registry',
      'captured_media': 'managed_file|native_module|app_private_temporary',
      'live_preview_attachment':
          'callback_attachment|native_module|transient_memory',
      'unconfirmed_preview_render_attachment':
          'callback_attachment|native_module|transient_memory',
      'live_platform_render_surface':
          'module_defined_platform_surface|native_consumer|transient_ui',
      'unconfirmed_platform_render_surface':
          'module_defined_platform_surface|native_consumer|transient_ui',
      'thumbnail_generation_job': 'managed_job|native_module|transient_memory',
      'thumbnail_generation_buffer':
          'managed_buffer|native_module|transient_sensitive_memory',
      'thumbnail_copy': 'bounded_copy|caller|caller_memory',
      'media_export_job': 'managed_job|native_module|transient_memory',
      'media_export_buffer':
          'managed_buffer|native_module|transient_sensitive_memory',
    };
    for (final resource in resources ?? const <Map<String, Object?>>[]) {
      _validateCapabilityExactKeys(resource, const {
        'id',
        'description',
        'kind',
        'physicalOwner',
        'storageScope',
      }, '$path resourcePolicy resource');
      _addStableCapabilityId(
        resourceIds,
        resource['id'],
        '$path resourcePolicy resource',
      );
      _validateCapabilityDescription(resource, '$path resourcePolicy resource');
      if (resource['id'] is String &&
          expectedResources[resource['id']] !=
              '${resource['kind']}|${resource['physicalOwner']}|'
                  '${resource['storageScope']}') {
        errors.add('$path resource ${resource['id']} 与 V4 Profile 不一致');
      }
    }
    if (!_sameStringSet(resourceIds, expectedResources.keys.toSet())) {
      errors.add('$path resourcePolicy.resources 不完整');
    }

    final phases = _capabilityObjectList(
      policy['ownershipPhases'],
      '$path resourcePolicy.ownershipPhases',
    );
    final phaseSignatures = <String, String>{};
    for (final phase in phases ?? const <Map<String, Object?>>[]) {
      _validateCapabilityExactKeys(phase, const {
        'id',
        'description',
        'resourceId',
        'stateMachineId',
        'stateIds',
        'logicalOwner',
        'expiresAfterSeconds',
      }, '$path ownership phase');
      final id = phase['id'];
      final states = _capabilityStringSet(
        phase['stateIds'],
        '$path ownership phase stateIds',
      );
      if (id is String && states != null) {
        if (phaseSignatures.containsKey(id)) {
          errors.add('$path ownershipPhases 包含重复 id：$id');
        }
        final sortedStates = states.toList()..sort();
        phaseSignatures[id] =
            '${phase['resourceId']}|${phase['stateMachineId']}|'
            '${sortedStates.join(',')}|${phase['logicalOwner']}|'
            '${phase['expiresAfterSeconds']}';
      }
      _validateCapabilityDescription(phase, '$path ownership phase');
    }
    const expectedPhases = {
      'session_active':
          'capture_session|session|idle,preparing,previewing,ready,recording,'
          'requesting_permission|native_module|null',
      'session_tombstone':
          'capture_session|session|cancelled,completed,failed|module_registry|300',
      'media_preview': 'captured_media|media|preview|native_module|600',
      'media_consumer_lease':
          'captured_media|media|leased|consumer_logical_lease|86400',
      'media_read_grace':
          'captured_media|media|expiry_grace,release_grace|native_module|60',
      'media_tombstone':
          'captured_media|media|discarded,expired,released|module_registry|300',
      'live_preview_render_scope':
          'live_preview_attachment|session|ready,recording|'
          'native_ui_owner_generation|null',
      'unconfirmed_preview_render_scope':
          'unconfirmed_preview_render_attachment|media|preview|'
          'native_ui_owner_generation|null',
      'live_render_surface_owner_scope':
          'live_platform_render_surface|session|ready,recording|'
          'native_consumer_surface_owner|null',
      'unconfirmed_render_surface_owner_scope':
          'unconfirmed_platform_render_surface|media|preview|'
          'native_consumer_surface_owner|null',
      'thumbnail_generation_job_scope':
          'thumbnail_generation_job|media|leased|native_module|null',
      'thumbnail_generation_buffer_scope':
          'thumbnail_generation_buffer|media|leased|native_module|null',
      'media_export_job_scope':
          'media_export_job|media|leased|native_module|null',
      'media_export_buffer_scope':
          'media_export_buffer|media|leased|native_module|null',
    };
    if (!_sameStringSet(
      phaseSignatures.keys.toSet(),
      expectedPhases.keys.toSet(),
    )) {
      errors.add('$path ownershipPhases ID 不完整');
    }
    for (final expected in expectedPhases.entries) {
      if (phaseSignatures[expected.key] != expected.value) {
        errors.add('$path ownership phase ${expected.key} 与 V4 Profile 不一致');
      }
    }

    final handles = _capabilityObjectList(
      policy['handles'],
      '$path resourcePolicy.handles',
    );
    const expectedHandles = {
      'session_handle_policy':
          'capture_session|session_handle|module_instance|true|'
          'cryptographically_secure_random|128|128|true|'
          'true|false|false|300|session_invalid',
      'media_handle_policy':
          'captured_media|media_handle|module_instance|true|'
          'cryptographically_secure_random|128|128|true|'
          'true|false|false|300|media_invalid',
    };
    final handleSignatures = <String, String>{};
    for (final handle in handles ?? const <Map<String, Object?>>[]) {
      _validateCapabilityExactKeys(handle, const {
        'id',
        'description',
        'resourceId',
        'fieldId',
        'scope',
        'moduleInstanceScoped',
        'generationStrategy',
        'minimumEntropyBits',
        'maxLength',
        'nonReusable',
        'strictRegistryLookup',
        'pathDerived',
        'pathConcatenationAllowed',
        'tombstoneTtlSeconds',
        'expiredFailureId',
      }, '$path handle policy');
      final id = handle['id'];
      if (id is String) {
        if (handleSignatures.containsKey(id)) {
          errors.add('$path handles 包含重复 id：$id');
        }
        handleSignatures[id] =
            '${handle['resourceId']}|${handle['fieldId']}|${handle['scope']}|'
            '${handle['moduleInstanceScoped']}|${handle['generationStrategy']}|'
            '${handle['minimumEntropyBits']}|'
            '${handle['maxLength']}|${handle['nonReusable']}|'
            '${handle['strictRegistryLookup']}|${handle['pathDerived']}|'
            '${handle['pathConcatenationAllowed']}|'
            '${handle['tombstoneTtlSeconds']}|${handle['expiredFailureId']}';
      }
      final fieldId = handle['fieldId'];
      final fieldSignature = fieldId is String ? fields[fieldId] : null;
      if (fieldSignature == null ||
          !fieldSignature.startsWith('opaque_id|true|false|') ||
          !fieldSignature.contains('|opaque_handle|')) {
        errors.add('$path handle policy 必须绑定 opaque_handle field');
      }
      if (!failures.contains(handle['expiredFailureId'])) {
        errors.add('$path handle policy 引用了未知 expiredFailureId');
      }
      _validateCapabilityDescription(handle, '$path handle policy');
    }
    for (final expected in expectedHandles.entries) {
      if (handleSignatures[expected.key] != expected.value) {
        errors.add(
          '$path handle ${expected.key} 安全属性与 V1-preserved semantics 不一致',
        );
      }
    }
    if (!_sameStringSet(
      handleSignatures.keys.toSet(),
      expectedHandles.keys.toSet(),
    )) {
      errors.add('$path 的 handle policies 必须精确匹配 V1-preserved semantics');
    }

    final leases = _capabilityObjectList(
      policy['leases'],
      '$path resourcePolicy.leases',
    );
    if (leases == null || leases.length != 1) {
      errors.add('$path 必须声明一个 confirmed_media_lease');
    } else {
      final lease = leases.single;
      _validateCapabilityExactKeys(lease, const {
        'id',
        'description',
        'resourceId',
        'stateMachineId',
        'activeStateId',
        'ttlSeconds',
        'newReadsAfterEnd',
        'activeReadGraceSeconds',
        'graceExpiryAction',
        'deleteAfterGrace',
      }, '$path lease policy');
      const expectedLease =
          'confirmed_media_lease|captured_media|media|leased|86400|deny|60|'
          'force_revoke_close_delete|true';
      final actualLease =
          '${lease['id']}|${lease['resourceId']}|${lease['stateMachineId']}|'
          '${lease['activeStateId']}|${lease['ttlSeconds']}|'
          '${lease['newReadsAfterEnd']}|${lease['activeReadGraceSeconds']}|'
          '${lease['graceExpiryAction']}|${lease['deleteAfterGrace']}';
      if (actualLease != expectedLease) {
        errors.add('$path confirmed_media_lease 必须使用 86400s TTL 与 60s grace');
      }
      _validateCapabilityDescription(lease, '$path lease policy');
    }

    final privacyIds = _capabilitySemanticEntryIds(
      policy['privacy'],
      '$path resourcePolicy.privacy',
    );
    _validateCapabilityAttachments(
      policy['attachments'],
      fields,
      operations,
      lifecycleRules,
      resourceIds,
      path,
    );
    _validateCapabilityRenderSurfaces(
      policy['renderSurfaces'],
      fields,
      resourceIds,
      operations,
      stateIds,
      failures,
      policy['attachments'],
      policy['ownershipPhases'],
      path,
    );
    _validateCapabilityBoundedCopies(
      policy['boundedCopies'],
      fields,
      operations,
      lifecycleRules,
      failures,
      resourceIds,
      privacyIds ?? const <String>{},
      path,
    );
    _validateCapabilityStreamingCopies(
      policy['streamingCopies'],
      fields,
      operations,
      lifecycleRules,
      failures,
      resourceIds,
      privacyIds ?? const <String>{},
      path,
    );

    final cleanup = _capabilityObjectList(
      policy['cleanup'],
      '$path resourcePolicy.cleanup',
    );
    final cleanupSignatures = <String, String>{};
    for (final rule in cleanup ?? const <Map<String, Object?>>[]) {
      _validateCapabilityExactKeys(rule, const {
        'id',
        'description',
        'triggerKind',
        'triggerId',
        'resourceId',
        'action',
        'order',
      }, '$path cleanup rule');
      final id = rule['id'];
      if (id is String) {
        if (cleanupSignatures.containsKey(id)) {
          errors.add('$path cleanup 包含重复 id：$id');
        }
        cleanupSignatures[id] =
            '${rule['triggerKind']}|${rule['triggerId']}|'
            '${rule['resourceId']}|${rule['action']}|${rule['order']}';
      }
      if (rule['triggerKind'] == 'operation' &&
          !operations.contains(rule['triggerId'])) {
        errors.add('$path cleanup 引用了未知 operation trigger');
      }
      if (rule['triggerKind'] == 'lifecycle' &&
          !lifecycleRules.contains(rule['triggerId'])) {
        errors.add('$path cleanup 引用了未知 lifecycle trigger');
      }
      if (!resourceIds.contains(rule['resourceId'])) {
        errors.add('$path cleanup 引用了未知 resource');
      }
      _validateCapabilityDescription(rule, '$path cleanup rule');
    }
    const expectedCleanup = {
      'retake_cleanup':
          'operation|retake|captured_media|invalidate_delete|before_state_transition',
      'cancel_cleanup':
          'lifecycle|session_cancelled|captured_media|invalidate_delete|before_state_transition',
      'failure_cleanup':
          'lifecycle|capability_failure|captured_media|invalidate_delete|before_terminal_transition',
      'preview_timeout_cleanup':
          'lifecycle|preview_timed_out|captured_media|invalidate_delete|before_terminal_transition',
      'release_cleanup':
          'operation|release_media|captured_media|deny_new_reads_start_grace|before_state_transition',
      'lease_expiry_cleanup':
          'lifecycle|lease_expired|captured_media|deny_new_reads_start_grace|before_state_transition',
      'release_read_grace_cleanup':
          'lifecycle|release_read_grace_elapsed|captured_media|'
          'force_revoke_close_delete|before_terminal_transition',
      'expiry_read_grace_cleanup':
          'lifecycle|expiry_read_grace_elapsed|captured_media|'
          'force_revoke_close_delete|before_terminal_transition',
      'restart_cleanup':
          'lifecycle|app_restarted|captured_media|invalidate_delete|'
          'before_registry_invalidation',
      'live_preview_explicit_detach':
          'operation|detach_live_preview|live_preview_attachment|'
          'invalidate_generation_stop_callbacks_detach|before_result_commit',
      'live_preview_photo_revoke':
          'operation|take_photo|live_preview_attachment|'
          'invalidate_generation_stop_callbacks_detach|before_state_transition',
      'live_preview_stop_revoke':
          'operation|stop_recording|live_preview_attachment|'
          'invalidate_generation_stop_callbacks_detach|before_state_transition',
      'live_preview_duration_revoke':
          'lifecycle|video_duration_reached|live_preview_attachment|'
          'invalidate_generation_stop_callbacks_detach|before_state_transition',
      'live_preview_rotation_revoke':
          'lifecycle|display_rotation_changed|live_preview_attachment|'
          'invalidate_generation_stop_callbacks_detach|before_owner_replacement',
      'live_preview_background_revoke':
          'lifecycle|app_backgrounded|live_preview_attachment|'
          'invalidate_generation_stop_callbacks_detach|before_state_cleanup',
      'live_preview_owner_destroy_revoke':
          'lifecycle|preview_owner_destroyed|live_preview_attachment|'
          'invalidate_generation_stop_callbacks_detach|before_owner_destroy',
      'live_preview_terminal_revoke':
          'lifecycle|session_terminal|live_preview_attachment|'
          'invalidate_generation_stop_callbacks_detach|before_terminal_transition',
      'live_preview_core_close_revoke':
          'lifecycle|core_closed|live_preview_attachment|'
          'invalidate_generation_stop_callbacks_detach|before_core_resource_close',
      'live_preview_restart_revoke':
          'lifecycle|app_restarted|live_preview_attachment|'
          'invalidate_generation_stop_callbacks_detach|before_registry_invalidation',
      'unconfirmed_preview_explicit_detach':
          'operation|detach_unconfirmed_preview_render|'
          'unconfirmed_preview_render_attachment|'
          'invalidate_generation_stop_callbacks_detach|before_result_commit',
      'unconfirmed_preview_retake_revoke':
          'operation|retake|unconfirmed_preview_render_attachment|'
          'invalidate_generation_stop_callbacks_detach|before_media_cleanup',
      'unconfirmed_preview_confirm_revoke':
          'operation|confirm|unconfirmed_preview_render_attachment|'
          'invalidate_generation_stop_callbacks_detach|before_media_transfer',
      'unconfirmed_preview_cancel_revoke':
          'lifecycle|session_cancelled|unconfirmed_preview_render_attachment|'
          'invalidate_generation_stop_callbacks_detach|before_media_cleanup',
      'unconfirmed_preview_failure_revoke':
          'lifecycle|capability_failure|unconfirmed_preview_render_attachment|'
          'invalidate_generation_stop_callbacks_detach|before_media_cleanup',
      'unconfirmed_preview_timeout_revoke':
          'lifecycle|preview_timed_out|unconfirmed_preview_render_attachment|'
          'invalidate_generation_stop_callbacks_detach|before_media_cleanup',
      'unconfirmed_preview_rotation_revoke':
          'lifecycle|display_rotation_changed|'
          'unconfirmed_preview_render_attachment|'
          'invalidate_generation_stop_callbacks_detach|before_owner_replacement',
      'unconfirmed_preview_background_revoke':
          'lifecycle|app_backgrounded|unconfirmed_preview_render_attachment|'
          'invalidate_generation_stop_callbacks_detach|before_state_cleanup',
      'unconfirmed_preview_owner_destroy_revoke':
          'lifecycle|preview_owner_destroyed|'
          'unconfirmed_preview_render_attachment|'
          'invalidate_generation_stop_callbacks_detach|before_owner_destroy',
      'unconfirmed_preview_core_close_revoke':
          'lifecycle|core_closed|unconfirmed_preview_render_attachment|'
          'invalidate_generation_stop_callbacks_detach|before_core_resource_close',
      'unconfirmed_preview_restart_revoke':
          'lifecycle|app_restarted|unconfirmed_preview_render_attachment|'
          'invalidate_generation_stop_callbacks_detach|before_registry_invalidation',
      'thumbnail_release_cleanup':
          'operation|release_media|thumbnail_generation_job|'
          'run_thumbnail_generation_cleanup_sequence|'
          'after_atomic_winner_before_outcome_delivery',
      'thumbnail_expiry_cleanup':
          'lifecycle|lease_expired|thumbnail_generation_job|'
          'run_thumbnail_generation_cleanup_sequence|'
          'after_atomic_winner_before_outcome_delivery',
      'thumbnail_cancel_cleanup':
          'lifecycle|thumbnail_read_cancelled|thumbnail_generation_job|'
          'run_thumbnail_generation_cleanup_sequence|'
          'after_atomic_winner_before_outcome_delivery',
      'thumbnail_failure_cleanup':
          'lifecycle|thumbnail_generation_aborted|thumbnail_generation_job|'
          'run_thumbnail_generation_cleanup_sequence|'
          'after_atomic_winner_before_outcome_delivery',
      'thumbnail_restart_cleanup':
          'lifecycle|app_restarted|thumbnail_generation_job|'
          'run_thumbnail_generation_cleanup_sequence|'
          'after_atomic_winner_before_outcome_delivery',
      'thumbnail_success_finalization':
          'lifecycle|thumbnail_result_committed|thumbnail_generation_job|'
          'run_thumbnail_success_finalization_sequence|'
          'after_atomic_transfer_before_result_delivery',
      'media_export_release_cleanup':
          'operation|release_media|media_export_job|'
          'run_media_export_failure_cleanup_sequence|'
          'after_atomic_winner_before_outcome_delivery',
      'media_export_expiry_cleanup':
          'lifecycle|lease_expired|media_export_job|'
          'run_media_export_failure_cleanup_sequence|'
          'after_atomic_winner_before_outcome_delivery',
      'media_export_cancel_cleanup':
          'lifecycle|media_export_cancel_requested|media_export_job|'
          'run_media_export_failure_cleanup_sequence|'
          'after_atomic_winner_before_outcome_delivery',
      'media_export_timeout_cleanup':
          'lifecycle|media_export_deadline_elapsed|media_export_job|'
          'run_media_export_failure_cleanup_sequence|'
          'after_atomic_winner_before_outcome_delivery',
      'media_export_failure_cleanup':
          'lifecycle|media_export_aborted|media_export_job|'
          'run_media_export_failure_cleanup_sequence|'
          'after_atomic_winner_before_outcome_delivery',
      'media_export_core_close_cleanup':
          'lifecycle|core_closed|media_export_job|'
          'run_media_export_failure_cleanup_sequence|'
          'after_atomic_winner_before_outcome_delivery',
      'media_export_success_finalization':
          'lifecycle|media_export_committed|media_export_job|'
          'run_media_export_success_finalization_sequence|'
          'after_atomic_winner_before_result_delivery',
    };
    if (!_sameStringSet(
      cleanupSignatures.keys.toSet(),
      expectedCleanup.keys.toSet(),
    )) {
      errors.add('$path 的 cleanup rules 不完整');
    }
    for (final expected in expectedCleanup.entries) {
      if (cleanupSignatures[expected.key] != expected.value) {
        errors.add('$path cleanup ${expected.key} 与 V2 Profile 不一致');
      }
    }

    const expectedPrivacy = {
      'strip_location_metadata',
      'minimize_embedded_metadata',
      'redact_logs',
      'no_arbitrary_paths',
      'strip_thumbnail_exif',
      'strip_thumbnail_source_filename',
      'sanitize_thumbnail_encoding',
      'strip_non_display_thumbnail_metadata',
      'no_sensitive_thumbnail_cache_key',
      'no_thumbnail_source_export',
      'native_render_surface_not_data_payload',
      'no_render_surface_cross_runtime_projection',
      'render_internals_module_private',
      'render_surface_structured_logs_only',
      'media_export_sink_native_only',
      'media_export_no_storage_identity',
      'media_export_redacted_diagnostics',
    };
    if (privacyIds != null && !_sameStringSet(privacyIds, expectedPrivacy)) {
      errors.add('$path 的 resource privacy 策略不完整');
    }
  }

  void _validateCapabilityAttachments(
    Object? value,
    Map<String, String> fields,
    Set<String> operations,
    Set<String> lifecycleRules,
    Set<String> resourceIds,
    String path,
  ) {
    final attachments = _capabilityObjectList(
      value,
      '$path resourcePolicy.attachments',
    );
    final signatures = <String, String>{};
    final seenAttachmentPolicyIds = <String>{};
    const expected = <String, String>{
      'live_preview_attachment_policy':
          'live_preview_attachment|attach_live_preview,detach_live_preview|'
          'session|ready,recording|'
          'app_backgrounded,app_restarted,core_closed,'
          'display_rotation_changed,preview_owner_destroyed,session_terminal,'
          'stop_recording,'
          'take_photo,video_duration_reached|'
          'invalidate_generation_stop_callbacks_detach_before_state_cleanup',
      'unconfirmed_preview_render_attachment_policy':
          'unconfirmed_preview_render_attachment|'
          'attach_unconfirmed_preview_render,detach_unconfirmed_preview_render|'
          'media|preview|app_backgrounded,app_restarted,capability_failure,'
          'confirm,core_closed,display_rotation_changed,preview_owner_destroyed,'
          'preview_timed_out,retake,session_cancelled|'
          'invalidate_generation_stop_callbacks_detach_before_media_cleanup_or_transfer',
    };
    for (final attachment in attachments ?? const <Map<String, Object?>>[]) {
      _validateCapabilityExactKeys(attachment, const {
        'id',
        'description',
        'resourceId',
        'operationIds',
        'targetFieldId',
        'ownerGenerationFieldId',
        'stateMachineId',
        'allowedStateIds',
        'consumerScope',
        'maxConcurrentAttachments',
        'generationHighWatermark',
        'generationLinearization',
        'highWatermarkRetention',
        'retiredGenerationPolicy',
        'freshGenerationPolicy',
        'sameGenerationSameTarget',
        'sameGenerationDifferentTarget',
        'sameGenerationDifferentTargetFailureId',
        'staleAttachFailureId',
        'staleAttachEffect',
        'staleDetachBehavior',
        'mismatchedDetachBehavior',
        'detachMatchPolicy',
        'currentBindingIdentity',
        'replacementSequenceIds',
        'revokeTriggerIds',
        'callbackThread',
        'callbackValidation',
        'cleanupOrder',
        'resumePolicy',
        'forbiddenRepresentationIds',
      }, '$path attachment policy');
      final id = attachment['id'];
      if (id is! String) {
        errors.add('$path attachment policy 必须声明字符串 id');
        continue;
      }
      if (!seenAttachmentPolicyIds.add(id)) {
        errors.add('$path attachment policy 包含重复 id：$id');
        continue;
      }
      final operationIds = _capabilityStringSet(
        attachment['operationIds'],
        '$path attachment.operationIds',
      );
      final allowedStates = _capabilityStringSet(
        attachment['allowedStateIds'],
        '$path attachment.allowedStateIds',
      );
      final revokeTriggers = _capabilityStringSet(
        attachment['revokeTriggerIds'],
        '$path attachment.revokeTriggerIds',
      );
      final forbidden = _capabilityStringSet(
        attachment['forbiddenRepresentationIds'],
        '$path attachment.forbiddenRepresentationIds',
      );
      const replacementSequence = <String>[
        'compare_and_advance_high_watermark',
        'revoke_old_callbacks',
        'detach_old_target',
        'attach_new_target',
        'commit_result',
      ];
      final replacement = attachment['replacementSequenceIds'];
      final replacementMatches =
          replacement is List<Object?> &&
          replacement.length == replacementSequence.length &&
          List.generate(
            replacement.length,
            (index) => index,
          ).every((index) => replacement[index] == replacementSequence[index]);
      for (final operationId in operationIds ?? const <String>{}) {
        if (!operations.contains(operationId)) {
          errors.add('$path attachment 引用了未知 operation：$operationId');
        }
      }
      for (final trigger in revokeTriggers ?? const <String>{}) {
        if (!operations.contains(trigger) &&
            !lifecycleRules.contains(trigger)) {
          errors.add('$path attachment 引用了未知 revoke trigger：$trigger');
        }
      }
      if (!resourceIds.contains(attachment['resourceId']) ||
          attachment['targetFieldId'] != 'render_target_adapter' ||
          attachment['ownerGenerationFieldId'] != 'owner_generation' ||
          !(fields['render_target_adapter'] ?? '').startsWith(
            'callback_resource|true|false|',
          ) ||
          !(fields['owner_generation'] ?? '').startsWith(
            'integer|true|false|',
          )) {
        errors.add(
          '$path attachment 必须绑定受约束的 RenderTarget Adapter 与 owner generation',
        );
      }
      const expectedForbidden = {
        'media_bytes',
        'path',
        'uri',
        'file_descriptor',
        'capture_session_object',
        'ui_object',
        'platform_sdk_type',
      };
      if (attachment['consumerScope'] != 'native_consumer_only' ||
          attachment['maxConcurrentAttachments'] != 1 ||
          attachment['generationHighWatermark'] !=
              'per_scope_monotonic_high_watermark' ||
          attachment['generationLinearization'] !=
              'compare_and_advance_before_binding_mutation' ||
          attachment['highWatermarkRetention'] !=
              'until_scope_terminal_or_registry_invalidation' ||
          attachment['retiredGenerationPolicy'] !=
              'never_accept_below_high_watermark_or_detached_at_high_watermark' ||
          attachment['freshGenerationPolicy'] !=
              'strictly_greater_than_high_watermark' ||
          attachment['sameGenerationSameTarget'] !=
              'idempotent_only_while_current_binding_matches' ||
          attachment['sameGenerationDifferentTarget'] !=
              'reject_without_binding_change' ||
          attachment['sameGenerationDifferentTargetFailureId'] !=
              'attachment_target_conflict' ||
          attachment['staleAttachFailureId'] !=
              'attachment_generation_retired' ||
          attachment['staleAttachEffect'] !=
              'reject_without_revoke_detach_callback_or_binding_change' ||
          attachment['staleDetachBehavior'] !=
              'no_op_preserve_current_binding' ||
          attachment['mismatchedDetachBehavior'] !=
              'no_op_preserve_current_binding' ||
          attachment['detachMatchPolicy'] !=
              'require_owner_generation_and_adapter_instance_identity' ||
          attachment['currentBindingIdentity'] !=
              'owner_generation_and_adapter_instance_identity' ||
          !replacementMatches ||
          attachment['callbackThread'] != 'owner_ui_thread' ||
          attachment['callbackValidation'] !=
              'active_scope_and_owner_generation_required' ||
          attachment['resumePolicy'] !=
              'explicit_attach_with_new_owner_generation' ||
          forbidden == null ||
          !_sameStringSet(forbidden, expectedForbidden)) {
        errors.add(
          '$path attachment 缺少 native-only、generation high-watermark、generation+adapter detach match、有序 replacement、stale no-op、thread 或禁止暴露语义',
        );
      }
      if (operationIds != null &&
          allowedStates != null &&
          revokeTriggers != null) {
        final sortedOperations = operationIds.toList()..sort();
        final sortedStates = allowedStates.toList()..sort();
        final sortedTriggers = revokeTriggers.toList()..sort();
        signatures[id] =
            '${attachment['resourceId']}|${sortedOperations.join(',')}|'
            '${attachment['stateMachineId']}|${sortedStates.join(',')}|'
            '${sortedTriggers.join(',')}|${attachment['cleanupOrder']}';
      }
      _validateCapabilityDescription(attachment, '$path attachment policy');
    }
    if (!_sameStringSet(signatures.keys.toSet(), expected.keys.toSet()) ||
        expected.entries.any((entry) => signatures[entry.key] != entry.value)) {
      errors.add('$path 的 Render attachment policies 与 V2 Profile 不一致');
    }
  }
}
