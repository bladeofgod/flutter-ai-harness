part of '../harness_validator.dart';

/// Media Capture presentation, dismissal, and materialized media methods.
extension _HarnessMediaCapturePresentation on _HarnessChecker {
  void _validateMediaCaptureMaterializeMethod(
    Map<String, Object?> method,
    Map<String, Map<String, Object?>> operations,
    Map<String, Map<String, Object?>> payloads,
    Map<String, Map<String, Object?>> failureDelivery,
    Set<String> protocolErrors,
    String label,
  ) {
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
    final operation = operations['copy_confirmed_media_to_sink'];
    final capabilityFailures =
        _capabilityStringSet(
          failureDelivery['copy_confirmed_media_to_sink']?['directFailureIds'],
          '$label directFailureIds',
        ) ??
        <String>{};
    final actualErrors =
        _capabilityStringSet(method['errorCodes'], '$label errorCodes') ??
        <String>{};
    if (operation == null ||
        method['kind'] != 'direct_operation' ||
        method['capabilityOperationId'] != 'copy_confirmed_media_to_sink' ||
        method['channelId'] != 'commands' ||
        method['requestPayloadId'] !=
            'materialize_media_resource_request_payload' ||
        method['resultPayloadId'] != 'materialized_media_result_payload' ||
        method['resultType'] != 'materialized_media_resource' ||
        !payloads.containsKey('materialize_media_resource_request_payload') ||
        !payloads.containsKey('materialized_media_result_payload') ||
        !_sameStringSet(actualErrors, {
          ...capabilityFailures,
          ...protocolErrors,
          'transfer_store_overloaded',
          'transfer_store_unavailable',
        }) ||
        method['completion'] != 'exactly_once') {
      errors.add('$label 必须以 Adapter-owned sink 映射 Capability V4 export');
    }
    _validateWirePlatformSupport(method['platformSupport'], label);
  }

  void _validateMediaCaptureReleaseMaterializedMethod(
    Map<String, Object?> method,
    Map<String, Map<String, Object?>> payloads,
    Set<String> protocolErrors,
    String label,
  ) {
    _validateCapabilityExactKeys(method, const {
      'id',
      'kind',
      'channelId',
      'requestPayloadId',
      'resultPayloadId',
      'resultType',
      'errorCodes',
      'completion',
      'platformSupport',
    }, label);
    final actualErrors =
        _capabilityStringSet(method['errorCodes'], '$label errorCodes') ??
        <String>{};
    if (method['kind'] != 'adapter_operation' ||
        method['channelId'] != 'commands' ||
        method['requestPayloadId'] !=
            'release_materialized_media_request_payload' ||
        method['resultPayloadId'] !=
            'materialized_media_released_result_payload' ||
        method['resultType'] != 'materialized_media_released' ||
        !payloads.containsKey('release_materialized_media_request_payload') ||
        !payloads.containsKey('materialized_media_released_result_payload') ||
        !_sameStringSet(actualErrors, {
          ...protocolErrors,
          'materialized_media_invalid',
          'transfer_store_overloaded',
          'transfer_store_unavailable',
        }) ||
        method['completion'] != 'exactly_once') {
      errors.add('$label 必须是 Adapter transfer release，不能释放 source media');
    }
    _validateWirePlatformSupport(method['platformSupport'], label);
  }

  void _validateMediaCaptureDismissMethod(
    Map<String, Object?> method,
    Map<String, Map<String, Object?>> payloads,
    Set<String> protocolErrors,
    String label,
  ) {
    _validateCapabilityExactKeys(method, const {
      'id',
      'kind',
      'channelId',
      'requestPayloadId',
      'resultPayloadId',
      'resultType',
      'errorCodes',
      'completion',
      'platformSupport',
    }, label);
    final actualErrors =
        _capabilityStringSet(method['errorCodes'], '$label errorCodes') ??
        <String>{};
    final platformSupport = _capabilityObject(
      method['platformSupport'],
      '$label platformSupport',
    );
    if (method['kind'] != 'adapter_operation' ||
        method['channelId'] != 'commands' ||
        method['requestPayloadId'] != 'dismiss_capture_flow_request_payload' ||
        method['resultPayloadId'] != 'capture_flow_dismissed_result_payload' ||
        method['resultType'] != 'capture_flow_dismissed' ||
        !payloads.containsKey('dismiss_capture_flow_request_payload') ||
        !payloads.containsKey('capture_flow_dismissed_result_payload') ||
        !_sameStringSet(actualErrors, protocolErrors) ||
        method['completion'] != 'exactly_once' ||
        platformSupport?['android'] != 'supported' ||
        platformSupport?['ios'] != 'supported') {
      errors.add('$label 必须按 presentation requestId 精确关闭 Android/iOS flow');
    }
  }

