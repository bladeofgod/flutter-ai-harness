part of '../harness_validator.dart';

/// Media Capture Wire coverage of capability semantics and native artifacts.
extension _HarnessMediaCaptureWireCoverage on _HarnessChecker {
  void _validateWireCoverage(
    Object? value,
    Map<String, Object?> capability,
    Map<String, Map<String, Object?>> methods,
    Map<String, Map<String, Object?>> events,
    Map<String, Map<String, Object?>> payloads,
    Map<String, Map<String, Object?>> wireErrors,
    String path,
  ) {
    final coverage = _capabilityObject(value, '$path coverage');
    if (coverage == null) {
      return;
    }
    _validateCapabilityExactKeys(coverage, const {
      'operations',
      'results',
      'events',
      'failures',
      'resources',
      'ownershipScopes',
      'nativeInputs',
      'nativeArtifacts',
    }, '$path coverage');
    final operationIds = _wireObjectsById(
      capability['operation'],
      'id',
      '$path Capability operation',
    ).keys.toSet();
    final resultIds = _wireObjectsById(
      capability['result'],
      'id',
      '$path Capability result',
    ).keys.toSet();
    final eventIds = _wireObjectsById(
      capability['event'],
      'id',
      '$path Capability event',
    ).keys.toSet();
    final failureIds = _wireObjectsById(
      capability['failure'],
      'id',
      '$path Capability failure',
    ).keys.toSet();

    final operations = _wireCoverageEntries(
      coverage['operations'],
      '$path coverage.operations',
    );
    if (!_sameStringSet(operations.keys.toSet(), operationIds)) {
      errors.add('$path operation coverage 必须覆盖全部 Capability operation');
    }
    const nativeOnlyOperations = {
      'open_media_read',
      'attach_live_preview',
      'detach_live_preview',
      'attach_unconfirmed_preview_render',
      'detach_unconfirmed_preview_render',
    };
    for (final id in operationIds) {
      final entry = operations[id];
      if (entry == null) {
        continue;
      }
      if (nativeOnlyOperations.contains(id)) {
        if (entry['disposition'] != 'native_consumer_only' ||
            entry['wireId'] != null ||
            !_wireNonEmpty(entry['reason']) ||
            methods.containsKey(id)) {
          errors.add('$path operation $id 必须闭合为 native_consumer_only');
        }
      } else if (id == 'copy_confirmed_media_to_sink') {
        if (entry['disposition'] != 'exposed_method' ||
            entry['wireId'] != 'materialize_media_resource' ||
            entry['reason'] != null ||
            !methods.containsKey('materialize_media_resource')) {
          errors.add('$path operation $id 必须映射为 materialize_media_resource');
        }
      } else if (entry['disposition'] != 'exposed_method' ||
          entry['wireId'] != id ||
          entry['reason'] != null ||
          !methods.containsKey(id)) {
        errors.add('$path operation $id coverage 与 method 不一致');
      }
    }

    final results = _wireCoverageEntries(
      coverage['results'],
      '$path coverage.results',
    );
    if (!_sameStringSet(results.keys.toSet(), resultIds)) {
      errors.add('$path result coverage 必须覆盖全部 Capability result');
    }
    for (final id in resultIds) {
      final entry = results[id];
      if (entry == null) {
        continue;
      }
      final payloadId = '${id}_result_payload';
      if (id == 'scoped_media_read') {
        if (entry['disposition'] != 'intentionally_not_exposed' ||
            entry['wireId'] != null ||
            !_wireNonEmpty(entry['reason']) ||
            payloads.containsKey(payloadId)) {
          errors.add('$path scoped_media_read 必须明确为 intentionally_not_exposed');
        }
      } else if (const {
        'render_attachment_attached',
        'render_attachment_detached',
      }.contains(id)) {
        if (entry['disposition'] != 'native_consumer_only' ||
            entry['wireId'] != null ||
            !_wireNonEmpty(entry['reason']) ||
            payloads.containsKey(payloadId)) {
          errors.add('$path result $id 必须闭合为 native_consumer_only');
        }
      } else if (id == 'media_export_result') {
        if (entry['disposition'] != 'mapped_payload' ||
            entry['wireId'] != 'materialized_media_result_payload' ||
            entry['reason'] != null ||
            !payloads.containsKey('materialized_media_result_payload')) {
          errors.add(
            '$path result $id 必须映射为 materialized_media_result_payload',
          );
        }
      } else if (entry['disposition'] != 'mapped_payload' ||
          entry['wireId'] != payloadId ||
          entry['reason'] != null ||
          !payloads.containsKey(payloadId)) {
        errors.add('$path result $id coverage 与 payload 不一致');
      }
    }
    final eventCoverage = _wireCoverageEntries(
      coverage['events'],
      '$path event coverage',
    );
    if (!_sameStringSet(eventCoverage.keys.toSet(), eventIds)) {
      errors.add('$path event coverage 必须覆盖完整 Capability ID 集合');
    }
    for (final id in eventIds) {
      final entry = eventCoverage[id];
      if (entry == null) {
        continue;
      }
      final nativeOnly = id == 'render_attachment_revoked';
      if (nativeOnly) {
        if (entry['disposition'] != 'native_consumer_only' ||
            entry['wireId'] != null ||
            !_wireNonEmpty(entry['reason']) ||
            events.containsKey(id)) {
          errors.add('$path event $id 必须闭合为 native_consumer_only');
        }
      } else if (entry['disposition'] != 'mapped_event' ||
          entry['wireId'] != id ||
          entry['reason'] != null ||
          !events.containsKey(id)) {
        errors.add('$path event $id coverage 与 event 不一致');
      }
    }
    final failureCoverage = _wireCoverageEntries(
      coverage['failures'],
      '$path failure coverage',
    );
    if (!_sameStringSet(failureCoverage.keys.toSet(), failureIds)) {
      errors.add('$path failure coverage 必须覆盖完整 Capability ID 集合');
    }
    for (final id in failureIds) {
      final entry = failureCoverage[id];
      if (entry == null) {
        continue;
      }
      final nativeOnly = const {
        'attachment_generation_retired',
        'attachment_target_conflict',
      }.contains(id);
      if (nativeOnly) {
        if (entry['disposition'] != 'native_consumer_only' ||
            entry['wireId'] != null ||
            !_wireNonEmpty(entry['reason']) ||
            wireErrors.containsKey(id)) {
          errors.add('$path failure $id 必须闭合为 native_consumer_only');
        }
      } else if (entry['disposition'] != 'mapped_error' ||
          entry['wireId'] != id ||
          entry['reason'] != null ||
          !wireErrors.containsKey(id)) {
        errors.add('$path failure $id coverage 与 error 不一致');
      }
    }

    final resourcePolicy = _capabilityObject(
      capability['resourcePolicy'],
      '$path Capability resourcePolicy',
    );
    final capabilityResources = _wireObjectsById(
      resourcePolicy?['resources'],
      'id',
      '$path Capability resources',
    ).keys.toSet();
    final capabilityOwnershipScopes = _wireObjectsById(
      resourcePolicy?['ownershipPhases'],
      'id',
      '$path Capability ownership phases',
    ).keys.toSet();
    final expectedResourceCoverage =
        <String, ({String disposition, String? wireId})>{
          'capture_session': (
            disposition: 'intentionally_not_exposed',
            wireId: null,
          ),
          'captured_media': (
            disposition: 'intentionally_not_exposed',
            wireId: null,
          ),
          'live_preview_attachment': (
            disposition: 'native_consumer_only',
            wireId: null,
          ),
          'unconfirmed_preview_render_attachment': (
            disposition: 'native_consumer_only',
            wireId: null,
          ),
          'thumbnail_generation_job': (
            disposition: 'intentionally_not_exposed',
            wireId: null,
          ),
          'thumbnail_generation_buffer': (
            disposition: 'intentionally_not_exposed',
            wireId: null,
          ),
          'thumbnail_copy': (
            disposition: 'mapped_payload',
            wireId: 'media_thumbnail_result_payload',
          ),
        };
    if (capabilityResources.contains('media_export_job')) {
      expectedResourceCoverage.addAll(const {
        'media_export_job': (
          disposition: 'intentionally_not_exposed',
          wireId: null,
        ),
        'media_export_buffer': (
          disposition: 'intentionally_not_exposed',
          wireId: null,
        ),
      });
    }
    if (capabilityResources.contains('live_platform_render_surface')) {
      expectedResourceCoverage.addAll(const {
        'live_platform_render_surface': (
          disposition: 'native_consumer_only',
          wireId: null,
        ),
        'unconfirmed_platform_render_surface': (
          disposition: 'native_consumer_only',
          wireId: null,
        ),
      });
    }
    _validateWireResourceCoverage(
      coverage['resources'],
      capabilityResources,
      expectedResourceCoverage,
      '$path resource coverage',
    );
    final expectedOwnershipCoverage =
        <String, ({String disposition, String? wireId})>{
          'session_active': (
            disposition: 'intentionally_not_exposed',
            wireId: null,
          ),
          'session_tombstone': (
            disposition: 'intentionally_not_exposed',
            wireId: null,
          ),
          'media_preview': (
            disposition: 'intentionally_not_exposed',
            wireId: null,
          ),
          'media_consumer_lease': (
            disposition: 'mapped_payload',
            wireId: 'confirmed_media_result_payload',
          ),
          'media_read_grace': (
            disposition: 'intentionally_not_exposed',
            wireId: null,
          ),
          'media_tombstone': (
            disposition: 'intentionally_not_exposed',
            wireId: null,
          ),
          'live_preview_render_scope': (
            disposition: 'native_consumer_only',
            wireId: null,
          ),
          'unconfirmed_preview_render_scope': (
            disposition: 'native_consumer_only',
            wireId: null,
          ),
          'thumbnail_generation_job_scope': (
            disposition: 'intentionally_not_exposed',
            wireId: null,
          ),
          'thumbnail_generation_buffer_scope': (
            disposition: 'intentionally_not_exposed',
            wireId: null,
          ),
        };
    if (capabilityOwnershipScopes.contains('media_export_job_scope')) {
      expectedOwnershipCoverage.addAll(const {
        'media_export_job_scope': (
          disposition: 'intentionally_not_exposed',
          wireId: null,
        ),
        'media_export_buffer_scope': (
          disposition: 'intentionally_not_exposed',
          wireId: null,
        ),
      });
    }
    if (capabilityOwnershipScopes.contains('live_render_surface_owner_scope')) {
      expectedOwnershipCoverage.addAll(const {
        'live_render_surface_owner_scope': (
          disposition: 'native_consumer_only',
          wireId: null,
        ),
        'unconfirmed_render_surface_owner_scope': (
          disposition: 'native_consumer_only',
          wireId: null,
        ),
      });
    }
    _validateWireResourceCoverage(
      coverage['ownershipScopes'],
      capabilityOwnershipScopes,
      expectedOwnershipCoverage,
      '$path ownership scope coverage',
    );
    final capabilityFields = _wireObjectsById(
      capability['field'],
      'id',
      '$path Capability fields',
    );
    final nativeInputs = _wireObjectsById(
      coverage['nativeInputs'],
      'capabilityId',
      '$path coverage.nativeInputs',
    );
    final expectedNativeInputs = <String>{
      if (capabilityFields.containsKey('media_copy_sink')) 'media_copy_sink',
      if (capabilityFields.containsKey('media_export_max_length'))
        'media_export_max_length',
    };
    if (!_sameStringSet(nativeInputs.keys.toSet(), expectedNativeInputs)) {
      errors.add(
        '$path native input coverage 必须闭合 Adapter 注入的 Capability fields',
      );
    }
    for (final entry in nativeInputs.entries) {
      final input = entry.value;
      final label = '$path native input coverage ${entry.key}';
      _validateCapabilityExactKeys(input, const {
        'capabilityId',
        'disposition',
        'wireId',
        'bindingKind',
        'fixedIntegerValue',
        'reason',
      }, label);
      final validBinding = switch (entry.key) {
        'media_copy_sink' =>
          input['bindingKind'] == 'adapter_native_sink' &&
              input['fixedIntegerValue'] == null,
        'media_export_max_length' =>
          input['bindingKind'] == 'fixed_integer' &&
              input['fixedIntegerValue'] == 52428800,
        _ => false,
      };
      if (input['disposition'] != 'native_consumer_only' ||
          input['wireId'] != null ||
          !_wireNonEmpty(input['reason']) ||
          !validBinding) {
        errors.add('$label 必须声明 native sink 或固定 52428800-byte Adapter binding');
      }
    }
    _validateWireNativeArtifactCoverage(
      coverage['nativeArtifacts'],
      resourcePolicy?['renderSurfaces'],
      path,
    );
  }

