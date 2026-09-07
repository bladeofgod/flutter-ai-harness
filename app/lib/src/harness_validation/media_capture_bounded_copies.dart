part of '../harness_validator.dart';

/// Media Capture bounded thumbnail copy ownership and race handling.
extension _HarnessMediaCaptureBoundedCopies on _HarnessChecker {
  void _validateCapabilityBoundedCopies(
    Object? value,
    Map<String, String> fields,
    Set<String> operations,
    Set<String> lifecycleRules,
    Set<String> failures,
    Set<String> resourceIds,
    Set<String> privacyIds,
    String path,
  ) {
    final copies = _capabilityObjectList(
      value,
      '$path resourcePolicy.boundedCopies',
    );
    if (copies == null || copies.length != 1) {
      errors.add('$path 必须精确声明一个 confirmed_media_thumbnail_policy');
      return;
    }
    final copy = copies.single;
    _validateCapabilityExactKeys(copy, const {
      'id',
      'description',
      'operationId',
      'roleBindings',
      'preconditions',
      'bounds',
      'transforms',
      'ownershipTransfer',
      'execution',
      'raceArbitration',
      'privacyPolicyIds',
      'forbiddenRepresentationIds',
      'backendDetailsPolicy',
    }, '$path bounded copy policy');
    final roleItems = _capabilityObjectList(
      copy['roleBindings'],
      '$path boundedCopy.roleBindings',
    );
    final roles = <String, String>{};
    for (final role in roleItems ?? const <Map<String, Object?>>[]) {
      _validateCapabilityExactKeys(role, const {
        'roleId',
        'bindingKind',
        'bindingId',
      }, '$path boundedCopy role binding');
      final roleId = role['roleId'];
      final bindingKind = role['bindingKind'];
      final bindingId = role['bindingId'];
      if (roleId is! String ||
          bindingKind is! String ||
          bindingId is! String ||
          roles.containsKey(roleId)) {
        errors.add('$path boundedCopy role binding 必须唯一且完整');
        continue;
      }
      roles[roleId] = '$bindingKind|$bindingId';
      if (bindingKind == 'field' && !fields.containsKey(bindingId)) {
        errors.add('$path boundedCopy role 引用了未知 field：$bindingId');
      }
      if (bindingKind == 'resource' && !resourceIds.contains(bindingId)) {
        errors.add('$path boundedCopy role 引用了未知 resource：$bindingId');
      }
    }
    const expectedRoles = {
      'source_resource': 'resource|captured_media',
      'source_state': 'state_machine|media',
      'source_scope': 'field|media_handle',
      'module_scope': 'scope|module_instance',
      'in_flight_job': 'resource|thumbnail_generation_job',
      'generation_buffer': 'resource|thumbnail_generation_buffer',
      'result_copy': 'resource|thumbnail_copy',
      'result_shape': 'result|media_thumbnail',
      'request_bound': 'field|max_pixel_edge',
      'copy_value': 'field|thumbnail_copy',
      'copy_byte_length': 'field|thumbnail_byte_length',
      'copy_width': 'field|thumbnail_pixel_width',
      'copy_height': 'field|thumbnail_pixel_height',
      'copy_content_type': 'field|thumbnail_content_type',
      'copy_orientation': 'field|thumbnail_orientation_degrees',
      'source_type': 'field|media_type',
      'sample_time': 'field|poster_frame_millis',
    };
    final privacy = _capabilityStringSet(
      copy['privacyPolicyIds'],
      '$path boundedCopy.privacyPolicyIds',
    );
    final forbidden = _capabilityStringSet(
      copy['forbiddenRepresentationIds'],
      '$path boundedCopy.forbiddenRepresentationIds',
    );
    const expectedPrivacy = {
      'sanitize_thumbnail_encoding',
      'strip_thumbnail_exif',
      'strip_location_metadata',
      'minimize_embedded_metadata',
      'strip_thumbnail_source_filename',
      'strip_non_display_thumbnail_metadata',
    };
    const expectedForbidden = {
      'source_media_bytes',
      'path',
      'uri',
      'file_descriptor',
      'untyped_map',
      'platform_sdk_type',
    };
    if (copy['id'] != 'confirmed_media_thumbnail_policy' ||
        copy['operationId'] != 'read_media_thumbnail' ||
        !operations.contains(copy['operationId']) ||
        !_sameStringSet(roles.keys.toSet(), expectedRoles.keys.toSet()) ||
        expectedRoles.entries.any((entry) => roles[entry.key] != entry.value) ||
        copy['backendDetailsPolicy'] != 'redact_backend_decoder_details') {
      errors.add('$path 的 confirmed thumbnail role binding 与 V2 Profile 不一致');
    }
    if (privacy == null ||
        !_sameStringSet(privacy, expectedPrivacy) ||
        !privacyIds.containsAll(privacy)) {
      errors.add('$path thumbnail privacyPolicyIds 必须完整引用 privacy 条目');
    }
    if (forbidden == null || !_sameStringSet(forbidden, expectedForbidden)) {
      errors.add('$path thumbnail 必须禁止原图、路径、URI、descriptor、Map 与 SDK 类型');
    }

    final preconditions = _capabilityObjectList(
      copy['preconditions'],
      '$path boundedCopy.preconditions',
    );
    if (preconditions == null || preconditions.length != 1) {
      errors.add('$path thumbnail 必须声明唯一 leased source precondition');
    } else {
      final condition = preconditions.single;
      _validateCapabilityExactKeys(condition, const {
        'roleId',
        'predicateId',
        'acceptedValueIds',
        'rejectedValueIds',
        'failureId',
      }, '$path boundedCopy precondition');
      final accepted = _capabilityStringSet(
        condition['acceptedValueIds'],
        '$path boundedCopy accepted values',
      );
      final rejected = _capabilityStringSet(
        condition['rejectedValueIds'],
        '$path boundedCopy rejected values',
      );
      if (condition['roleId'] != 'source_state' ||
          condition['predicateId'] != 'current_state' ||
          accepted == null ||
          !_sameStringSet(accepted, const {'leased'}) ||
          rejected == null ||
          !_sameStringSet(rejected, const {
            'preview',
            'release_grace',
            'expiry_grace',
            'discarded',
            'released',
            'expired',
          }) ||
          condition['failureId'] != 'invalid_state') {
        errors.add('$path thumbnail source state precondition 不完整');
      }
    }

    final bounds = _capabilityObjectList(
      copy['bounds'],
      '$path boundedCopy.bounds',
    );
    final boundSignatures = <String, String>{};
    for (final bound in bounds ?? const <Map<String, Object?>>[]) {
      _validateCapabilityExactKeys(bound, const {
        'id',
        'roleId',
        'minimum',
        'maximum',
        'boundaryRoleId',
        'enforcement',
      }, '$path boundedCopy bound');
      if (bound['id'] is String) {
        boundSignatures[bound['id'] as String] =
            '${bound['roleId']}|${bound['minimum']}|${bound['maximum']}|'
            '${bound['boundaryRoleId']}|${bound['enforcement']}';
      }
    }
    const expectedBounds = {
      'request_edge_bound':
          'request_bound|64|512|null|reject_before_source_access',
      'copy_byte_bound':
          'copy_byte_length|1|524288|null|verify_before_result_commit',
      'copy_width_bound':
          'copy_width|1|512|request_bound|verify_not_above_boundary_or_global_max',
      'copy_height_bound':
          'copy_height|1|512|request_bound|verify_not_above_boundary_or_global_max',
      'copy_orientation_bound': 'copy_orientation|0|0|null|verify_exact',
    };
    if (!_sameStringSet(
          boundSignatures.keys.toSet(),
          expectedBounds.keys.toSet(),
        ) ||
        expectedBounds.entries.any(
          (entry) => boundSignatures[entry.key] != entry.value,
        )) {
      errors.add('$path thumbnail generic bounds 与 V2 Profile 不一致');
    }

    final transforms = _capabilityObjectList(
      copy['transforms'],
      '$path boundedCopy.transforms',
    );
    final transformGuarantees = <String, Set<String>>{};
    final transformRoleSignatures = <String, String>{};
    for (final transform in transforms ?? const <Map<String, Object?>>[]) {
      _validateCapabilityExactKeys(transform, const {
        'id',
        'inputRoleIds',
        'outputRoleIds',
        'guaranteeIds',
      }, '$path boundedCopy transform');
      final id = transform['id'];
      final guarantees = _capabilityStringSet(
        transform['guaranteeIds'],
        '$path boundedCopy transform guarantees',
      );
      final inputRoles = _capabilityStringSet(
        transform['inputRoleIds'],
        '$path boundedCopy transform input roles',
      );
      final outputRoles = _capabilityStringSet(
        transform['outputRoleIds'],
        '$path boundedCopy transform output roles',
      );
      if (id is String &&
          guarantees != null &&
          inputRoles != null &&
          outputRoles != null) {
        transformGuarantees[id] = guarantees;
        final sortedInputs = inputRoles.toList()..sort();
        final sortedOutputs = outputRoles.toList()..sort();
        transformRoleSignatures[id] =
            '${sortedInputs.join(',')}|${sortedOutputs.join(',')}';
      }
    }
    const expectedTransformRoles = {
      'sanitize_and_encode':
          'source_resource|copy_content_type,copy_value,generation_buffer',
      'normalize_display_orientation':
          'source_resource|copy_height,copy_orientation,copy_value,copy_width',
      'verify_copy_length': 'copy_value|copy_byte_length',
      'select_video_sample':
          'source_resource,source_type|generation_buffer,sample_time',
    };
    const expectedTransformGuarantees = <String, Set<String>>{
      'sanitize_and_encode': {
        'image_jpeg_only',
        'reencode_or_equivalent_sanitize',
        'strip_exif_location_device_filename_and_non_display_metadata',
        'source_lease_ttl_grace_tombstone_unchanged',
      },
      'normalize_display_orientation': {
        'physically_upright_pixels',
        'orientation_zero',
      },
      'verify_copy_length': {'declared_length_equals_actual_copy_length'},
      'select_video_sample': {
        'photo_sample_time_null',
        'video_target_minimum_of_1000_and_floor_duration_divided_by_2',
        'target_then_nearest_after_else_nearest_before',
        'equal_distance_earlier_frame',
        'actual_sample_time_returned',
      },
    };
    if (!_sameStringSet(
          transformGuarantees.keys.toSet(),
          expectedTransformGuarantees.keys.toSet(),
        ) ||
        !_sameStringSet(
          transformRoleSignatures.keys.toSet(),
          expectedTransformRoles.keys.toSet(),
        ) ||
        expectedTransformRoles.entries.any(
          (entry) => transformRoleSignatures[entry.key] != entry.value,
        ) ||
        expectedTransformGuarantees.entries.any(
          (entry) =>
              transformGuarantees[entry.key] == null ||
              !_sameStringSet(transformGuarantees[entry.key]!, entry.value),
        )) {
      errors.add('$path thumbnail transform guarantees 不完整');
    }

    _validateCapabilityBoundedCopyOwnership(copy['ownershipTransfer'], path);
    _validateCapabilityBoundedCopyExecution(copy['execution'], failures, path);
    _validateCapabilityBoundedCopyRace(
      copy['raceArbitration'],
      operations,
      lifecycleRules,
      failures,
      path,
    );
    if (!(fields['max_pixel_edge'] ?? '').contains('|64|512|') ||
        !(fields['thumbnail_byte_length'] ?? '').contains('|1|524288|') ||
        !(fields['thumbnail_pixel_width'] ?? '').contains('|1|512|') ||
        !(fields['thumbnail_pixel_height'] ?? '').contains('|1|512|') ||
        !(fields['thumbnail_orientation_degrees'] ?? '').contains('|0|') ||
        !(fields['thumbnail_copy'] ?? '').startsWith(
          'bounded_copy|true|false|',
        )) {
      errors.add('$path thumbnail policy 未绑定结构化字段边界');
    }
    _validateCapabilityDescription(copy, '$path bounded copy policy');
  }