  void _validateMediaCapturePresentationMethod(
    Map<String, Object?> method,
    Map<String, Map<String, Object?>> operations,
    Map<String, Map<String, Object?>> payloads,
    Set<String> protocolErrors,
    String label,
  ) {
    _validateCapabilityExactKeys(method, const {
      'id',
      'kind',
      'channelId',
      'capabilityOperationId',
      'requestPayloadId',
      'orchestratedCapabilityOperationIds',
      'nativeOnlyCapabilityOperationIds',
      'presentationPolicy',
      'terminalOutcomes',
      'errorCodes',
      'completion',
      'platformSupport',
    }, label);
    const orchestrated = {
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
    };
    const nativeOnly = {
      'attach_live_preview',
      'detach_live_preview',
      'attach_unconfirmed_preview_render',
      'detach_unconfirmed_preview_render',
    };
    final declaredOrchestrated =
        _capabilityStringSet(
          method['orchestratedCapabilityOperationIds'],
          '$label orchestratedCapabilityOperationIds',
        ) ??
        <String>{};
    final declaredNativeOnly =
        _capabilityStringSet(
          method['nativeOnlyCapabilityOperationIds'],
          '$label nativeOnlyCapabilityOperationIds',
        ) ??
        <String>{};
    if (method['kind'] != 'presentation' ||
        method['channelId'] != 'commands' ||
        method['capabilityOperationId'] != null ||
        method['requestPayloadId'] != 'start_session_request_payload' ||
        !payloads.containsKey('start_session_request_payload') ||
        operations.containsKey('present_capture_flow') ||
        !_sameStringSet(declaredOrchestrated, orchestrated) ||
        !_sameStringSet(declaredNativeOnly, nativeOnly) ||
        !operations.keys.toSet().containsAll({
          ...orchestrated,
          ...nativeOnly,
        }) ||
        method['completion'] != 'exactly_once') {
      errors.add('$label 必须是只编排既有 Capability operation 的 presentation');
    }

    final policy = _capabilityObject(
      method['presentationPolicy'],
      '$label presentationPolicy',
    );
    if (policy != null) {
      _validateCapabilityExactKeys(policy, const {
        'mode',
        'ownerScope',
        'ownerGeneration',
        'maxConcurrentPerOwner',
        'capabilityEventRouting',
        'slotPolicy',
        'presentOrder',
        'dismissOrder',
        'ownerLifecyclePolicies',
        'ownerDestroy',
        'engineDetach',
      }, '$label presentationPolicy');
      if (policy['mode'] != 'full_screen' ||
          policy['ownerScope'] != 'current_attached_ui_owner' ||
          policy['ownerGeneration'] != 'monotonic_per_attachment' ||
          policy['maxConcurrentPerOwner'] != 1 ||
          policy['capabilityEventRouting'] !=
              'consume_in_presentation_do_not_emit_to_flutter' ||
          !_wireJsonEquals(policy['presentOrder'], const [
            'validate_request',
            'reserve_completion',
            'capture_owner_generation',
            'coordinator_owner_generation_open_recheck',
            'coordinator_reserve_active_presentation_slot',
            'create_capability_session',
            'present_native_ui',
          ]) ||
          !_wireJsonEquals(policy['dismissOrder'], const [
            'revoke_native_render_scopes',
            'dismiss_native_ui',
            'cleanup_session_and_unconfirmed_media',
            'settle_confirmed_or_undelivered_lease',
            'release_active_presentation_slot',
            'complete_flutter_once',
          ]) ||
          policy['ownerDestroy'] !=
              'cleanup_session_preview_and_undelivered_lease_release_slot_then_bridge_unavailable' ||
          policy['engineDetach'] !=
              'cleanup_session_preview_and_leases_release_slot_then_bridge_unavailable') {
        errors.add(
          '$label presentation owner、present/dismiss 与 lifecycle 顺序不闭合',
        );
      }
      _validatePresentationSlotPolicy(
        policy['slotPolicy'],
        '$label presentationPolicy.slotPolicy',
      );
      _validateOwnerLifecyclePolicies(
        policy['ownerLifecyclePolicies'],
        '$label presentationPolicy.ownerLifecyclePolicies',
      );
    }

    final outcomes = _wireObjectsById(
      method['terminalOutcomes'],
      'id',
      '$label terminalOutcomes',
    );
    const expectedOutcomes = {
      'confirmed': (
        delivery: 'result',
        resultType: 'capture_flow_confirmed',
        payload: 'confirmed_media_result_payload',
        adoption: 'capture_flow_confirmed_adoption',
        cleanup:
            'cleanup_session_preview_settle_delivered_lease_release_slot_then_complete',
      ),
      'cancelled': (
        delivery: 'result',
        resultType: 'capture_flow_cancelled',
        payload: null,
        adoption: null,
        cleanup: 'cleanup_session_preview_no_lease_release_slot_then_complete',
      ),
      'failure': (
        delivery: 'error',
        resultType: null,
        payload: null,
        adoption: null,
        cleanup:
            'cleanup_session_preview_release_undelivered_lease_release_slot_then_complete',
      ),
    };
    if (!_sameStringSet(outcomes.keys.toSet(), expectedOutcomes.keys.toSet())) {
      errors.add('$label 必须声明 confirmed/cancelled/failure 三个互斥终态');
    }
    for (final entry in outcomes.entries) {
      _validateCapabilityExactKeys(entry.value, const {
        'id',
        'delivery',
        'resultType',
        'resultPayloadId',
        'resourceAdoptionPolicyId',
        'completionMachineOrderId',
        'cleanupPolicyId',
      }, '$label terminal ${entry.key}');
      final expected = expectedOutcomes[entry.key];
      if (expected == null ||
          entry.value['delivery'] != expected.delivery ||
          entry.value['resultType'] != expected.resultType ||
          entry.value['resultPayloadId'] != expected.payload ||
          entry.value['resourceAdoptionPolicyId'] != expected.adoption ||
          entry.value['completionMachineOrderId'] !=
              'presentation_callback_terminal_machine' ||
          entry.value['cleanupPolicyId'] != expected.cleanup ||
          (expected.payload != null &&
              !payloads.containsKey(expected.payload))) {
        errors.add('$label terminal ${entry.key} 的交付、adoption 或 cleanup 不一致');
      }
    }

    const flowCapabilityFailures = {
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
    };
    final declaredErrors =
        _capabilityStringSet(method['errorCodes'], '$label errorCodes') ??
        <String>{};
    if (!_sameStringSet(declaredErrors, {
      ...flowCapabilityFailures,
      ...protocolErrors,
      'presentation_conflict',
    })) {
      errors.add('$label failure 终态必须使用闭合的 Capability/Wire error 集合');
    }
    _validateWirePlatformSupport(method['platformSupport'], label);
  }

