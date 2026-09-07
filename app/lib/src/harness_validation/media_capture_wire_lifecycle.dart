part of '../harness_validator.dart';

/// Media Capture Wire lifecycle ownership and cleanup policies.
extension _HarnessMediaCaptureWireLifecycle on _HarnessChecker {
  void _validateWireLifecycle(
    Object? value,
    Map<String, Object?> capability,
    Map<String, Map<String, Object?>> methods,
    String path,
  ) {
    final lifecycle = _capabilityObject(value, '$path lifecycle');
    if (lifecycle == null) {
      return;
    }
    final operations = _wireObjectsById(
      capability['operation'],
      'id',
      '$path Capability operations',
    );
    final failures = _wireObjectsById(
      capability['failure'],
      'id',
      '$path Capability failures',
    );
    final lifecycleContract = _capabilityObject(
      capability['lifecycle'],
      '$path Capability lifecycle',
    );
    final lifecycleRuleIds = _capabilitySemanticEntryIds(
      lifecycleContract?['rules'],
      '$path Capability lifecycle.rules',
    );
    if (!operations.containsKey('release_media') ||
        failures['system_interrupted']?['terminal'] != true ||
        lifecycleRuleIds?.contains('capability_failure') != true) {
      errors.add('$path 生命周期清理依赖的 Capability 语义不存在');
    }
    final hasTransferExport = operations.containsKey(
      'copy_confirmed_media_to_sink',
    );
    _validateCapabilityExactKeys(lifecycle, const {
      'requestEnvelope',
      'resultEnvelope',
      'eventListenEnvelope',
      'eventEnvelope',
      'failureEnvelope',
      'requestIdPolicy',
      'duplicateRequests',
      'methodCompletion',
      'callbackThread',
      'sessionFailedEventCorrelation',
      'listenerPolicy',
      'boundaries',
      'linearizationPolicy',
      'resourceAdoptionPolicies',
      'resultCompletionPolicies',
      'lateResultPolicies',
      'lateCallbackBehavior',
      'eventEncodingFailureBehavior',
      'cancelBehavior',
    }, '$path lifecycle');
    for (final entry in const {
      'requestEnvelope': {'wireVersion', 'requestId', 'payload'},
      'resultEnvelope': {'wireVersion', 'requestId', 'resultType', 'payload'},
      'eventListenEnvelope': {'wireVersion'},
      'eventEnvelope': {'wireVersion', 'eventType', 'payload'},
      'failureEnvelope': {'wireVersion', 'failureType', 'payload'},
    }.entries) {
      final envelope = _capabilityObject(
        lifecycle[entry.key],
        '$path lifecycle.${entry.key}',
      );
      if (envelope == null) {
        continue;
      }
      _validateCapabilityExactKeys(envelope, const {
        'requiredKeys',
        'unknownFieldPolicy',
      }, '$path lifecycle.${entry.key}');
      final requiredKeys =
          _capabilityStringSet(
            envelope['requiredKeys'],
            '$path lifecycle.${entry.key}.requiredKeys',
          ) ??
          <String>{};
      if (!_sameStringSet(requiredKeys, entry.value) ||
          envelope['unknownFieldPolicy'] != 'reject') {
        errors.add('$path lifecycle.${entry.key} 必须固定且拒绝未知字段');
      }
    }
    final requestId = _capabilityObject(
      lifecycle['requestIdPolicy'],
      '$path lifecycle.requestIdPolicy',
    );
    if (requestId != null) {
      _validateCapabilityExactKeys(requestId, const {
        'wireType',
        'minLength',
        'maxLength',
        'pattern',
        'format',
        'logging',
      }, '$path lifecycle.requestIdPolicy');
      if (requestId['wireType'] != 'string' ||
          requestId['minLength'] != 1 ||
          requestId['maxLength'] != 128 ||
          requestId['pattern'] != r'^[A-Za-z0-9_-]{1,128}$' ||
          requestId['format'] != 'ascii_token' ||
          requestId['logging'] != 'redact') {
        errors.add('$path requestId 必须有界且不可记录');
      }
    }
    final duplicate = _capabilityObject(
      lifecycle['duplicateRequests'],
      '$path lifecycle.duplicateRequests',
    );
    if (duplicate != null) {
      _validateCapabilityExactKeys(duplicate, const {
        'key',
        'scope',
        'pending',
        'maxPendingRequests',
        'completedTombstoneSeconds',
        'completed',
        'maxCompletedRequestTombstones',
        'completionSlotReservation',
        'overflow',
        'pendingEviction',
        'completedEvictionBeforeTtl',
        'extendsCapabilityLifetime',
      }, '$path lifecycle.duplicateRequests');
      if (duplicate['key'] != 'requestId' ||
          duplicate['scope'] != 'engine_attachment' ||
          duplicate['pending'] != 'reject_duplicate_request' ||
          duplicate['maxPendingRequests'] != 32 ||
          duplicate['completedTombstoneSeconds'] != 300 ||
          duplicate['completed'] != 'reject_duplicate_request' ||
          duplicate['maxCompletedRequestTombstones'] != 4096 ||
          duplicate['completionSlotReservation'] !=
              'reserve_before_invoking_capability' ||
          duplicate['overflow'] !=
              'reject_bridge_overloaded_without_invoking_capability' ||
          duplicate['pendingEviction'] != 'forbidden' ||
          duplicate['completedEvictionBeforeTtl'] != 'forbidden' ||
          duplicate['extendsCapabilityLifetime'] != false) {
        errors.add('$path duplicate request 策略必须有界且不得延长 Capability 生命周期');
      }
    }
    final listener = _capabilityObject(
      lifecycle['listenerPolicy'],
      '$path lifecycle.listenerPolicy',
    );
    if (listener != null) {
      const expectedListener = {
        'maxActiveSinks': 1,
        'secondListen': 'reject_new_listener_keep_existing_sink',
        'secondListenErrorCode': 'listener_already_active',
        'cancel': 'remove_current_sink',
        'relisten': 'allow_after_cancel_or_terminal_error',
        'generation': 'monotonic_per_successful_listen',
        'lateEvent': 'drop_generation_mismatch',
      };
      _validateCapabilityExactKeys(
        listener,
        expectedListener.keys.toSet(),
        '$path lifecycle.listenerPolicy',
      );
      for (final entry in expectedListener.entries) {
        if (listener[entry.key] != entry.value) {
          errors.add('$path listenerPolicy.${entry.key} 不一致');
        }
      }
    }
    final boundaries = _wireObjectsById(
      lifecycle['boundaries'],
      'id',
      '$path lifecycle.boundaries',
    );
    final expectedBoundaryActions = {
      'engine_detach': {
        '1|attachment_generation|close_generation_reject_new_calls',
        '2|ui_owner_generation|close_generation_reject_new_calls',
        '3|active_presentation_flow|revoke_render_scopes_and_dismiss',
        '4|active_sessions|capability_failure_system_interrupted',
        '5|unconfirmed_previews|detach_revoke_and_cleanup',
        '6|pending_presentation_leases|release_before_drop',
        '7|confirmed_media_leases|release_attachment_leases',
        if (hasTransferExport)
          '8|inflight_transfer_exports|cancel_sink_delete_partial_file_release_capacity',
        if (hasTransferExport)
          '9|active_transfer_exports|delete_registered_transfer_files',
        '${hasTransferExport ? 10 : 8}|event_sink|cancel',
        '${hasTransferExport ? 11 : 9}|active_presentation_slot|release_after_cleanup_if_owned',
        '${hasTransferExport ? 12 : 10}|pending_requests|complete_bridge_unavailable_if_unsettled',
        '${hasTransferExport ? 13 : 11}|late_callbacks|cleanup_resource_before_drop',
        '${hasTransferExport ? 14 : 12}|new_attachment|start_generation_no_inheritance',
      },
      'ui_owner_destroy': {
        '1|ui_owner_generation|close_generation_reject_new_calls',
        '2|active_presentation_flow|revoke_render_scopes_and_dismiss',
        '3|active_sessions|capability_failure_system_interrupted',
        '4|unconfirmed_previews|detach_revoke_and_cleanup',
        '5|pending_presentation_leases|release_before_drop',
        '6|confirmed_media_leases|retain_engine_attachment_leases',
        if (hasTransferExport)
          '7|inflight_transfer_exports|retain_engine_attachment_exports',
        if (hasTransferExport)
          '8|active_transfer_exports|retain_engine_attachment_exports',
        '${hasTransferExport ? 9 : 7}|event_sink|retain_for_engine_attachment',
        '${hasTransferExport ? 10 : 8}|active_presentation_slot|release_after_cleanup_if_owned',
        '${hasTransferExport ? 11 : 9}|pending_requests|complete_bridge_unavailable_if_unsettled',
        '${hasTransferExport ? 12 : 10}|late_callbacks|cleanup_resource_before_drop',
        '${hasTransferExport ? 13 : 11}|new_ui_owner|start_generation_no_session_inheritance',
      },
    };
    if (!_sameStringSet(
      boundaries.keys.toSet(),
      expectedBoundaryActions.keys.toSet(),
    )) {
      errors.add('$path lifecycle 必须精确声明 Engine/UI owner 两类 boundary');
    }
    for (final boundary in boundaries.entries) {
      final label = '$path lifecycle boundary ${boundary.key}';
      _validateCapabilityExactKeys(boundary.value, const {
        'id',
        'description',
        'coordinatorId',
        'actions',
      }, label);
      if (!_wireNonEmpty(boundary.value['description']) ||
          boundary.value['coordinatorId'] != 'bridge_lifecycle_coordinator') {
        errors.add('$label 必须声明 description 并共享生命周期 coordinator');
      }
      final actions = _capabilityObjectList(
        boundary.value['actions'],
        '$label actions',
      );
      final signatures = <String>{};
      final orders = <int>{};
      if (actions != null) {
        for (final action in actions) {
          _validateCapabilityExactKeys(action, const {
            'order',
            'resourceId',
            'actionId',
          }, '$label action');
          final order = action['order'];
          final resourceId = action['resourceId'];
          final actionId = action['actionId'];
          if (order is! int ||
              resourceId is! String ||
              actionId is! String ||
              !orders.add(order) ||
              !signatures.add('$order|$resourceId|$actionId')) {
            errors.add('$label action 必须有唯一顺序和稳定 resource/action ID');
          }
        }
      }
      final expectedActions = expectedBoundaryActions[boundary.key];
      if (expectedActions == null ||
          !_sameStringSet(signatures, expectedActions)) {
        errors.add('$label actions 与 Media Capture Wire V2 不一致');
      }
    }

    final linearization = _capabilityObject(
      lifecycle['linearizationPolicy'],
      '$path lifecycle.linearizationPolicy',
    );
    if (linearization != null) {
      _validateCapabilityExactKeys(linearization, const {
        'coordinatorId',
        'participants',
        'callbackWinOrderId',
        'callbackWinOrder',
        'boundaryWinOrder',
      }, '$path lifecycle.linearizationPolicy');
      final participants =
          _capabilityStringSet(
            linearization['participants'],
            '$path lifecycle.linearizationPolicy.participants',
          ) ??
          <String>{};
      const expectedParticipants = {
        'generation_open_check',
        'owner_generation_open_recheck',
        'presentation_slot_reservation',
        'presentation_cleanup',
        'presentation_lease_settlement',
        'presentation_slot_release',
        'resource_adoption',
        'non_resource_result_decision',
        'exactly_once_completion_decision',
        'boundary_close',
        'boundary_resource_scan',
        'late_result_cleanup',
      };
      const expectedCallbackOrder = [
        'generation_open_recheck',
        'presentation_cleanup_complete_if_owned',
        'resource_adoption_if_required',
        'presentation_lease_settlement_if_owned',
        'presentation_slot_release_if_owned',
        'exactly_once_success_completion',
      ];
      const expectedBoundaryOrder = [
        'boundary_close_generation',
        'boundary_revoke_and_cleanup_presentation_resources',
        'boundary_settle_undelivered_lease',
        'boundary_release_presentation_slot',
        'exactly_once_bridge_unavailable_completion',
        'boundary_scan_registered_resources',
        'late_result_cleanup_before_drop',
      ];
      _capabilityStringSet(
        linearization['callbackWinOrder'],
        '$path lifecycle.linearizationPolicy.callbackWinOrder',
      );
      _capabilityStringSet(
        linearization['boundaryWinOrder'],
        '$path lifecycle.linearizationPolicy.boundaryWinOrder',
      );
      if (linearization['coordinatorId'] != 'bridge_lifecycle_coordinator' ||
          linearization['callbackWinOrderId'] !=
              'presentation_callback_terminal_machine' ||
          !_sameStringSet(participants, expectedParticipants) ||
          !_wireJsonEquals(
            linearization['callbackWinOrder'],
            expectedCallbackOrder,
          ) ||
          !_wireJsonEquals(
            linearization['boundaryWinOrder'],
            expectedBoundaryOrder,
          )) {
        errors.add('$path lifecycle linearization 顺序不一致');
      }
    }

    final adoptions = _wireObjectsById(
      lifecycle['resourceAdoptionPolicies'],
      'id',
      '$path lifecycle.resourceAdoptionPolicies',
    );
    final expectedAdoptions =
        <String, ({String result, String resource, String action})>{
          'session_created_adoption': (
            result: 'session_created',
            resource: 'active_session',
            action: 'register_active_session_before_flutter_completion',
          ),
          'confirmed_media_adoption': (
            result: 'confirmed_media',
            resource: 'attachment_media_lease',
            action: 'register_attachment_lease_before_flutter_completion',
          ),
          'capture_flow_confirmed_adoption': (
            result: 'capture_flow_confirmed',
            resource: 'attachment_media_lease',
            action: 'register_attachment_lease_before_flutter_completion',
          ),
          if (hasTransferExport)
            'materialized_media_resource_adoption': (
              result: 'materialized_media_resource',
              resource: 'active_transfer_export',
              action: 'atomic_commit_register_export_before_flutter_completion',
            ),
        };
    if (!_sameStringSet(
      adoptions.keys.toSet(),
      expectedAdoptions.keys.toSet(),
    )) {
      errors.add('$path lifecycle resource adoption 集合不完整');
    }
    for (final entry in adoptions.entries) {
      final adoption = entry.value;
      final label = '$path resource adoption ${entry.key}';
      _validateCapabilityExactKeys(adoption, const {
        'id',
        'resultType',
        'resourceId',
        'adoptionActionId',
        'coordinatorId',
      }, label);
      final expected = expectedAdoptions[entry.key];
      if (expected == null ||
          adoption['resultType'] != expected.result ||
          adoption['resourceId'] != expected.resource ||
          adoption['adoptionActionId'] != expected.action ||
          adoption['coordinatorId'] != 'bridge_lifecycle_coordinator') {
        errors.add('$label 必须在 Flutter completion 前原子登记资源');
      }
    }

    final completionPolicies = _wireObjectsById(
      lifecycle['resultCompletionPolicies'],
      'resultType',
      '$path lifecycle.resultCompletionPolicies',
    );
    final adoptionByResult = {
      'session_created': 'session_created_adoption',
      'confirmed_media': 'confirmed_media_adoption',
      'capture_flow_confirmed': 'capture_flow_confirmed_adoption',
      if (hasTransferExport)
        'materialized_media_resource': 'materialized_media_resource_adoption',
    };
    final expectedCompletionResults = {
      'session_created',
      'control_applied',
      'recording_started',
      'media_preview',
      'retake_ready',
      'confirmed_media',
      'session_cancelled',
      'media_released',
      'media_thumbnail',
      'capture_flow_confirmed',
      'capture_flow_cancelled',
      if (hasTransferExport) 'materialized_media_resource',
      if (hasTransferExport) 'materialized_media_released',
    };
    if (!_sameStringSet(
      completionPolicies.keys.toSet(),
      expectedCompletionResults,
    )) {
      errors.add('$path resultCompletionPolicies 必须覆盖全部暴露结果');
    }
    for (final entry in completionPolicies.entries) {
      final policy = entry.value;
      final label = '$path result completion ${entry.key}';
      _validateCapabilityExactKeys(policy, const {
        'resultType',
        'coordinatorId',
        'resourceAdoptionPolicyId',
        'callbackWinOrderId',
        'callbackWinActionId',
        'boundaryWinActionId',
      }, label);
      final adoptionId = adoptionByResult[entry.key];
      final isCaptureFlow =
          entry.key == 'capture_flow_confirmed' ||
          entry.key == 'capture_flow_cancelled';
      final expectedCallback = isCaptureFlow
          ? 'run_presentation_callback_terminal_machine'
          : adoptionId == null
          ? 'complete_flutter_once_without_resource_adoption'
          : 'adopt_resource_then_complete_flutter';
      final expectedCallbackOrderId = isCaptureFlow
          ? 'presentation_callback_terminal_machine'
          : null;
      if (policy['coordinatorId'] != 'bridge_lifecycle_coordinator' ||
          policy['resourceAdoptionPolicyId'] != adoptionId ||
          (adoptionId != null && !adoptions.containsKey(adoptionId)) ||
          policy['callbackWinOrderId'] != expectedCallbackOrderId ||
          policy['callbackWinActionId'] != expectedCallback ||
          policy['boundaryWinActionId'] !=
              'cleanup_by_late_result_policy_then_drop_without_flutter_completion') {
        errors.add('$label 与 callback/boundary 原子顺序不一致');
      }
    }

    final presentationPolicy = _capabilityObject(
      methods['present_capture_flow']?['presentationPolicy'],
      '$path present_capture_flow.presentationPolicy',
    );
    final presentationSlotPolicy = _capabilityObject(
      presentationPolicy?['slotPolicy'],
      '$path present_capture_flow.presentationPolicy.slotPolicy',
    );
    final callbackWinOrderId = linearization?['callbackWinOrderId'];
    final confirmedFlowOrderId =
        completionPolicies['capture_flow_confirmed']?['callbackWinOrderId'];
    final cancelledFlowOrderId =
        completionPolicies['capture_flow_cancelled']?['callbackWinOrderId'];
    if (callbackWinOrderId != 'presentation_callback_terminal_machine' ||
        presentationSlotPolicy?['terminalMachineOrderId'] !=
            callbackWinOrderId ||
        confirmedFlowOrderId != callbackWinOrderId ||
        cancelledFlowOrderId != callbackWinOrderId) {
      errors.add(
        '$path presentation terminal、slot release 与 capture-flow completion 必须引用同一 callback machine order',
      );
    }

    final lateResults = _wireObjectsById(
      lifecycle['lateResultPolicies'],
      'resultType',
      '$path lifecycle.lateResultPolicies',
    );
    final expectedLateResults = <String, ({String resource, String action})>{
      'session_created': (
        resource: 'returned_session',
        action: 'capability_failure_system_interrupted_returned_session',
      ),
      'control_applied': (
        resource: 'request_session',
        action:
            'capability_failure_system_interrupted_request_session_if_active',
      ),
      'recording_started': (
        resource: 'request_session',
        action:
            'capability_failure_system_interrupted_request_session_if_active',
      ),
      'media_preview': (
        resource: 'request_session_and_preview',
        action:
            'capability_failure_system_interrupted_request_session_cleanup_preview',
      ),
      'retake_ready': (
        resource: 'request_session',
        action:
            'capability_failure_system_interrupted_request_session_if_active',
      ),
      'confirmed_media': (
        resource: 'returned_media_lease',
        action: 'release_media_returned_lease',
      ),
      'session_cancelled': (
        resource: 'no_live_resource',
        action: 'verify_terminal_then_drop',
      ),
      'media_released': (
        resource: 'no_live_resource',
        action: 'verify_terminal_then_drop',
      ),
      'media_thumbnail': (
        resource: 'returned_thumbnail_copy',
        action: 'wipe_thumbnail_copy_before_drop',
      ),
      'capture_flow_confirmed': (
        resource: 'returned_flow_lease_session_and_preview',
        action: 'release_lease_interrupt_session_cleanup_preview_then_drop',
      ),
      'capture_flow_cancelled': (
        resource: 'flow_session_and_preview',
        action: 'verify_cancel_cleanup_then_drop',
      ),
      if (hasTransferExport)
        'materialized_media_resource': (
          resource: 'returned_transfer_file',
          action: 'delete_transfer_file_before_drop',
        ),
      if (hasTransferExport)
        'materialized_media_released': (
          resource: 'no_live_resource',
          action: 'verify_transfer_tombstone_then_drop',
        ),
    };
    final capabilityResults =
        _wireObjectsById(
            capability['result'],
            'id',
            '$path Capability results',
          ).keys.toSet()
          ..removeAll(const {
            'scoped_media_read',
            'media_export_result',
            'render_attachment_attached',
            'render_attachment_detached',
          })
          ..addAll({
            'capture_flow_confirmed',
            'capture_flow_cancelled',
            if (hasTransferExport) 'materialized_media_resource',
            if (hasTransferExport) 'materialized_media_released',
          });
    if (!_sameStringSet(lateResults.keys.toSet(), capabilityResults) ||
        !_sameStringSet(
          lateResults.keys.toSet(),
          expectedLateResults.keys.toSet(),
        )) {
      errors.add('$path lateResultPolicies 必须覆盖全部暴露 Capability result');
    }
    for (final entry in lateResults.entries) {
      final policy = entry.value;
      final label = '$path late result ${entry.key}';
      _validateCapabilityExactKeys(policy, const {
        'resultType',
        'boundaryIds',
        'resourceId',
        'cleanupActionId',
        'cleanupBeforeDrop',
        'flutterCompletion',
      }, label);
      final boundaryIds =
          _capabilityStringSet(policy['boundaryIds'], '$label boundaryIds') ??
          <String>{};
      final expectedPolicy = expectedLateResults[entry.key];
      if (expectedPolicy == null ||
          !_sameStringSet(boundaryIds, const {
            'engine_detach',
            'ui_owner_destroy',
          }) ||
          policy['resourceId'] != expectedPolicy.resource ||
          policy['cleanupActionId'] != expectedPolicy.action ||
          policy['cleanupBeforeDrop'] != true ||
          policy['flutterCompletion'] !=
              'none_pending_already_bridge_unavailable') {
        errors.add('$label 必须先清理资源再丢弃，且不得二次完成 Flutter');
      }
    }
    const expected = {
      'methodCompletion': 'exactly_once',
      'callbackThread': 'platform_ui_thread',
      'sessionFailedEventCorrelation':
          'independent_session_terminal_notification_never_method_completion',
      'lateCallbackBehavior': 'cleanup_result_then_drop_generation_mismatch',
      'eventEncodingFailureBehavior':
          'terminate_sink_wire_encoding_failed_keep_capability_owned',
      'cancelBehavior': 'capability_result_not_platform_exception',
    };
    for (final entry in expected.entries) {
      if (lifecycle[entry.key] != entry.value) {
        errors.add('$path lifecycle.${entry.key} 与 V2 Wire 语义不一致');
      }
    }
  }
}
