part of '../harness_validator.dart';

/// Media Capture state machines, transitions, and lifecycle rules.
extension _HarnessMediaCaptureCapabilityStates on _HarnessChecker {
  Set<String> _validateCapabilityStates(
    Object? value,
    Object? operationValue,
    Set<String> operations,
    Set<String> lifecycleRules,
    Set<String> results,
    Set<String> events,
    Set<String> failures,
    String path,
  ) {
    final machines = _capabilityObjectList(value, '$path stateMachines');
    if (machines == null) {
      return <String>{};
    }
    final machinesById = <String, Map<String, Object?>>{};
    final stateIds = <String>{};
    for (final machine in machines) {
      final id = machine['id'];
      if (id is! String || machinesById.containsKey(id)) {
        errors.add('$path stateMachines 必须声明唯一字符串 id');
      } else {
        machinesById[id] = machine;
      }
      final states = _capabilityObjectList(
        machine['items'],
        '$path stateMachines.items',
      );
      for (final state in states ?? const <Map<String, Object?>>[]) {
        final stateId = state['id'];
        if (stateId is String) {
          stateIds.add(stateId);
        }
      }
    }
    if (!_sameStringSet(machinesById.keys.toSet(), const {
      'session',
      'media',
    })) {
      errors.add('$path 的 Media Capture Profile 必须精确声明 session/media 状态机');
    }

    final operationScopes = <String, Set<String>>{};
    final operationValidFrom = <String, Map<String, Set<String>>>{};
    final operationResults = <String, String>{};
    final operationResultScopes = <String, String>{};
    final operationEvents = <String, Set<String>>{};
    final operationFailures = <String, Set<String>>{};
    final operationItems = _capabilityObjectList(
      operationValue,
      '$path operation',
    );
    for (final operation in operationItems ?? const <Map<String, Object?>>[]) {
      final id = operation['id'];
      if (id is! String) {
        continue;
      }
      operationScopes[id] =
          _capabilityStringSet(operation['scopes'], '$path operation.scopes') ??
          <String>{};
      if (operation['resultId'] is String) {
        operationResults[id] = operation['resultId'] as String;
      }
      if (operation['resultScope'] is String) {
        operationResultScopes[id] = operation['resultScope'] as String;
      }
      operationEvents[id] =
          _capabilityStringSet(
            operation['eventIds'],
            '$path operation.eventIds',
          ) ??
          <String>{};
      operationFailures[id] =
          _capabilityStringSet(
            operation['failureIds'],
            '$path operation.failureIds',
          ) ??
          <String>{};
      final byScope = <String, Set<String>>{};
      final validFrom = _capabilityObjectList(
        operation['validFrom'],
        '$path operation.validFrom',
      );
      for (final entry in validFrom ?? const <Map<String, Object?>>[]) {
        final scope = entry['scope'];
        if (scope is String) {
          byScope[scope] =
              _capabilityStringSet(
                entry['states'],
                '$path operation.validFrom.states',
              ) ??
              <String>{};
        }
      }
      operationValidFrom[id] = byScope;
    }

    _validateCapabilityStateMachine(
      machinesById['session'],
      scope: 'session',
      multiplicity: 'single_active',
      initial: 'idle',
      expectedStates: const {
        'idle',
        'requesting_permission',
        'preparing',
        'ready',
        'recording',
        'previewing',
        'completed',
        'cancelled',
        'failed',
      },
      expectedTerminals: const {'completed', 'cancelled', 'failed'},
      expectedLifecycleTriggers: const {
        'permission_resolved',
        'resources_ready',
        'video_duration_reached',
        'capability_failure',
        'preview_timed_out',
        'app_restarted',
      },
      operations: operations,
      operationScopes: operationScopes,
      operationValidFrom: operationValidFrom,
      operationResults: operationResults,
      operationResultScopes: operationResultScopes,
      operationEvents: operationEvents,
      operationFailures: operationFailures,
      lifecycleRules: lifecycleRules,
      results: results,
      events: events,
      failures: failures,
      path: path,
    );
    _validateCapabilityStateMachine(
      machinesById['media'],
      scope: 'media',
      multiplicity: 'per_handle_multiple',
      initial: 'preview',
      expectedStates: const {
        'preview',
        'leased',
        'release_grace',
        'expiry_grace',
        'discarded',
        'released',
        'expired',
      },
      expectedTerminals: const {'discarded', 'released', 'expired'},
      expectedLifecycleTriggers: const {
        'capability_failure',
        'session_cancelled',
        'preview_timed_out',
        'lease_expired',
        'release_read_grace_elapsed',
        'expiry_read_grace_elapsed',
        'app_restarted',
      },
      operations: operations,
      operationScopes: operationScopes,
      operationValidFrom: operationValidFrom,
      operationResults: operationResults,
      operationResultScopes: operationResultScopes,
      operationEvents: operationEvents,
      operationFailures: operationFailures,
      lifecycleRules: lifecycleRules,
      results: results,
      events: events,
      failures: failures,
      path: path,
    );
    return stateIds;
  }