  void _validatePresentationSlotPolicy(Object? value, String label) {
    final policy = _capabilityObject(value, label);
    if (policy == null) {
      return;
    }
    _validateCapabilityExactKeys(policy, const {
      'coordinatorId',
      'scope',
      'capacity',
      'generationTransition',
      'terminalMachineOrderId',
      'reservationOrder',
      'conflictOutcome',
      'releaseTriggerIds',
      'releaseOrder',
    }, label);
    final releaseTriggers =
        _capabilityStringSet(
          policy['releaseTriggerIds'],
          '$label releaseTriggerIds',
        ) ??
        <String>{};
    if (policy['coordinatorId'] != 'bridge_lifecycle_coordinator' ||
        policy['scope'] != 'attached_ui_owner_identity' ||
        policy['capacity'] != 1 ||
        policy['generationTransition'] !=
            'preserve_owner_identity_slot_across_fresh_generation' ||
        policy['terminalMachineOrderId'] !=
            'presentation_callback_terminal_machine' ||
        !_wireJsonEquals(policy['reservationOrder'], const [
          'owner_generation_open_recheck',
          'reserve_active_presentation_slot',
          'create_capability_session',
        ]) ||
        policy['conflictOutcome'] !=
            'presentation_conflict_once_without_session' ||
        !_sameStringSet(releaseTriggers, const {
          'confirmed_terminal',
          'cancelled_terminal',
          'failure_terminal',
          'presentation_failed',
          'engine_detach',
          'ui_owner_destroy',
        }) ||
        !_wireJsonEquals(policy['releaseOrder'], const [
          'revoke_dismiss_cleanup_session_preview',
          'settle_confirmed_or_undelivered_lease',
          'release_active_presentation_slot',
          'complete_flutter_once',
        ])) {
      errors.add(
        '$label 必须按稳定 owner identity 原子 recheck/reserve，并在 cleanup 后、completion 前释放 slot',
      );
    }
  }

