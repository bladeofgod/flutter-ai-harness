part of '../harness_validator.dart';

/// Media Capture historical transport projections and isolation checks.
extension _HarnessMediaCaptureProjection on _HarnessChecker {
  Map<String, Object?> _buildMediaCaptureV3TransportProjection(
    Map<String, Object?> capability,
    String path,
  ) {
    final projection =
        jsonDecode(jsonEncode(capability)) as Map<String, Object?>;

    void removeIds(Map<String, Object?> owner, String key, Set<String> ids) {
      final entries = _capabilityObjectList(
        owner[key],
        '$path Capability V4 additive transport delta $key',
      );
      owner[key] = <Object?>[
        for (final entry in entries ?? const <Map<String, Object?>>[])
          if (!ids.contains(entry['id'])) entry,
      ];
    }

    removeIds(projection, 'operation', const {'copy_confirmed_media_to_sink'});
    removeIds(projection, 'field', const {
      'media_copy_sink',
      'media_export_max_length',
    });
    removeIds(projection, 'request', const {'media_export_request'});
    removeIds(projection, 'result', const {'media_export_result'});
    removeIds(projection, 'failure', const {
      'media_export_conflict',
      'media_export_overloaded',
      'media_export_too_large',
      'media_export_sink_rejected',
      'media_export_read_failed',
      'media_export_write_failed',
      'media_export_cancelled',
      'media_export_timed_out',
    });
    final lifecycle = _capabilityObject(
      projection['lifecycle'],
      '$path Capability V4 additive transport delta lifecycle',
    );
    removeIds(lifecycle ?? <String, Object?>{}, 'rules', const {
      'media_export_cancel_requested',
      'media_export_deadline_elapsed',
      'media_export_aborted',
      'media_export_committed',
    });
    final stateMachines = _capabilityObjectList(
      projection['stateMachines'],
      '$path Capability V4 additive transport delta stateMachines',
    );
    for (final machine in stateMachines ?? const <Map<String, Object?>>[]) {
      final transitions = _capabilityObjectList(
        machine['transitions'],
        '$path Capability V4 additive transport delta transitions',
      );
      machine['transitions'] = <Object?>[
        for (final transition in transitions ?? const <Map<String, Object?>>[])
          if (transition['triggerId'] != 'copy_confirmed_media_to_sink')
            transition,
      ];
    }
    final resourcePolicy = _capabilityObject(
      projection['resourcePolicy'],
      '$path Capability V4 additive transport delta resourcePolicy',
    );
    removeIds(resourcePolicy ?? <String, Object?>{}, 'resources', const {
      'media_export_job',
      'media_export_buffer',
    });
    removeIds(resourcePolicy ?? <String, Object?>{}, 'ownershipPhases', const {
      'media_export_job_scope',
      'media_export_buffer_scope',
    });
    removeIds(resourcePolicy ?? <String, Object?>{}, 'cleanup', const {
      'media_export_release_cleanup',
      'media_export_expiry_cleanup',
      'media_export_cancel_cleanup',
      'media_export_timeout_cleanup',
      'media_export_failure_cleanup',
      'media_export_core_close_cleanup',
      'media_export_success_finalization',
    });
    removeIds(resourcePolicy ?? <String, Object?>{}, 'privacy', const {
      'media_export_sink_native_only',
      'media_export_no_storage_identity',
      'media_export_redacted_diagnostics',
    });
    resourcePolicy?['streamingCopies'] = <Object?>[];
    projection['capabilityVersion'] = 3;
    final history = _capabilityObjectList(
      projection['versionHistory'],
      '$path Capability V4 additive transport delta versionHistory',
    );
    projection['versionHistory'] = <Object?>[
      for (final entry in history ?? const <Map<String, Object?>>[])
        if (entry['version'] != 4) entry,
    ];
    return projection;
  }