  void _validateCapabilityStateMachine(
    Object? value, {
    required String scope,
    required String multiplicity,
    required String initial,
    required Set<String> expectedStates,
    required Set<String> expectedTerminals,
    required Set<String> expectedLifecycleTriggers,
    required Set<String> operations,
    required Map<String, Set<String>> operationScopes,
    required Map<String, Map<String, Set<String>>> operationValidFrom,
    required Map<String, String> operationResults,
    required Map<String, String> operationResultScopes,
    required Map<String, Set<String>> operationEvents,
    required Map<String, Set<String>> operationFailures,
    required Set<String> lifecycleRules,
    required Set<String> results,
    required Set<String> events,
    required Set<String> failures,
    required String path,
  }) {
    final machine = _capabilityObject(value, '$path state.$scope');
    if (machine == null) {
      return;
    }
    _validateCapabilityExactKeys(machine, const {
      'id',
      'description',
      'multiplicity',
      'initial',
      'terminal',
      'items',
      'transitions',
    }, '$path state.$scope');
    if (machine['id'] != scope || machine['multiplicity'] != multiplicity) {
      errors.add('$path 的 $scope 状态机 id/multiplicity 不正确');
    }
    _validateCapabilityDescription(machine, '$path stateMachines.$scope');
    if (machine['initial'] != initial) {
      errors.add('$path 的 $scope 初始 state 必须是 $initial');
    }

    final items = _capabilityObjectList(
      machine['items'],
      '$path state.$scope.items',
    );
    final ids = <String>{};
    final terminalFlags = <String, bool>{};
    for (final item in items ?? const <Map<String, Object?>>[]) {
      _validateCapabilityExactKeys(item, const {
        'id',
        'description',
        'terminal',
      }, '$path state.$scope item');
      _addStableCapabilityId(ids, item['id'], '$path state.$scope');
      _validateCapabilityDescription(item, '$path state.$scope item');
      if (item['id'] is String && item['terminal'] is bool) {
        terminalFlags[item['id'] as String] = item['terminal'] as bool;
      } else {
        errors.add('$path state.$scope item 的 terminal 必须是 bool');
      }
    }
    if (!_sameStringSet(ids, expectedStates)) {
      errors.add('$path 的 $scope state ID 与已批准 V2 状态机不一致');
    }
    final terminals = _capabilityStringSet(
      machine['terminal'],
      '$path state.$scope.terminal',
    );
    if (terminals != null && !_sameStringSet(terminals, expectedTerminals)) {
      errors.add('$path 的 $scope terminal state 与已批准生命周期不一致');
    }
    if (terminals != null) {
      for (final item in terminalFlags.entries) {
        if (item.value != terminals.contains(item.key)) {
          errors.add('$path 的 $scope state terminal 标记与列表不一致');
        }
      }
    }

    final transitions = _capabilityObjectList(
      machine['transitions'],
      '$path state.$scope.transitions',
    );
    final operationTransitionFrom = <String, Set<String>>{};
    final lifecycleTriggers = <String>{};
    final adjacency = <String, Set<String>>{};
    final transitionEdges = <String>{};
    for (final transition in transitions ?? const <Map<String, Object?>>[]) {
      _validateCapabilityExactKeys(transition, const {
        'triggerKind',
        'triggerId',
        'fromStates',
        'toState',
        'outcome',
        'emission',
      }, '$path state.$scope transition');
      final triggerKind = transition['triggerKind'];
      final triggerId = transition['triggerId'];
      if (triggerId is! String) {
        errors.add('$path state.$scope transition 必须声明 triggerId');
      } else {
        _validateStableCapabilityId(triggerId, '$path state.$scope trigger');
        if (triggerKind == 'operation') {
          if (!operations.contains(triggerId)) {
            errors.add('$path state.$scope 引用了未知 operation：$triggerId');
          }
          if (!(operationScopes[triggerId] ?? const <String>{}).contains(
            scope,
          )) {
            errors.add('$path operation $triggerId 未声明 $scope scope');
          }
        } else if (triggerKind == 'lifecycle') {
          lifecycleTriggers.add(triggerId);
          if (!lifecycleRules.contains(triggerId)) {
            errors.add(
              '$path state.$scope 引用了未在 lifecycle.rules 声明的 trigger：'
              '$triggerId',
            );
          }
        } else {
          errors.add('$path state.$scope transition triggerKind 无效');
        }
      }

      final fromStates = _capabilityStringSet(
        transition['fromStates'],
        '$path state.$scope transition.fromStates',
      );
      final toState = transition['toState'];
      final emission = _capabilityObject(
        transition['emission'],
        '$path state.$scope transition.emission',
      );
      String? emissionKind;
      String? emissionId;
      if (emission != null) {
        _validateCapabilityExactKeys(emission, const {
          'kind',
          'id',
        }, '$path state.$scope transition.emission');
        emissionKind = emission['kind'] as String?;
        emissionId = emission['id'] as String?;
        final validEmission = switch (emissionKind) {
          'result' => emissionId != null && results.contains(emissionId),
          'event' => emissionId != null && events.contains(emissionId),
          'failure' => emissionId != null && failures.contains(emissionId),
          'none' => emission['id'] == null,
          _ => false,
        };
        if (!validEmission) {
          errors.add('$path state.$scope transition emission 引用无效');
        }
        if (triggerKind == 'operation' && triggerId is String) {
          if (emissionKind == 'event' &&
              !(operationEvents[triggerId] ?? const <String>{}).contains(
                emissionId,
              )) {
            errors.add('$path operation $triggerId 交付了未声明 event');
          }
          if (emissionKind == 'failure' &&
              !(operationFailures[triggerId] ?? const <String>{}).contains(
                emissionId,
              )) {
            errors.add('$path operation $triggerId 交付了未声明 failure');
          }
          final isResultScope = operationResultScopes[triggerId] == scope;
          if (isResultScope &&
              (emissionKind != 'result' ||
                  emissionId != operationResults[triggerId])) {
            errors.add(
              '$path operation $triggerId 的 resultScope transition '
              '必须交付其声明 result',
            );
          }
          if (!isResultScope &&
              (emissionKind != 'none' || emission['id'] != null)) {
            errors.add(
              '$path operation $triggerId 的 companion scope transition '
              '不得重复交付 result',
            );
          }
        }
        if (triggerKind == 'lifecycle' && triggerId is String) {
          final expectedLifecycleEmissions = scope == 'session'
              ? const {
                  'permission_resolved': 'none:null',
                  'resources_ready': 'event:session_ready',
                  'video_duration_reached': 'event:media_preview_ready',
                  'capability_failure': 'event:session_failed',
                  'preview_timed_out': 'failure:session_timeout',
                  'app_restarted': 'none:null',
                }
              : const {
                  'session_cancelled': 'none:null',
                  'capability_failure': 'none:null',
                  'preview_timed_out': 'none:null',
                  'lease_expired': 'event:media_lease_expired',
                  'release_read_grace_elapsed': 'event:media_read_revoked',
                  'expiry_read_grace_elapsed': 'event:media_read_revoked',
                  'app_restarted': 'none:null',
                };
          if (expectedLifecycleEmissions[triggerId] !=
              '$emissionKind:${emission['id']}') {
            errors.add(
              '$path lifecycle $triggerId 的 emission 与 V1-preserved semantics 不一致',
            );
          }
        }
      }
      for (final from in fromStates ?? const <String>{}) {
        if (!ids.contains(from)) {
          errors.add('$path state.$scope 引用了未知 fromState：$from');
        }
        if (toState is String) {
          adjacency.putIfAbsent(from, () => <String>{}).add(toState);
          final signature =
              '$triggerKind:$triggerId:$from->$toState:${transition['outcome']}';
          if (!transitionEdges.add(signature)) {
            errors.add('$path state.$scope 包含重复 transition：$signature');
          }
        }
        if (triggerKind == 'operation' && triggerId is String) {
          operationTransitionFrom
              .putIfAbsent(triggerId, () => <String>{})
              .add(from);
        }
      }
      if (toState is! String || !ids.contains(toState)) {
        errors.add('$path state.$scope 引用了未知 toState：$toState');
      }
      if (!const {
        'success',
        'cancelled',
        'failure',
        'expired',
      }.contains(transition['outcome'])) {
        errors.add('$path state.$scope transition outcome 无效');
      }
    }
    if (!_sameStringSet(lifecycleTriggers, expectedLifecycleTriggers)) {
      errors.add('$path 的 $scope lifecycle transition 不完整');
    }
    final expectedEdges = scope == 'session'
        ? const {
            'operation:start_session:idle->requesting_permission:success',
            'lifecycle:permission_resolved:requesting_permission->preparing:success',
            'lifecycle:resources_ready:preparing->ready:success',
            'operation:take_photo:ready->previewing:success',
            'operation:start_recording:ready->recording:success',
            'lifecycle:video_duration_reached:recording->previewing:success',
            'operation:stop_recording:recording->previewing:success',
            'operation:stop_recording:previewing->previewing:success',
            'operation:switch_camera:ready->ready:success',
            'operation:set_flash_mode:ready->ready:success',
            'operation:set_flash_mode:recording->recording:success',
            'operation:set_focus_point:ready->ready:success',
            'operation:set_focus_point:recording->recording:success',
            'operation:set_zoom:ready->ready:success',
            'operation:set_zoom:recording->recording:success',
            'operation:attach_live_preview:ready->ready:success',
            'operation:attach_live_preview:recording->recording:success',
            'operation:detach_live_preview:requesting_permission->requesting_permission:success',
            'operation:detach_live_preview:preparing->preparing:success',
            'operation:detach_live_preview:ready->ready:success',
            'operation:detach_live_preview:recording->recording:success',
            'operation:detach_live_preview:previewing->previewing:success',
            'operation:detach_live_preview:completed->completed:success',
            'operation:detach_live_preview:cancelled->cancelled:success',
            'operation:detach_live_preview:failed->failed:success',
            'operation:retake:previewing->ready:success',
            'operation:confirm:previewing->completed:success',
            'operation:cancel:requesting_permission->cancelled:cancelled',
            'operation:cancel:preparing->cancelled:cancelled',
            'operation:cancel:ready->cancelled:cancelled',
            'operation:cancel:recording->cancelled:cancelled',
            'operation:cancel:previewing->cancelled:cancelled',
            'operation:cancel:cancelled->cancelled:cancelled',
            'lifecycle:capability_failure:requesting_permission->failed:failure',
            'lifecycle:capability_failure:preparing->failed:failure',
            'lifecycle:capability_failure:ready->failed:failure',
            'lifecycle:capability_failure:recording->failed:failure',
            'lifecycle:capability_failure:previewing->failed:failure',
            'lifecycle:preview_timed_out:previewing->failed:failure',
            'lifecycle:app_restarted:requesting_permission->failed:failure',
            'lifecycle:app_restarted:preparing->failed:failure',
            'lifecycle:app_restarted:ready->failed:failure',
            'lifecycle:app_restarted:recording->failed:failure',
            'lifecycle:app_restarted:previewing->failed:failure',
          }
        : const {
            'operation:retake:preview->discarded:success',
            'lifecycle:session_cancelled:preview->discarded:cancelled',
            'operation:confirm:preview->leased:success',
            'operation:open_media_read:leased->leased:success',
            'operation:attach_unconfirmed_preview_render:preview->preview:success',
            'operation:detach_unconfirmed_preview_render:preview->preview:success',
            'operation:detach_unconfirmed_preview_render:leased->leased:success',
            'operation:detach_unconfirmed_preview_render:release_grace->release_grace:success',
            'operation:detach_unconfirmed_preview_render:expiry_grace->expiry_grace:success',
            'operation:detach_unconfirmed_preview_render:discarded->discarded:success',
            'operation:detach_unconfirmed_preview_render:released->released:success',
            'operation:detach_unconfirmed_preview_render:expired->expired:success',
            'operation:read_media_thumbnail:leased->leased:success',
            'operation:copy_confirmed_media_to_sink:leased->leased:success',
            'operation:release_media:leased->release_grace:success',
            'operation:release_media:release_grace->release_grace:success',
            'operation:release_media:released->released:success',
            'lifecycle:capability_failure:preview->discarded:failure',
            'lifecycle:preview_timed_out:preview->discarded:failure',
            'lifecycle:lease_expired:leased->expiry_grace:expired',
            'lifecycle:release_read_grace_elapsed:release_grace->released:success',
            'lifecycle:expiry_read_grace_elapsed:expiry_grace->expired:expired',
            'lifecycle:app_restarted:preview->discarded:expired',
            'lifecycle:app_restarted:leased->expired:expired',
            'lifecycle:app_restarted:release_grace->expired:expired',
            'lifecycle:app_restarted:expiry_grace->expired:expired',
          };
    if (!_sameStringSet(transitionEdges, expectedEdges)) {
      errors.add('$path 的 $scope 状态转换与已批准 V4 快照不一致');
    }

    for (final operation in operationValidFrom.entries) {
      final declaredStates = operation.value[scope];
      if (declaredStates == null) {
        continue;
      }
      for (final declaredState in declaredStates) {
        if (!ids.contains(declaredState)) {
          errors.add(
            '$path operation ${operation.key} 的 $scope validFrom state 不存在：'
            '$declaredState',
          );
        }
      }
      final transitionStates =
          operationTransitionFrom[operation.key] ?? const <String>{};
      if (!_sameStringSet(transitionStates, declaredStates)) {
        errors.add(
          '$path operation ${operation.key} 的 $scope validFrom 与状态转换不一致',
        );
      }
    }

    final reachable = <String>{initial};
    final queue = <String>[initial];
    while (queue.isNotEmpty) {
      final current = queue.removeAt(0);
      for (final next in adjacency[current] ?? const <String>{}) {
        if (reachable.add(next)) {
          queue.add(next);
        }
      }
    }
    if (!reachable.containsAll(ids)) {
      errors.add(
        '$path 的 $scope 状态机包含不可达状态：${ids.difference(reachable).join(', ')}',
      );
    }

    final cancelTransitions = transitions
        ?.where(
          (item) =>
              item['triggerKind'] == 'operation' &&
              item['triggerId'] == 'cancel',
        )
        .toList();
    if (scope == 'session' &&
        (cancelTransitions == null ||
            cancelTransitions.isEmpty ||
            cancelTransitions.any(
              (item) =>
                  item['outcome'] != 'cancelled' ||
                  item['toState'] != 'cancelled',
            ))) {
      errors.add('$path 的用户 cancel 必须产生独立 session cancelled 状态');
    }
    final sessionCancelledTransitions = transitions
        ?.where(
          (item) =>
              item['triggerKind'] == 'lifecycle' &&
              item['triggerId'] == 'session_cancelled',
        )
        .toList();
    if (scope == 'media' &&
        (sessionCancelledTransitions == null ||
            sessionCancelledTransitions.length != 1 ||
            sessionCancelledTransitions.single['outcome'] != 'cancelled' ||
            sessionCancelledTransitions.single['toState'] != 'discarded')) {
      errors.add('$path 的用户 cancel 必须通过生命周期清理未确认 media');
    }

    final confirmTransitions = transitions
        ?.where(
          (item) =>
              item['triggerKind'] == 'operation' &&
              item['triggerId'] == 'confirm',
        )
        .toList();
    final expectedConfirmState = scope == 'session' ? 'completed' : 'leased';
    if (confirmTransitions == null ||
        confirmTransitions.length != 1 ||
        confirmTransitions.single['toState'] != expectedConfirmState) {
      errors.add('$path 的 confirm 必须结束 Session 并创建独立 Media lease');
    }
  }