  void _validateOwnerLifecyclePolicies(Object? value, String label) {
    final policies = _wireObjectsById(value, 'id', label);
    const expected =
        <
          String,
          ({
            String triggerId,
            String ownerState,
            List<String> actions,
            String generationPolicy,
            String reattachPolicy,
            String? terminalOutcome,
          })
        >{
          'background_owner_alive': (
            triggerId: 'app_backgrounded',
            ownerState: 'alive',
            actions: [
              'revoke_render_scopes',
              'detach_render_targets',
              'suspend_presentation',
              'preserve_attached_owner_slot',
              'allocate_strictly_higher_generation_on_foreground',
              'explicit_reattach',
            ],
            generationPolicy: 'strictly_higher_than_retired_generation',
            reattachPolicy: 'explicit_after_foreground',
            terminalOutcome: null,
          ),
          'rotation_owner_alive': (
            triggerId: 'display_rotation_changed',
            ownerState: 'alive',
            actions: [
              'revoke_render_scopes',
              'detach_render_targets',
              'preserve_attached_owner_slot',
              'allocate_strictly_higher_generation_after_rotation',
              'explicit_reattach',
            ],
            generationPolicy: 'strictly_higher_than_retired_generation',
            reattachPolicy: 'explicit_after_rotation',
            terminalOutcome: null,
          ),
          'rotation_owner_destroyed': (
            triggerId: 'display_rotation_changed',
            ownerState: 'destroyed',
            actions: [
              'revoke_render_scopes',
              'dismiss_native_ui',
              'interrupt_session_cleanup_preview',
              'release_undelivered_lease',
              'release_active_presentation_slot',
              'complete_failure_once',
            ],
            generationPolicy: 'no_new_generation',
            reattachPolicy: 'forbidden',
            terminalOutcome: 'failure',
          ),
        };
    if (!_sameStringSet(policies.keys.toSet(), expected.keys.toSet())) {
      errors.add('$label 必须区分 background/rotation owner 存活与销毁路径');
    }
    for (final entry in policies.entries) {
      final policy = entry.value;
      _validateCapabilityExactKeys(policy, const {
        'id',
        'triggerId',
        'ownerState',
        'actions',
        'generationPolicy',
        'reattachPolicy',
        'terminalOutcome',
      }, '$label ${entry.key}');
      final expectedPolicy = expected[entry.key];
      if (expectedPolicy == null ||
          policy['triggerId'] != expectedPolicy.triggerId ||
          policy['ownerState'] != expectedPolicy.ownerState ||
          !_wireJsonEquals(policy['actions'], expectedPolicy.actions) ||
          policy['generationPolicy'] != expectedPolicy.generationPolicy ||
          policy['reattachPolicy'] != expectedPolicy.reattachPolicy ||
          policy['terminalOutcome'] != expectedPolicy.terminalOutcome) {
        errors.add(
          '$label ${entry.key} 必须先 revoke，并按 owner 存活状态使用 fresh generation 或 failure',
        );
      }
    }
  }
}
