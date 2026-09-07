part of '../harness_validator.dart';

/// Media Capture streaming export semantics and bounded resource use.
extension _HarnessMediaCaptureStreamingCopies on _HarnessChecker {
  void _validateCapabilityStreamingCopies(
    Object? value,
    Map<String, String> fields,
    Set<String> operations,
    Set<String> lifecycleRules,
    Set<String> failures,
    Set<String> resources,
    Set<String> privacyIds,
    String path,
  ) {
    final copies = _capabilityObjectList(
      value,
      '$path resourcePolicy.streamingCopies',
    );
    if (copies == null || copies.length != 1) {
      errors.add('$path 必须声明一个 confirmed_media_export_policy');
      return;
    }
    final copy = copies.single;
    _validateCapabilityExactKeys(copy, const {
      'id',
      'description',
      'operationId',
      'roleBindings',
      'preconditions',
      'sourceRepresentations',
      'bounds',
      'sinkProtocol',
      'execution',
      'terminalPolicy',
      'failureBehaviors',
      'successResultId',
      'successResultFieldIds',
      'sourceLeasePolicy',
      'privacyPolicyIds',
      'forbiddenRepresentationIds',
      'backendDetailsPolicy',
    }, '$path streaming copy policy');
    _validateCapabilityDescription(copy, '$path streaming copy policy');
    if (copy['id'] != 'confirmed_media_export_policy' ||
        copy['operationId'] != 'copy_confirmed_media_to_sink' ||
        !operations.contains(copy['operationId']) ||
        copy['successResultId'] != 'media_export_result') {
      errors.add('$path export policy 必须绑定 V4 operation/result');
    }

    List<String>? orderedIds(Object? raw, String label) {
      if (raw is! List<Object?> || raw.any((item) => item is! String)) {
        errors.add('$label 必须是字符串数组');
        return null;
      }
      final ids = raw.cast<String>();
      if (ids.toSet().length != ids.length) {
        errors.add('$label 不得重复');
      }
      for (final id in ids) {
        _validateStableCapabilityId(id, label);
      }
      return ids;
    }

    final roleBindings = _capabilityObjectList(
      copy['roleBindings'],
      '$path export roleBindings',
    );
    final roleSignatures = <String, String>{};
    for (final role in roleBindings ?? const <Map<String, Object?>>[]) {
      _validateCapabilityExactKeys(role, const {
        'roleId',
        'bindingKind',
        'bindingId',
      }, '$path export role binding');
      final roleId = role['roleId'];
      final bindingId = role['bindingId'];
      if (roleId is String && bindingId is String) {
        if (roleSignatures.containsKey(roleId)) {
          errors.add('$path export roleBindings 包含重复 roleId：$roleId');
        }
        roleSignatures[roleId] = '${role['bindingKind']}|$bindingId';
        if (role['bindingKind'] == 'field' && !fields.containsKey(bindingId)) {
          errors.add('$path export role $roleId 引用了未知 field');
        }
        if (role['bindingKind'] == 'resource' &&
            !resources.contains(bindingId)) {
          errors.add('$path export role $roleId 引用了未知 resource');
        }
      }
    }
    const expectedRoles = {
      'source_resource': 'resource|captured_media',
      'source_state': 'state_machine|media',
      'source_scope': 'field|media_handle',
      'source_type': 'field|media_type',
      'source_content_type': 'field|content_type',
      'source_declared_length': 'field|byte_length',
      'requested_max_length': 'field|media_export_max_length',
      'actual_length': 'field|byte_length',
      'sink_capability': 'field|media_copy_sink',
      'module_scope': 'scope|module_instance',
      'export_job': 'resource|media_export_job',
      'chunk_buffer': 'resource|media_export_buffer',
      'success_result': 'result|media_export_result',
    };
    if (roleSignatures.length != expectedRoles.length ||
        expectedRoles.entries.any(
          (entry) => roleSignatures[entry.key] != entry.value,
        )) {
      errors.add('$path export roleBindings 与 V4 source/sink/job/buffer 不一致');
    }
    if (!(fields['media_copy_sink'] ?? '').startsWith(
          'sink_capability|true|false|',
        ) ||
        !(fields['media_export_max_length'] ?? '').contains('|1|52428800|')) {
      errors.add('$path export request 必须使用 typed sink 与 50 MiB 结构化上限');
    }

    final preconditions = _capabilityObjectList(
      copy['preconditions'],
      '$path export preconditions',
    );
    final preconditionSignatures = <String>{};
    for (final condition in preconditions ?? const <Map<String, Object?>>[]) {
      _validateCapabilityExactKeys(condition, const {
        'roleId',
        'predicateId',
        'acceptedValueIds',
        'rejectedValueIds',
        'failureId',
      }, '$path export precondition');
      final accepted = _capabilityStringSet(
        condition['acceptedValueIds'],
        '$path export accepted values',
      );
      final rejected = _capabilityStringSet(
        condition['rejectedValueIds'],
        '$path export rejected values',
      );
      final acceptedSorted = (accepted ?? const <String>{}).toList()..sort();
      final rejectedSorted = (rejected ?? const <String>{}).toList()..sort();
      preconditionSignatures.add(
        '${condition['roleId']}|${condition['predicateId']}|'
        '${acceptedSorted.join(',')}|${rejectedSorted.join(',')}|'
        '${condition['failureId']}',
      );
    }
    const expectedPreconditions = {
      'source_state|current_state|leased|discarded,expired,expiry_grace,'
          'preview,release_grace,released|invalid_state',
      'source_type|closed_source_type|photo,video||invalid_state',
      'source_content_type|closed_source_content_type|image_jpeg,video_mp4||'
          'invalid_state',
    };
    if (!_sameStringSet(preconditionSignatures, expectedPreconditions)) {
      errors.add('$path export 必须只接受 active lease 与 JPEG/MP4 source');
    }

    final sourceRepresentations = _capabilityObjectList(
      copy['sourceRepresentations'],
      '$path export sourceRepresentations',
    );
    final sourceRepresentationSignatures = <String>{};
    for (final representation
        in sourceRepresentations ?? const <Map<String, Object?>>[]) {
      _validateCapabilityExactKeys(representation, const {
        'sourceValueId',
        'formatId',
        'contentType',
      }, '$path export source representation');
      final sourceValueId = representation['sourceValueId'];
      final formatId = representation['formatId'];
      final contentType = representation['contentType'];
      if (sourceValueId is String &&
          formatId is String &&
          contentType is String) {
        sourceRepresentationSignatures.add(
          '$sourceValueId|$formatId|$contentType',
        );
      }
    }
    if (!_sameStringSet(sourceRepresentationSignatures, const {
      'photo|image_jpeg|image/jpeg',
      'video|video_mp4|video/mp4',
    })) {
      errors.add('$path export source type/format/content type 映射必须精确闭合');
    }

    final bounds = _capabilityObjectList(copy['bounds'], '$path export bounds');
    final boundSignatures = <String, String>{};
    for (final bound in bounds ?? const <Map<String, Object?>>[]) {
      _validateCapabilityExactKeys(bound, const {
        'id',
        'roleId',
        'minimum',
        'maximum',
        'boundaryRoleId',
        'enforcement',
      }, '$path export bound');
      if (bound['id'] is String) {
        boundSignatures[bound['id'] as String] =
            '${bound['roleId']}|${bound['minimum']}|${bound['maximum']}|'
            '${bound['boundaryRoleId']}|${bound['enforcement']}';
      }
    }
    const expectedBounds = {
      'requested_export_length_bound':
          'requested_max_length|1|52428800|null|reject_before_reservation',
      'declared_source_length_bound':
          'source_declared_length|1|52428800|requested_max_length|'
          'verify_before_source_or_sink_open',
      'chunk_buffer_bound':
          'chunk_buffer|1|262144|null|verify_before_each_sink_write',
      'actual_export_length_bound':
          'actual_length|1|52428800|source_declared_length|'
          'verify_equal_before_sink_commit',
    };
    if (boundSignatures.length != expectedBounds.length ||
        expectedBounds.entries.any(
          (entry) => boundSignatures[entry.key] != entry.value,
        )) {
      errors.add('$path export 必须固定 50 MiB source 与 256 KiB chunk 边界');
    }

    final sink = _capabilityObject(
      copy['sinkProtocol'],
      '$path export sinkProtocol',
    );
    if (sink != null) {
      _validateCapabilityExactKeys(sink, const {
        'sinkRoleId',
        'consumerScope',
        'serializationPolicy',
        'registryStoragePolicy',
        'methods',
        'invocationOrderIds',
        'sequentialWrites',
        'terminalExclusivity',
        'cancellationAware',
        'cancellationConvergenceSeconds',
      }, '$path export sinkProtocol');
      if (sink['sinkRoleId'] != 'sink_capability' ||
          sink['consumerScope'] != 'native_consumer_call_only' ||
          sink['serializationPolicy'] != 'forbidden' ||
          sink['registryStoragePolicy'] != 'forbidden' ||
          sink['sequentialWrites'] != true ||
          sink['terminalExclusivity'] != 'commit_xor_abort' ||
          sink['cancellationAware'] != true ||
          sink['cancellationConvergenceSeconds'] != 5) {
        errors.add('$path export sink 必须是调用域 Native-only 且 5 秒内响应取消');
      }
      final methodSignatures = <String, String>{};
      for (final method
          in _capabilityObjectList(
                sink['methods'],
                '$path export sink methods',
              ) ??
              const <Map<String, Object?>>[]) {
        _validateCapabilityExactKeys(method, const {
          'id',
          'phase',
          'cardinality',
          'payloadRoleIds',
        }, '$path export sink method');
        final payloads = _capabilityStringSet(
          method['payloadRoleIds'],
          '$path export sink payload roles',
        );
        final sorted = (payloads ?? const <String>{}).toList()..sort();
        if (method['id'] is String) {
          methodSignatures[method['id'] as String] =
              '${method['phase']}|${method['cardinality']}|${sorted.join(',')}';
        }
      }
      const expectedMethods = {
        'begin_sink':
            'begin|exactly_once_before_first_write|source_content_type,'
            'source_declared_length,source_type',
        'write_sink_chunk':
            'write|zero_or_more_sequential_bounded_calls|chunk_buffer',
        'commit_sink': 'commit|exactly_once_on_success|actual_length',
        'abort_sink': 'abort|exactly_once_after_begin_on_non_success|',
      };
      if (methodSignatures.length != expectedMethods.length ||
          expectedMethods.entries.any(
            (entry) => methodSignatures[entry.key] != entry.value,
          )) {
        errors.add('$path export sink 必须闭合 begin/write/commit/abort 协议');
      }
      final order = orderedIds(
        sink['invocationOrderIds'],
        '$path export sink invocation order',
      );
      if (order?.join('|') !=
          'begin_sink|write_zero_or_more_chunks|commit_sink_or_abort_sink') {
        errors.add('$path export sink 调用顺序不正确');
      }
    }

    final execution = _capabilityObject(
      copy['execution'],
      '$path export execution',
    );
    if (execution != null) {
      _validateCapabilityExactKeys(execution, const {
        'reservationRoleIds',
        'beforeAccessRoleIds',
        'atomicReservation',
        'capacityPolicy',
        'concurrencyBounds',
        'workBudgets',
        'deadlineSeconds',
        'deadlineStartId',
        'cancellationPolicy',
        'lateResultPolicy',
        'lengthCheckIds',
        'fullBufferingPolicy',
        'overloadFailureId',
      }, '$path export execution');
      final reservations = _capabilityStringSet(
        execution['reservationRoleIds'],
        '$path export reservation roles',
      );
      final beforeAccess = _capabilityStringSet(
        execution['beforeAccessRoleIds'],
        '$path export before-access roles',
      );
      final lengthChecks = orderedIds(
        execution['lengthCheckIds'],
        '$path export length checks',
      );
      if (reservations == null ||
          !_sameStringSet(reservations, const {'export_job', 'chunk_buffer'}) ||
          beforeAccess == null ||
          !_sameStringSet(beforeAccess, const {
            'source_resource',
            'sink_capability',
          }) ||
          execution['atomicReservation'] != true ||
          execution['capacityPolicy'] !=
              'reject_without_sink_call_source_open_wait_or_existing_job_eviction' ||
          execution['deadlineSeconds'] != 120 ||
          execution['deadlineStartId'] != 'registry_reservation_committed' ||
          execution['cancellationPolicy'] !=
              'close_gate_cancel_task_and_sink_then_converge_within_sink_bound' ||
          execution['lateResultPolicy'] !=
              'drop_without_commit_abort_or_second_outcome' ||
          lengthChecks?.join('|') !=
              'declared_length_before_copy|cumulative_length_before_each_write|actual_equals_declared_before_commit' ||
          execution['fullBufferingPolicy'] !=
              'forbidden_stream_bounded_chunks_only' ||
          execution['overloadFailureId'] != 'media_export_overloaded') {
        errors.add('$path export 预留/deadline/取消/长度/流式策略不完整');
      }
      final concurrency = <String, int>{};
      for (final bound
          in _capabilityObjectList(
                execution['concurrencyBounds'],
                '$path export concurrencyBounds',
              ) ??
              const <Map<String, Object?>>[]) {
        _validateCapabilityExactKeys(bound, const {
          'scopeRoleId',
          'maximum',
        }, '$path export concurrency bound');
        if (bound['scopeRoleId'] is String && bound['maximum'] is int) {
          concurrency[bound['scopeRoleId'] as String] = bound['maximum'] as int;
        }
      }
      if (concurrency.length != 2 ||
          concurrency['source_scope'] != 1 ||
          concurrency['module_scope'] != 4) {
        errors.add('$path export 必须固定每媒体 1 job、每 Module 4 job');
      }
      final budgets = <String, String>{};
      for (final budget
          in _capabilityObjectList(
                execution['workBudgets'],
                '$path export workBudgets',
              ) ??
              const <Map<String, Object?>>[]) {
        _validateCapabilityExactKeys(budget, const {
          'id',
          'scopeRoleId',
          'unitId',
          'maximum',
          'enforcement',
        }, '$path export work budget');
        if (budget['id'] is String) {
          budgets[budget['id'] as String] =
              '${budget['scopeRoleId']}|${budget['unitId']}|'
              '${budget['maximum']}|${budget['enforcement']}';
        }
      }
      const expectedBudgets = {
        'export_job_buffer_budget':
            'export_job|byte|262144|reject_before_allocation_or_write',
        'export_module_buffer_budget':
            'module_scope|byte|1048576|reject_before_reservation',
      };
      if (budgets.length != expectedBudgets.length ||
          expectedBudgets.entries.any(
            (entry) => budgets[entry.key] != entry.value,
          )) {
        errors.add('$path export 必须固定 256 KiB job 与 1 MiB Module buffer 预算');
      }
    }

    final terminal = _capabilityObject(
      copy['terminalPolicy'],
      '$path export terminalPolicy',
    );
    if (terminal != null) {
      _validateCapabilityExactKeys(terminal, const {
        'linearizationPoint',
        'winnerPolicy',
        'outcomeDelivery',
        'successSinkActionId',
        'failureSinkActionId',
        'successSinkActionCardinality',
        'failureSinkActionCardinality',
        'terminalExclusivity',
        'failureCleanupSequenceIds',
        'successFinalizationSequenceIds',
      }, '$path export terminal policy');
      final failureSequence = orderedIds(
        terminal['failureCleanupSequenceIds'],
        '$path export failure cleanup sequence',
      );
      final successSequence = orderedIds(
        terminal['successFinalizationSequenceIds'],
        '$path export success finalization sequence',
      );
      if (terminal['linearizationPoint'] !=
              'media_export_terminal_outcome_commit' ||
          terminal['winnerPolicy'] != 'first_terminal_trigger_wins' ||
          terminal['outcomeDelivery'] != 'exactly_once' ||
          terminal['successSinkActionId'] != 'commit_sink' ||
          terminal['failureSinkActionId'] != 'abort_sink_if_begin_succeeded' ||
          terminal['successSinkActionCardinality'] != 'exactly_once' ||
          terminal['failureSinkActionCardinality'] !=
              'exactly_once_after_begin' ||
          terminal['terminalExclusivity'] != 'commit_xor_abort' ||
          failureSequence?.join('|') !=
              'close_callback_gate|cancel_export_task_and_sink|abort_sink_once_if_begun|close_source_access|wipe_export_buffer|release_export_buffer_reservation|unregister_export_job' ||
          successSequence?.join('|') !=
              'commit_sink_once|close_callback_gate|close_source_access|wipe_export_buffer|release_export_buffer_reservation|unregister_export_job') {
        errors.add('$path export 必须保证 commit/abort 唯一终态并最后释放 registry');
      }
    }

    final behaviorEntries = _capabilityObjectList(
      copy['failureBehaviors'],
      '$path export failureBehaviors',
    );
    final behaviorSignatures = <String, String>{};
    for (final behavior in behaviorEntries ?? const <Map<String, Object?>>[]) {
      _validateCapabilityExactKeys(behavior, const {
        'failureId',
        'recoverable',
        'terminal',
        'triggerIds',
        'raceWinnerId',
        'sinkActionId',
        'sourceLeaseEffect',
        'detailsPolicy',
      }, '$path export failure behavior');
      final failureId = behavior['failureId'];
      final triggerIds = _capabilityStringSet(
        behavior['triggerIds'],
        '$path export failure triggers',
      );
      final sortedTriggers = (triggerIds ?? const <String>{}).toList()..sort();
      if (failureId is String) {
        if (!failures.contains(failureId)) {
          errors.add('$path export failure behavior 引用了未知 Failure：$failureId');
        }
        behaviorSignatures[failureId] =
            '${behavior['recoverable']}|${behavior['terminal']}|'
            '${sortedTriggers.join(',')}|${behavior['raceWinnerId']}|'
            '${behavior['sinkActionId']}|${behavior['sourceLeaseEffect']}|'
            '${behavior['detailsPolicy']}';
      }
    }
    const expectedBehavior = {
      'media_export_conflict':
          'true|false|per_source_job_capacity_precheck|pre_access_rejection|'
          'not_invoked|active_lease_unchanged|empty_or_length_only_redacted',
      'media_export_overloaded':
          'true|false|module_capacity_precheck|pre_access_rejection|'
          'not_invoked|active_lease_unchanged|empty_or_length_only_redacted',
      'media_export_too_large':
          'true|false|actual_length_check,cumulative_length_check,'
          'declared_length_check|length_guard|abort_once_if_begin_succeeded|'
          'active_lease_unchanged|empty_or_length_only_redacted',
      'media_export_sink_rejected':
          'true|false|sink_begin_rejected,sink_commit_rejected|sink_rejection|'
          'abort_once_if_begin_succeeded|active_lease_unchanged|'
          'empty_or_length_only_redacted',
      'media_export_read_failed':
          'true|false|source_read_failed|source_failure|'
          'abort_once_if_begin_succeeded|active_lease_unchanged|'
          'empty_or_length_only_redacted',
      'media_export_write_failed':
          'true|false|sink_write_failed|sink_failure|'
          'abort_once_if_begin_succeeded|active_lease_unchanged|'
          'empty_or_length_only_redacted',
      'media_export_cancelled':
          'true|false|media_export_cancel_requested|caller_cancellation|'
          'abort_once_if_begin_succeeded|active_lease_unchanged|'
          'empty_or_length_only_redacted',
      'media_export_timed_out':
          'true|false|media_export_deadline_elapsed|deadline|'
          'abort_once_if_begin_succeeded|active_lease_unchanged|'
          'empty_or_length_only_redacted',
      'media_invalid':
          'false|false|strict_registry_lookup_failed|pre_access_rejection|'
          'not_invoked|no_active_lease|empty_or_length_only_redacted',
      'invalid_state':
          'true|false|active_lease_validation_failed,lease_expired,'
          'release_media|source_state_change|abort_once_if_begin_succeeded|'
          'winner_preserves_defined_source_state_transition|'
          'empty_or_length_only_redacted',
      'invalid_argument':
          'true|false|request_validation_failed|pre_access_rejection|'
          'not_invoked|active_lease_unchanged|empty_or_length_only_redacted',
      'system_interrupted':
          'true|true|core_closed|core_close|abort_once_if_begin_succeeded|'
          'core_close_invalidates_module_resources|'
          'empty_or_length_only_redacted',
    };
    if (behaviorSignatures.length != expectedBehavior.length ||
        expectedBehavior.entries.any(
          (entry) => behaviorSignatures[entry.key] != entry.value,
        )) {
      errors.add('$path export Failure taxonomy、race winner 或 sink abort 行为漂移');
    }

    final successFields = _capabilityStringSet(
      copy['successResultFieldIds'],
      '$path export success result fields',
    );
    final policyPrivacy = _capabilityStringSet(
      copy['privacyPolicyIds'],
      '$path export privacy policies',
    );
    final forbidden = _capabilityStringSet(
      copy['forbiddenRepresentationIds'],
      '$path export forbidden representations',
    );
    const expectedPolicyPrivacy = {
      'media_export_sink_native_only',
      'media_export_no_storage_identity',
      'media_export_redacted_diagnostics',
    };
    const expectedForbidden = {
      'path',
      'uri',
      'file_descriptor',
      'platform_sdk_type',
      'untyped_map',
      'raw_source_bytes_result',
      'full_source_memory_buffer',
    };
    if (successFields == null ||
        !_sameStringSet(successFields, const {
          'media_handle',
          'media_type',
          'content_type',
          'byte_length',
        }) ||
        copy['sourceLeasePolicy'] !=
            'caller_retains_active_lease_no_release_ttl_refresh_grace_or_tombstone_change' ||
        policyPrivacy == null ||
        !_sameStringSet(policyPrivacy, expectedPolicyPrivacy) ||
        !privacyIds.containsAll(expectedPolicyPrivacy) ||
        forbidden == null ||
        !_sameStringSet(forbidden, expectedForbidden) ||
        copy['backendDetailsPolicy'] !=
            'redact_sink_source_os_and_exception_details') {
      errors.add('$path export result/lease/privacy/representation 策略不完整');
    }

    for (final lifecycleId in const {
      'media_export_cancel_requested',
      'media_export_deadline_elapsed',
      'media_export_aborted',
      'media_export_committed',
      'core_closed',
      'lease_expired',
    }) {
      if (!lifecycleRules.contains(lifecycleId)) {
        errors.add('$path export 缺少 lifecycle rule：$lifecycleId');
      }
    }
  }
}