  void _validateCapabilityBoundedCopyOwnership(Object? value, String path) {
    final ownership = _capabilityObject(
      value,
      '$path boundedCopy.ownershipTransfer',
    );
    if (ownership == null) {
      return;
    }
    _validateCapabilityExactKeys(ownership, const {
      'initialOwnerRoleId',
      'transferAtId',
      'transferredOwnerRoleId',
      'atomic',
      'postTransferPolicy',
    }, '$path boundedCopy ownership transfer');
    if (ownership['initialOwnerRoleId'] != 'generation_buffer' ||
        ownership['transferAtId'] != 'atomic_result_commit' ||
        ownership['transferredOwnerRoleId'] != 'result_copy' ||
        ownership['atomic'] != true ||
        ownership['postTransferPolicy'] !=
            'caller_owned_independent_copy_not_revoked_by_source_release_expiry_restart_or_cleanup') {
      errors.add(
        '$path thumbnail 必须从 module generation buffer 原子转移为独立 caller copy',
      );
    }
  }

  void _validateCapabilityBoundedCopyExecution(
    Object? value,
    Set<String> failures,
    String path,
  ) {
    final execution = _capabilityObject(value, '$path boundedCopy.execution');
    if (execution == null) {
      return;
    }
    _validateCapabilityExactKeys(execution, const {
      'preAccessRegistration',
      'concurrencyBounds',
      'workBudgets',
      'sourceReductionPolicy',
      'overloadFailureId',
    }, '$path boundedCopy execution');
    final registration = _capabilityObject(
      execution['preAccessRegistration'],
      '$path boundedCopy pre-access registration',
    );
    if (registration != null) {
      _validateCapabilityExactKeys(registration, const {
        'managedRoleId',
        'beforeAccessRoleId',
        'required',
      }, '$path boundedCopy pre-access registration');
      if (registration['managedRoleId'] != 'in_flight_job' ||
          registration['beforeAccessRoleId'] != 'source_resource' ||
          registration['required'] != true) {
        errors.add(
          '$path thumbnail in-flight managed job 必须在 source access 前登记',
        );
      }
    }

    final concurrency = _capabilityObjectList(
      execution['concurrencyBounds'],
      '$path boundedCopy concurrency bounds',
    );
    final concurrencyByScope = <String, int>{};
    for (final bound in concurrency ?? const <Map<String, Object?>>[]) {
      _validateCapabilityExactKeys(bound, const {
        'scopeRoleId',
        'maximum',
      }, '$path boundedCopy concurrency bound');
      if (bound['scopeRoleId'] is String && bound['maximum'] is int) {
        concurrencyByScope[bound['scopeRoleId'] as String] =
            bound['maximum'] as int;
      }
    }
    if (concurrencyByScope.length != 2 ||
        concurrencyByScope['source_scope'] != 1 ||
        concurrencyByScope['module_scope'] != 2) {
      errors.add('$path thumbnail 必须固定每 Media 1、每 Module 2 个 in-flight job');
    }

    final budgets = _capabilityObjectList(
      execution['workBudgets'],
      '$path boundedCopy work budgets',
    );
    final budgetSignatures = <String, String>{};
    for (final budget in budgets ?? const <Map<String, Object?>>[]) {
      _validateCapabilityExactKeys(budget, const {
        'id',
        'scopeRoleId',
        'unitId',
        'maximum',
        'enforcement',
      }, '$path boundedCopy work budget');
      if (budget['id'] is String) {
        budgetSignatures[budget['id'] as String] =
            '${budget['scopeRoleId']}|${budget['unitId']}|'
            '${budget['maximum']}|${budget['enforcement']}';
      }
    }
    const expectedBudgets = {
      'decoded_pixel_budget':
          'in_flight_job|pixel|1048576|reject_or_subsample_before_allocation',
      'job_working_memory_budget':
          'in_flight_job|byte|8388608|reject_before_budget_exceeded',
      'module_working_memory_budget':
          'module_scope|byte|16777216|reject_before_budget_exceeded',
    };
    if (!_sameStringSet(
          budgetSignatures.keys.toSet(),
          expectedBudgets.keys.toSet(),
        ) ||
        expectedBudgets.entries.any(
          (entry) => budgetSignatures[entry.key] != entry.value,
        ) ||
        execution['sourceReductionPolicy'] !=
            'decode_time_subsample_before_full_resolution_allocation' ||
        execution['overloadFailureId'] != 'thumbnail_overloaded' ||
        !failures.contains(execution['overloadFailureId'])) {
      errors.add(
        '$path thumbnail decoded-pixel、working-memory、subsampling 或 overload 预算不完整',
      );
    }
  }