  Set<String> _validateCapabilityLifecycle(Object? value, String path) {
    final lifecycle = _capabilityObject(value, '$path lifecycle');
    if (lifecycle == null) {
      return <String>{};
    }
    _validateCapabilityExactKeys(lifecycle, const {
      'owner',
      'concurrency',
      'rules',
    }, '$path lifecycle');
    if (lifecycle['owner'] != 'native_module' ||
        lifecycle['concurrency'] !=
            'single_active_session_per_module_instance') {
      errors.add('$path 的 Session owner 或并发策略不符合模块边界');
    }
    final ids = _capabilitySemanticEntryIds(
      lifecycle['rules'],
      '$path lifecycle.rules',
    );
    const expectedIds = {
      'explicit_user_start',
      'module_owned_session',
      'idempotent_close_operations',
      'platform_context_documented',
      'permission_resolved',
      'resources_ready',
      'video_duration_reached',
      'session_cancelled',
      'capability_failure',
      'lease_expired',
      'release_read_grace_elapsed',
      'expiry_read_grace_elapsed',
      'app_restarted',
      'preview_timed_out',
      'display_rotation_changed',
      'app_backgrounded',
      'preview_owner_destroyed',
      'session_terminal',
      'core_closed',
      'thumbnail_read_cancelled',
      'thumbnail_generation_aborted',
      'thumbnail_result_committed',
      'media_export_cancel_requested',
      'media_export_deadline_elapsed',
      'media_export_aborted',
      'media_export_committed',
    };
    if (ids != null && !_sameStringSet(ids, expectedIds)) {
      errors.add('$path 的 lifecycle rules 与已批准语义不一致');
    }
    return ids ?? <String>{};
  }
}