  void _validateWireResourceCoverage(
    Object? value,
    Set<String> capabilityIds,
    Map<String, ({String disposition, String? wireId})> expected,
    String label,
  ) {
    final entries = _wireCoverageEntries(value, label);
    if (!_sameStringSet(entries.keys.toSet(), capabilityIds) ||
        !_sameStringSet(entries.keys.toSet(), expected.keys.toSet())) {
      errors.add('$label 必须逐项覆盖 Capability resource ownership 集合');
    }
    for (final id in capabilityIds) {
      final entry = entries[id];
      final expectedEntry = expected[id];
      if (entry == null || expectedEntry == null) {
        continue;
      }
      final requiresReason = expectedEntry.wireId == null;
      if (entry['disposition'] != expectedEntry.disposition ||
          entry['wireId'] != expectedEntry.wireId ||
          (requiresReason
              ? !_wireNonEmpty(entry['reason'])
              : entry['reason'] != null)) {
        errors.add('$label $id 的 disposition/wireId/reason 不闭合');
      }
    }
  }

  void _validateWireNativeArtifactCoverage(
    Object? value,
    Object? renderSurfacesValue,
    String path,
  ) {
    String signature(
      String artifactKind,
      String ownerPolicyId,
      String? platform,
      String capabilityId,
    ) => '$artifactKind|$ownerPolicyId|${platform ?? 'shared'}|$capabilityId';

    final expected = <String>{};
    void expect(
      String artifactKind,
      String ownerPolicyId,
      String? platform,
      String capabilityId,
    ) {
      expected.add(
        signature(artifactKind, ownerPolicyId, platform, capabilityId),
      );
    }

    final renderSurfaces = _capabilityObjectList(
      renderSurfacesValue,
      '$path Capability render surfaces',
    );
    for (final surface in renderSurfaces ?? const <Map<String, Object?>>[]) {
      final ownerPolicyId = surface['id'];
      if (ownerPolicyId is! String) {
        errors.add('$path Capability render surface 缺少稳定 policy ID');
        continue;
      }
      expect('surface_policy', ownerPolicyId, null, ownerPolicyId);
      expect('factory', ownerPolicyId, null, ownerPolicyId);

      final factory = _capabilityObject(
        surface['factoryContract'],
        '$path Capability render surface $ownerPolicyId factoryContract',
      );
      final factoryInputs = _capabilityObjectList(
        factory?['inputBindings'],
        '$path Capability render surface $ownerPolicyId factory inputs',
      );
      for (final input in factoryInputs ?? const <Map<String, Object?>>[]) {
        final roleId = input['roleId'];
        if (roleId is String) {
          expect('factory_input', ownerPolicyId, null, roleId);
        }
      }
      final factoryOutput = _capabilityObject(
        factory?['output'],
        '$path Capability render surface $ownerPolicyId factory output',
      );
      final outputRoleId = factoryOutput?['roleId'];
      if (outputRoleId is String) {
        expect('factory_output', ownerPolicyId, null, outputRoleId);
      }
      final targetFieldId = surface['targetFieldId'];
      if (targetFieldId is String) {
        expect('target_identity', ownerPolicyId, null, targetFieldId);
      }
      final ownerGenerationFieldId = surface['ownerGenerationFieldId'];
      if (ownerGenerationFieldId is String) {
        expect('owner_generation', ownerPolicyId, null, ownerGenerationFieldId);
      }
      final diagnostic = _capabilityObject(
        surface['diagnosticPolicy'],
        '$path Capability render surface $ownerPolicyId diagnosticPolicy',
      );
      final diagnosticId = diagnostic?['id'];
      if (diagnosticId is String) {
        expect('diagnostic', ownerPolicyId, null, diagnosticId);
      }
      final mountSources = _capabilityStringSet(
        surface['mountSourceKindIds'],
        '$path Capability render surface $ownerPolicyId mountSourceKindIds',
      );
      for (final sourceId in mountSources ?? const <String>{}) {
        expect('source', ownerPolicyId, null, sourceId);
      }

      final implementations = _capabilityObjectList(
        surface['platformImplementations'],
        '$path Capability render surface $ownerPolicyId platformImplementations',
      );
      final platforms = <String>{};
      for (final implementation
          in implementations ?? const <Map<String, Object?>>[]) {
        final platform = implementation['platform'];
        if (platform is! String || !platforms.add(platform)) {
          continue;
        }
        expect('platform_surface', ownerPolicyId, platform, ownerPolicyId);
        final conformance = _capabilityObject(
          implementation['targetConformance'],
          '$path Capability $ownerPolicyId $platform targetConformance',
        );
        final conformanceId = conformance?['id'];
        if (conformanceId is String) {
          expect('target_conformance', ownerPolicyId, platform, conformanceId);
        }
        final mountBinding = _capabilityObject(
          implementation['mountBinding'],
          '$path Capability $ownerPolicyId $platform mountBinding',
        );
        final bindingConformanceId = mountBinding?['targetConformanceId'];
        if (bindingConformanceId is String) {
          expect(
            'mount_binding',
            ownerPolicyId,
            platform,
            bindingConformanceId,
          );
        }
        final targets = _capabilityStringSet(
          implementation['actualMountTargetIds'],
          '$path Capability $ownerPolicyId $platform actualMountTargetIds',
        );
        for (final targetId in targets ?? const <String>{}) {
          expect('mount_target', ownerPolicyId, platform, targetId);
        }
        final components = _capabilityStringSet(
          implementation['moduleOwnedRendererIds'],
          '$path Capability $ownerPolicyId $platform moduleOwnedRendererIds',
        );
        for (final componentId in components ?? const <String>{}) {
          final artifactKind = componentId.endsWith('_source')
              ? 'source'
              : componentId.endsWith('_binding')
              ? 'binding'
              : 'renderer';
          expect(artifactKind, ownerPolicyId, platform, componentId);
        }
      }
      if (!_sameStringSet(platforms, const {'android', 'ios'})) {
        errors.add('$path Capability render surface $ownerPolicyId 必须覆盖双平台');
      }
    }

    final entries = _capabilityObjectList(
      value,
      '$path coverage.nativeArtifacts',
    );
    final actual = <String>{};
    const artifactKinds = {
      'surface_policy',
      'factory',
      'factory_input',
      'factory_output',
      'target_identity',
      'owner_generation',
      'platform_surface',
      'target_conformance',
      'mount_binding',
      'mount_target',
      'source',
      'renderer',
      'binding',
      'diagnostic',
    };
    for (final entry in entries ?? const <Map<String, Object?>>[]) {
      _validateCapabilityExactKeys(entry, const {
        'capabilityId',
        'artifactKind',
        'ownerPolicyId',
        'platform',
        'disposition',
        'wireId',
        'reason',
      }, '$path native artifact coverage');
      final capabilityId = entry['capabilityId'];
      final artifactKind = entry['artifactKind'];
      final ownerPolicyId = entry['ownerPolicyId'];
      final platform = entry['platform'];
      if (capabilityId is! String ||
          artifactKind is! String ||
          ownerPolicyId is! String ||
          !artifactKinds.contains(artifactKind) ||
          (platform != null && platform != 'android' && platform != 'ios')) {
        errors.add('$path native artifact coverage 的 ID/kind/platform 不合法');
        continue;
      }
      final itemSignature = signature(
        artifactKind,
        ownerPolicyId,
        platform as String?,
        capabilityId,
      );
      if (!actual.add(itemSignature)) {
        errors.add('$path native artifact coverage 重复：$itemSignature');
      }
      if (entry['disposition'] != 'native_consumer_only' ||
          entry['wireId'] != null ||
          !_wireNonEmpty(entry['reason'])) {
        errors.add('$path native artifact $itemSignature 必须保持 Native-only');
      }
    }
    if (!_sameStringSet(actual, expected)) {
      errors.add(
        '$path native artifact coverage 必须逐项对照 Capability V3 factory/conformance/mount/target/source/renderer/binding/diagnostic',
      );
    }
  }
}