  void _validateCapabilityBoundedCopyRace(
    Object? value,
    Set<String> operations,
    Set<String> lifecycleRules,
    Set<String> failures,
    String path,
  ) {
    final race = _capabilityObject(value, '$path boundedCopy.raceArbitration');
    if (race == null) {
      return;
    }
    _validateCapabilityExactKeys(race, const {
      'linearizationPoint',
      'winnerPolicy',
      'outcomeDelivery',
      'cleanupExecution',
      'successFinalizationExecution',
      'successCommitEffect',
      'failureCleanupSequenceIds',
      'successFinalizationSequenceIds',
      'triggerPolicies',
    }, '$path boundedCopy race arbitration');
    const cleanupSequence = <String>[
      'revoke_source_access',
      'cancel_and_await_decoder',
      'close_source_handles',
      'wipe_decoded_pixels',
      'wipe_generation_buffer',
      'discard_partial_copy',
      'unregister_managed_job',
    ];
    const successFinalizationSequence = <String>[
      'close_source_access',
      'finish_and_close_decoder',
      'close_source_handles',
      'wipe_decoded_pixels',
      'wipe_generation_buffer',
      'unregister_managed_job',
    ];
    bool matchesSequence(Object? candidate, List<String> expected) {
      if (candidate is! List<Object?> ||
          candidate.any((item) => item is! String)) {
        return false;
      }
      final actual = candidate.cast<String>();
      return actual.length == expected.length &&
          List.generate(
            actual.length,
            (index) => index,
          ).every((index) => actual[index] == expected[index]);
    }

    if (race['linearizationPoint'] != 'atomic_terminal_outcome_commit' ||
        race['winnerPolicy'] != 'first_terminal_trigger_wins' ||
        race['outcomeDelivery'] != 'exactly_once' ||
        race['cleanupExecution'] != 'exactly_once_for_non_success_winner' ||
        race['successFinalizationExecution'] !=
            'exactly_once_after_atomic_transfer_before_result_delivery' ||
        race['successCommitEffect'] !=
            'caller_copy_independent_and_never_revoked_by_later_source_state' ||
        !matchesSequence(race['failureCleanupSequenceIds'], cleanupSequence) ||
        !matchesSequence(
          race['successFinalizationSequenceIds'],
          successFinalizationSequence,
        )) {
      errors.add(
        '$path thumbnail race 必须使用原子 linearization、first winner、exactly-once failure cleanup 与 success finalization',
      );
    }

    const expectedTriggers = {
      'lifecycle|thumbnail_result_committed|result|media_thumbnail|success_finalization',
      'operation|release_media|failure|invalid_state|failure_cleanup',
      'lifecycle|lease_expired|failure|invalid_state|failure_cleanup',
      'lifecycle|app_restarted|failure|media_invalid|failure_cleanup',
      'lifecycle|thumbnail_read_cancelled|failure|thumbnail_generation_cancelled|failure_cleanup',
      'lifecycle|thumbnail_generation_aborted|failure|thumbnail_generation_failed|failure_cleanup',
    };
    final triggerItems = _capabilityObjectList(
      race['triggerPolicies'],
      '$path boundedCopy race triggers',
    );
    final triggerSignatures = <String>{};
    for (final trigger in triggerItems ?? const <Map<String, Object?>>[]) {
      _validateCapabilityExactKeys(trigger, const {
        'triggerKind',
        'triggerId',
        'outcomeKind',
        'outcomeId',
        'sequenceKind',
        'sequenceIds',
      }, '$path boundedCopy race trigger');
      final kind = trigger['triggerKind'];
      final id = trigger['triggerId'];
      final outcomeKind = trigger['outcomeKind'];
      final outcomeId = trigger['outcomeId'];
      final sequenceKind = trigger['sequenceKind'];
      final success = outcomeKind == 'result';
      if (kind == 'operation' && !operations.contains(id)) {
        errors.add('$path thumbnail race 引用了未知 operation trigger');
      }
      if (kind == 'lifecycle' && !lifecycleRules.contains(id)) {
        errors.add('$path thumbnail race 引用了未知 lifecycle trigger');
      }
      if (outcomeKind == 'failure' && !failures.contains(outcomeId)) {
        errors.add('$path thumbnail race 引用了未知 Failure outcome');
      }
      final expectedSequence = success
          ? successFinalizationSequence
          : cleanupSequence;
      if (sequenceKind !=
              (success ? 'success_finalization' : 'failure_cleanup') ||
          !matchesSequence(trigger['sequenceIds'], expectedSequence)) {
        errors.add('$path thumbnail race trigger cleanup/finalization 顺序不一致');
      }
      if (!triggerSignatures.add(
        '$kind|$id|$outcomeKind|$outcomeId|$sequenceKind',
      )) {
        errors.add('$path thumbnail race 不得重复 terminal trigger outcome');
      }
    }
    if (triggerItems?.length != expectedTriggers.length ||
        !_sameStringSet(triggerSignatures, expectedTriggers)) {
      errors.add('$path thumbnail terminal trigger 集合或唯一 outcome 不完整');
    }
  }
}