  void _validateMediaCaptureV3ProjectionIsolation(
    Map<String, Object?> projection,
    String path,
  ) {
    final projectionPath = '$path Capability V3 transport projection';

    Set<String> ids(Object? value, String label) =>
        (_capabilityObjectList(value, '$projectionPath $label') ??
                const <Map<String, Object?>>[])
            .map((entry) => entry['id'])
            .whereType<String>()
            .toSet();

    void rejectIds(Object? value, Set<String> forbidden, String label) {
      final leaked = ids(value, label).intersection(forbidden);
      if (leaked.isNotEmpty) {
        errors.add(
          '$projectionPath 泄漏 V4-only $label：${(leaked.toList()..sort()).join(', ')}',
        );
      }
    }

    if (projection['capabilityVersion'] != 3) {
      errors.add('$projectionPath 必须降投影为 capabilityVersion 3');
    }
    rejectIds(projection['operation'], const {
      'copy_confirmed_media_to_sink',
    }, 'operation');
    rejectIds(projection['field'], const {
      'media_copy_sink',
      'media_export_max_length',
    }, 'field');
    rejectIds(projection['request'], const {'media_export_request'}, 'request');
    rejectIds(projection['result'], const {'media_export_result'}, 'result');
    rejectIds(projection['failure'], const {
      'media_export_conflict',
      'media_export_overloaded',
      'media_export_too_large',
      'media_export_sink_rejected',
      'media_export_read_failed',
      'media_export_write_failed',
      'media_export_cancelled',
      'media_export_timed_out',
    }, 'failure');

    final lifecycle = _capabilityObject(
      projection['lifecycle'],
      '$projectionPath lifecycle',
    );
    rejectIds(lifecycle?['rules'], const {
      'media_export_cancel_requested',
      'media_export_deadline_elapsed',
      'media_export_aborted',
      'media_export_committed',
    }, 'lifecycle rule');

    for (final machine
        in _capabilityObjectList(
              projection['stateMachines'],
              '$projectionPath stateMachines',
            ) ??
            const <Map<String, Object?>>[]) {
      final transitions = _capabilityObjectList(
        machine['transitions'],
        '$projectionPath transitions',
      );
      if ((transitions ?? const <Map<String, Object?>>[]).any(
        (transition) =>
            transition['triggerId'] == 'copy_confirmed_media_to_sink',
      )) {
        errors.add('$projectionPath 泄漏 V4-only transition');
      }
    }

    final resourcePolicy = _capabilityObject(
      projection['resourcePolicy'],
      '$projectionPath resourcePolicy',
    );
    rejectIds(resourcePolicy?['resources'], const {
      'media_export_job',
      'media_export_buffer',
    }, 'resource');
    rejectIds(resourcePolicy?['ownershipPhases'], const {
      'media_export_job_scope',
      'media_export_buffer_scope',
    }, 'ownership phase');
    rejectIds(resourcePolicy?['cleanup'], const {
      'media_export_release_cleanup',
      'media_export_expiry_cleanup',
      'media_export_cancel_cleanup',
      'media_export_timeout_cleanup',
      'media_export_failure_cleanup',
      'media_export_core_close_cleanup',
      'media_export_success_finalization',
    }, 'cleanup');
    rejectIds(resourcePolicy?['privacy'], const {
      'media_export_sink_native_only',
      'media_export_no_storage_identity',
      'media_export_redacted_diagnostics',
    }, 'privacy policy');
    final streamingCopies = _capabilityObjectList(
      resourcePolicy?['streamingCopies'],
      '$projectionPath streamingCopies',
    );
    if (streamingCopies != null && streamingCopies.isNotEmpty) {
      errors.add('$projectionPath 泄漏 V4-only streaming copy policy');
    }

    final history = _capabilityObjectList(
      projection['versionHistory'],
      '$projectionPath versionHistory',
    );
    if ((history ?? const <Map<String, Object?>>[]).any(
      (entry) => entry['version'] == 4,
    )) {
      errors.add('$projectionPath 泄漏 V4 history');
    }
  }

  ({
    Map<String, Map<String, Object?>> fieldMappings,
    Map<String, Map<String, Object?>> methods,
  })
  _validateMediaCaptureWireTransportProjection(
    Map<String, Object?> wire,
    Map<String, Object?> capability,
    String path,
  ) {
    final capabilityFields = _wireObjectsById(
      capability['field'],
      'id',
      '$path Capability field',
    );
    final fieldMappings = _validateWireFieldMappings(
      wire['fieldMappings'],
      capabilityFields,
      path,
    );
    _validateWireTransportConstraints(
      wire['transportConstraints'],
      capability,
      path,
    );
    final payloads = _validateWirePayloads(
      wire['payloads'],
      capability,
      fieldMappings,
      path,
    );
    final failurePayloads = _validateWireFailurePayloads(
      wire['failurePayloads'],
      capability,
      fieldMappings,
      path,
    );
    final failureDelivery = _validateWireFailureDelivery(
      wire['failureDelivery'],
      capability,
      path,
    );
    final methods = _validateWireMethods(
      wire['methods'],
      capability,
      payloads,
      failureDelivery,
      path,
    );
    final events = _validateWireEvents(
      wire['events'],
      capability,
      payloads,
      path,
    );
    _validateWireAsyncFailures(
      wire['asyncFailures'],
      capability,
      failurePayloads,
      path,
    );
    final errorDetailFields = _validateWireErrorDetailFields(
      wire['errorDetailFields'],
      capability,
      fieldMappings,
      methods,
      path,
    );
    final wireErrors = _validateWireErrors(
      wire['errors'],
      capability,
      errorDetailFields,
      path,
    );
    _validateWireCoverage(
      wire['coverage'],
      capability,
      methods,
      events,
      payloads,
      wireErrors,
      path,
    );
    return (fieldMappings: fieldMappings, methods: methods);
  }

  ({Map<String, Object?> wire, Map<String, Object?> capability})
  _buildMediaCaptureV2TransportProjection(
    Map<String, Object?> wire,
    Map<String, Object?> capability,
    String path,
  ) {
    const surfacePolicyIds = {
      'live_platform_render_surface_policy',
      'unconfirmed_platform_render_surface_policy',
    };
    const surfaceResourceIds = {
      'live_platform_render_surface',
      'unconfirmed_platform_render_surface',
    };
    const surfaceOwnerScopeIds = {
      'live_render_surface_owner_scope',
      'unconfirmed_render_surface_owner_scope',
    };
    const nativeArtifactCount = 53;

    final capabilityProjection =
        jsonDecode(jsonEncode(capability)) as Map<String, Object?>;
    final wireProjection = jsonDecode(jsonEncode(wire)) as Map<String, Object?>;
    void removeWireEntries(String key, String idKey, Set<String> removedIds) {
      final entries = _capabilityObjectList(
        wireProjection[key],
        '$path Wire V3 transfer projection $key',
      );
      wireProjection[key] = <Object?>[
        for (final entry in entries ?? const <Map<String, Object?>>[])
          if (!removedIds.contains(entry[idKey])) entry,
      ];
    }

    wireProjection['wireVersion'] = 2;
    final wireCapability = _capabilityObject(
      wireProjection['capability'],
      '$path Wire V2 history projection capability',
    );
    wireCapability?['compatibleCapabilityVersions'] = <Object?>[2, 3];
    wireProjection.remove('transferStore');
    removeWireEntries('fieldMappings', 'capabilityFieldId', const {
      'content_type',
      'export_handle',
      'file_uri',
      'expires_at',
      'integrity_sha256',
      'presentation_request_id',
    });
    final transportConstraints = _capabilityObject(
      wireProjection['transportConstraints'],
      '$path Wire V2 history projection transportConstraints',
    );
    final opaqueHandles = _capabilityObjectList(
      transportConstraints?['opaqueHandles'],
      '$path Wire V2 history projection opaqueHandles',
    );
    transportConstraints?['opaqueHandles'] = <Object?>[
      for (final entry in opaqueHandles ?? const <Map<String, Object?>>[])
        if (entry['capabilityFieldId'] != 'export_handle') entry,
    ];
    removeWireEntries('payloads', 'id', const {
      'materialize_media_resource_request_payload',
      'materialized_media_result_payload',
      'release_materialized_media_request_payload',
      'materialized_media_released_result_payload',
      'dismiss_capture_flow_request_payload',
      'capture_flow_dismissed_result_payload',
    });
    removeWireEntries('methods', 'id', const {
      'materialize_media_resource',
      'release_materialized_media',
      'dismiss_capture_flow',
    });
    removeWireEntries('failureDelivery', 'capabilityOperationId', const {
      'copy_confirmed_media_to_sink',
    });
    removeWireEntries('errors', 'code', const {
      'media_export_conflict',
      'media_export_overloaded',
      'media_export_too_large',
      'media_export_sink_rejected',
      'media_export_read_failed',
      'media_export_write_failed',
      'media_export_cancelled',
      'media_export_timed_out',
      'transfer_store_overloaded',
      'transfer_store_unavailable',
      'materialized_media_invalid',
    });
    final wireLifecycle = _capabilityObject(
      wireProjection['lifecycle'],
      '$path Wire V2 history projection lifecycle',
    );
    void removeLifecycleEntries(String key, String idKey, Set<String> ids) {
      final entries = _capabilityObjectList(
        wireLifecycle?[key],
        '$path Wire V2 history projection lifecycle.$key',
      );
      wireLifecycle?[key] = <Object?>[
        for (final entry in entries ?? const <Map<String, Object?>>[])
          if (!ids.contains(entry[idKey])) entry,
      ];
    }

    removeLifecycleEntries('resourceAdoptionPolicies', 'id', const {
      'materialized_media_resource_adoption',
    });
    removeLifecycleEntries('resultCompletionPolicies', 'resultType', const {
      'materialized_media_resource',
      'materialized_media_released',
    });
    removeLifecycleEntries('lateResultPolicies', 'resultType', const {
      'materialized_media_resource',
      'materialized_media_released',
    });
    final boundaries = _capabilityObjectList(
      wireLifecycle?['boundaries'],
      '$path Wire V2 history projection lifecycle.boundaries',
    );
    for (final boundary in boundaries ?? const <Map<String, Object?>>[]) {
      final actions = _capabilityObjectList(
        boundary['actions'],
        '$path Wire V2 history projection boundary actions',
      );
      boundary['actions'] = <Object?>[
        for (final action in actions ?? const <Map<String, Object?>>[])
          if (!const {
            'active_transfer_exports',
            'inflight_transfer_exports',
          }.contains(action['resourceId']))
            action,
      ];
      final remaining = _capabilityObjectList(
        boundary['actions'],
        '$path Wire V2 history projection boundary actions',
      );
      for (var index = 0; index < (remaining?.length ?? 0); index += 1) {
        remaining![index]['order'] = index + 1;
      }
    }
    final errorDetails = _wireObjectsByWireKey(
      wireProjection['errorDetailFields'],
      'key',
      '$path Wire V2 history projection errorDetailFields',
    );
    final capacity = errorDetails['capacity'];
    final capacityValues =
        _capabilityStringSet(
          capacity?['enumValues'],
          '$path Wire V2 history projection capacity enum',
        ) ??
        <String>{};
    capacity?['enumValues'] = <Object?>[
      for (final value in capacityValues.toList()..sort())
        if (!const {
          'active_exports',
          'active_export_bytes',
          'release_tombstones',
        }.contains(value))
          value,
    ];
    void removeErrorDetailValues(String key, Set<String> removedValues) {
      final detail = errorDetails[key];
      final values =
          _capabilityStringSet(
            detail?['enumValues'],
            '$path Wire V2 history projection $key enum',
          ) ??
          <String>{};
      detail?['enumValues'] = <Object?>[
        for (final value in values.toList()..sort())
          if (!removedValues.contains(value)) value,
      ];
    }

    removeErrorDetailValues('operation', const {
      'materialize_media_resource',
      'release_materialized_media',
      'dismiss_capture_flow',
    });
    removeErrorDetailValues('capabilityFailureId', const {
      'media_export_conflict',
      'media_export_overloaded',
      'media_export_too_large',
      'media_export_sink_rejected',
      'media_export_read_failed',
      'media_export_write_failed',
      'media_export_cancelled',
      'media_export_timed_out',
    });
    removeErrorDetailValues('field', const {
      'contentType',
      'exportHandle',
      'fileUri',
      'expiresAt',
      'integritySha256',
      'presentationRequestId',
    });
    final coverage = _capabilityObject(
      wireProjection['coverage'],
      '$path Capability V2 coverage projection',
    );
    void removeCoverage(String key, Set<String> removedIds) {
      final entries = _capabilityObjectList(
        coverage?[key],
        '$path Wire V2 coverage projection $key',
      );
      coverage?[key] = <Object?>[
        for (final entry in entries ?? const <Map<String, Object?>>[])
          if (!removedIds.contains(entry['capabilityId'])) entry,
      ];
    }

    removeCoverage('operations', const {'copy_confirmed_media_to_sink'});
    removeCoverage('results', const {'media_export_result'});
    removeCoverage('failures', const {
      'media_export_conflict',
      'media_export_overloaded',
      'media_export_too_large',
      'media_export_sink_rejected',
      'media_export_read_failed',
      'media_export_write_failed',
      'media_export_cancelled',
      'media_export_timed_out',
    });
    removeCoverage('resources', const {
      'media_export_job',
      'media_export_buffer',
    });
    removeCoverage('ownershipScopes', const {
      'media_export_job_scope',
      'media_export_buffer_scope',
    });
    removeCoverage('nativeInputs', const {
      'media_copy_sink',
      'media_export_max_length',
    });
    final security = _capabilityObject(
      wireProjection['security'],
      '$path Wire V2 history projection security',
    );
    void removeSecurityEntries(String key, Set<String> removedIds) {
      final entries = _capabilityObjectList(
        security?[key],
        '$path Wire V2 history projection security.$key',
      );
      security?[key] = <Object?>[
        for (final entry in entries ?? const <Map<String, Object?>>[])
          if (!removedIds.contains(entry['id'])) entry,
      ];
    }

    removeSecurityEntries('dataClassifications', const {
      'transfer_locator',
      'transfer_metadata',
      'presentation_control',
    });
    removeSecurityEntries('policies', const {
      'caller_path_forbidden',
      'scoped_transfer_file_uri_only',
      'transfer_locator_redacted',
      'transfer_capacity_bounded',
      'transfer_cleanup_exactly_once',
      'source_media_release_order',
      'no_raw_media_channel_transfer',
    });
    final policies = _capabilityObjectList(
      security?['policies'],
      '$path Wire V2 history projection security.policies',
    );
    if (policies != null &&
        !policies.any((entry) => entry['id'] == 'path_transfer_forbidden')) {
      policies.add({
        'id': 'path_transfer_forbidden',
        'description': 'Paths and arbitrary URIs never cross the Channel.',
      });
    }
    final changeLog = _capabilityObjectList(
      wireProjection['changeLog'],
      '$path Wire V2 history projection changeLog',
    );
    wireProjection['changeLog'] = <Object?>[
      for (final entry in changeLog ?? const <Map<String, Object?>>[])
        if (entry['wireVersion'] != 3) entry,
    ];
    final resourcePolicy = _capabilityObject(
      capabilityProjection['resourcePolicy'],
      '$path Capability V3 additive transport delta resourcePolicy',
    );
    final renderSurfaces = _capabilityObjectList(
      resourcePolicy?['renderSurfaces'],
      '$path Capability V3 additive transport delta renderSurfaces',
    );
    final actualSurfacePolicyIds = renderSurfaces
        ?.map((item) => item['id'])
        .whereType<String>()
        .toSet();
    if (actualSurfacePolicyIds == null ||
        !_sameStringSet(actualSurfacePolicyIds, surfacePolicyIds)) {
      errors.add(
        '$path Capability V3 additive transport delta 必须精确包含 2 个 render surface policy',
      );
    }
    resourcePolicy?['renderSurfaces'] = <Object?>[];

    void removeExactEntries(
      Map<String, Object?>? owner,
      String key,
      String idKey,
      Set<String> removedIds,
      String label,
    ) {
      final entries = _capabilityObjectList(owner?[key], '$path $label');
      final presentRemovedIds = entries
          ?.map((item) => item[idKey])
          .whereType<String>()
          .where(removedIds.contains)
          .toSet();
      if (presentRemovedIds == null ||
          !_sameStringSet(presentRemovedIds, removedIds)) {
        errors.add(
          '$path Capability V3 additive transport delta 必须精确包含 ${removedIds.length} 个 $label',
        );
      }
      owner?[key] = <Object?>[
        for (final entry in entries ?? const <Map<String, Object?>>[])
          if (!removedIds.contains(entry[idKey])) entry,
      ];
    }

    removeExactEntries(
      resourcePolicy,
      'resources',
      'id',
      surfaceResourceIds,
      'surface resource',
    );
    removeExactEntries(
      resourcePolicy,
      'ownershipPhases',
      'id',
      surfaceOwnerScopeIds,
      'surface owner scope',
    );
    capabilityProjection['capabilityVersion'] = 2;
    final versionHistory = _capabilityObjectList(
      capabilityProjection['versionHistory'],
      '$path Capability V3 additive transport delta versionHistory',
    );
    capabilityProjection['versionHistory'] = <Object?>[
      for (final entry in versionHistory ?? const <Map<String, Object?>>[])
        if (entry['version'] != 3) entry,
    ];

    removeExactEntries(
      coverage,
      'resources',
      'capabilityId',
      surfaceResourceIds,
      'Wire surface resource coverage',
    );
    removeExactEntries(
      coverage,
      'ownershipScopes',
      'capabilityId',
      surfaceOwnerScopeIds,
      'Wire surface owner scope coverage',
    );
    final nativeArtifacts = _capabilityObjectList(
      coverage?['nativeArtifacts'],
      '$path Capability V3 additive transport delta nativeArtifacts',
    );
    if (nativeArtifacts?.length != nativeArtifactCount) {
      errors.add(
        '$path Capability V3 additive transport delta 必须精确包含 53 个 Native artifact coverage entry',
      );
    }
    coverage?['nativeArtifacts'] = <Object?>[];
    return (wire: wireProjection, capability: capabilityProjection);
  }
}
