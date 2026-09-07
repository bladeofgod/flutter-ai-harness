part of '../harness_validator.dart';

/// Media Capture render surface installation, replacement, and revocation.
extension _HarnessMediaCaptureRenderSurfaces on _HarnessChecker {
  void _validateCapabilityRenderSurfaces(
    Object? value,
    Map<String, String> fields,
    Set<String> resourceIds,
    Set<String> operationIds,
    Set<String> stateIds,
    Set<String> failureIds,
    Object? attachmentValue,
    Object? ownershipPhaseValue,
    String path,
  ) {
    final surfaces = _capabilityObjectList(
      value,
      '$path resourcePolicy.renderSurfaces',
    );
    final attachments = _capabilityObjectList(
      attachmentValue,
      '$path resourcePolicy.attachments',
    );
    final attachmentIdCounts = <String, int>{};
    for (final attachment in attachments ?? const <Map<String, Object?>>[]) {
      final attachmentId = attachment['id'];
      if (attachmentId is String) {
        attachmentIdCounts.update(
          attachmentId,
          (count) => count + 1,
          ifAbsent: () => 1,
        );
      }
    }
    final attachmentIds = attachmentIdCounts.keys.toSet();
    final ownershipPhases = _capabilityObjectList(
      ownershipPhaseValue,
      '$path resourcePolicy.ownershipPhases',
    );
    final ownershipPhaseIds =
        ownershipPhases
            ?.map((phase) => phase['id'])
            .whereType<String>()
            .toSet() ??
        <String>{};
    const installSequence = <String>[
      'validate_active_scope',
      'validate_target_identity',
      'validate_owner_generation',
      'validate_lifecycle_gate',
      'connect_private_source_to_module_renderer',
      'mount_renderer_into_surface',
      'commit_binding',
    ];
    const revokeSequence = <String>[
      'invalidate_callback_gate',
      'disconnect_source_session_or_player',
      'remove_module_renderer_or_content',
      'clear_module_renderer_or_content',
      'detach_surface',
      'cleanup_binding_registry_and_state',
    ];
    const replacementSequence = <String>[
      'compare_and_advance_high_watermark',
      'invalidate_callback_gate',
      'disconnect_source_session_or_player',
      'remove_module_renderer_or_content',
      'clear_module_renderer_or_content',
      'detach_surface',
      'cleanup_old_binding_state_preserve_generation_high_watermark',
      'validate_active_scope',
      'validate_target_identity',
      'validate_owner_generation',
      'validate_lifecycle_gate',
      'connect_private_source_to_module_renderer',
      'mount_renderer_into_surface',
      'commit_binding',
    ];
    const forbiddenRepresentations = {
      'arbitrary_ui_object',
      'platform_sdk_source',
      'capture_session_object',
      'preview_layer',
      'player_layer',
      'surface_provider',
      'sample_buffer',
      'pixel_frame',
      'media_bytes',
      'path',
      'uri',
      'file_descriptor',
      'untyped_map',
      'any_object',
      'opaque_token',
      'identity_only_marker',
      'empty_factory',
      'cross_runtime_encoding',
    };
    const expectedSurfaceSignatures = {
      'live_platform_render_surface_policy':
          'live_platform_render_surface|live_preview_attachment_policy|'
          'live_preview|live_camera_source',
      'unconfirmed_platform_render_surface_policy':
          'unconfirmed_platform_render_surface|'
          'unconfirmed_preview_render_attachment_policy|'
          'unconfirmed_preview|unconfirmed_photo_source,unconfirmed_video_source',
    };
    const expectedDiagnosticPolicyIds = {
      'live_platform_render_surface_policy':
          'live_render_surface_diagnostic_policy',
      'unconfirmed_platform_render_surface_policy':
          'unconfirmed_render_surface_diagnostic_policy',
    };
    const allowedDiagnosticRecordKinds = {
      'attachment_rejected',
      'mount_failed',
      'revoke_completed',
      'stale_mutation_dropped',
    };
    const allowedDiagnosticFields = {
      'record_kind',
      'operation_id',
      'lifecycle_state',
      'redacted_status',
      'stable_failure_id',
    };
    const allowedDiagnosticStatuses = {
      'success',
      'rejected',
      'revoked',
      'dropped',
      'redacted_failure',
    };
    const forbiddenDiagnosticData = {
      'surface_instance',
      'surface_description',
      'target_instance',
      'target_description',
      'owner_generation',
      'source_instance',
      'renderer_instance',
      'binding_instance',
      'mount_endpoint_instance',
      'platform_sdk_object',
      'platform_sdk_description',
      'path',
      'raw_exception',
      'media_bytes',
      'opaque_token',
    };
    const expectedFactorySignatures = {
      'live_platform_render_surface_policy':
          'native_module|owner_generation:field:owner_generation:true,'
          'surface_lifecycle_owner:ownership_phase:'
          'live_render_surface_owner_scope:true|surface_instance:'
          'live_platform_render_surface:platform_closed_target_conformance:'
          'false:true:concrete_instance_identity|'
          'reject_before_attachment_mutation',
      'unconfirmed_platform_render_surface_policy':
          'native_module|owner_generation:field:owner_generation:true,'
          'surface_lifecycle_owner:ownership_phase:'
          'unconfirmed_render_surface_owner_scope:true|surface_instance:'
          'unconfirmed_platform_render_surface:'
          'platform_closed_target_conformance:false:true:'
          'concrete_instance_identity|reject_before_attachment_mutation',
    };
    const expectedPlatformSignatures = {
      'live_platform_render_surface_policy|android':
          'media_capture_android|MediaCaptureRenderView|'
          'MediaCaptureRenderSurfaceOwner|MediaCaptureRenderView|'
          'android_live_render_target_conformance|'
          'android_preview_view,android_surface_provider|'
          'android_live_source,android_preview_renderer,android_render_binding',
      'live_platform_render_surface_policy|ios':
          'MediaCaptureAppleRendering|MediaCaptureRenderView|'
          'MediaCaptureRenderSurfaceOwner|MediaCaptureRenderView|'
          'ios_live_render_target_conformance|'
          'ios_capture_video_preview_layer,ios_surface_backing_target|'
          'ios_live_source,ios_preview_renderer,ios_render_binding',
      'unconfirmed_platform_render_surface_policy|android':
          'media_capture_android|MediaCaptureRenderView|'
          'MediaCaptureRenderSurfaceOwner|MediaCaptureRenderView|'
          'android_unconfirmed_render_target_conformance|'
          'android_photo_content_target,android_video_player_surface|'
          'android_file_source,android_photo_renderer,android_render_binding,'
          'android_video_player',
      'unconfirmed_platform_render_surface_policy|ios':
          'MediaCaptureAppleRendering|MediaCaptureRenderView|'
          'MediaCaptureRenderSurfaceOwner|MediaCaptureRenderView|'
          'ios_unconfirmed_render_target_conformance|'
          'ios_photo_content_target,ios_player_layer|'
          'ios_file_source,ios_photo_renderer,ios_render_binding,'
          'ios_video_player',
    };
    const expectedConformanceSignatures = {
      'live_platform_render_surface_policy|android':
          'android_live_render_target_conformance|true|'
          'MediaCaptureRenderView|android_preview_view,'
          'android_surface_provider|MediaCaptureRenderMountEndpoint|'
          'native_module|reject',
      'live_platform_render_surface_policy|ios':
          'ios_live_render_target_conformance|true|MediaCaptureRenderView|'
          'ios_capture_video_preview_layer,ios_surface_backing_target|'
          'MediaCaptureRenderMountEndpoint|native_module|reject',
      'unconfirmed_platform_render_surface_policy|android':
          'android_unconfirmed_render_target_conformance|true|'
          'MediaCaptureRenderView|android_photo_content_target,'
          'android_video_player_surface|MediaCaptureRenderMountEndpoint|'
          'native_module|reject',
      'unconfirmed_platform_render_surface_policy|ios':
          'ios_unconfirmed_render_target_conformance|true|'
          'MediaCaptureRenderView|ios_photo_content_target,ios_player_layer|'
          'MediaCaptureRenderMountEndpoint|native_module|reject',
    };
    const expectedMountBindingSignatures = {
      'live_platform_render_surface_policy|android':
          'MediaCaptureRenderMountEndpoint|module_internal|native_module|'
          'native_module|native_module|native_module|native_module|'
          'live_platform_render_surface|live_preview_attachment_policy|'
          'surface_instance|android_live_render_target_conformance|'
          'live_render_surface_owner_scope|owner_generation|'
          'validate_gate_before_endpoint_mutation',
      'live_platform_render_surface_policy|ios':
          'MediaCaptureRenderMountEndpoint|module_internal|native_module|'
          'native_module|native_module|native_module|native_module|'
          'live_platform_render_surface|live_preview_attachment_policy|'
          'surface_instance|ios_live_render_target_conformance|'
          'live_render_surface_owner_scope|owner_generation|'
          'validate_gate_before_endpoint_mutation',
      'unconfirmed_platform_render_surface_policy|android':
          'MediaCaptureRenderMountEndpoint|module_internal|native_module|'
          'native_module|native_module|native_module|native_module|'
          'unconfirmed_platform_render_surface|'
          'unconfirmed_preview_render_attachment_policy|surface_instance|'
          'android_unconfirmed_render_target_conformance|'
          'unconfirmed_render_surface_owner_scope|owner_generation|'
          'validate_gate_before_endpoint_mutation',
      'unconfirmed_platform_render_surface_policy|ios':
          'MediaCaptureRenderMountEndpoint|module_internal|native_module|'
          'native_module|native_module|native_module|native_module|'
          'unconfirmed_platform_render_surface|'
          'unconfirmed_preview_render_attachment_policy|surface_instance|'
          'ios_unconfirmed_render_target_conformance|'
          'unconfirmed_render_surface_owner_scope|owner_generation|'
          'validate_gate_before_endpoint_mutation',
    };
    final surfaceSignatures = <String, String>{};
    final factorySignatures = <String, String>{};
    final diagnosticPolicyIds = <String, String>{};
    final platformSignatures = <String, String>{};
    final conformanceSignatures = <String, String>{};
    final mountBindingSignatures = <String, String>{};
    final seenSurfacePolicyIds = <String>{};
    final seenAttachmentPolicyReferences = <String>{};

    bool matchesSequence(Object? actual, List<String> expected) =>
        actual is List<Object?> &&
        actual.length == expected.length &&
        List.generate(
          expected.length,
          (index) => index,
        ).every((index) => actual[index] == expected[index]);

    for (final surface in surfaces ?? const <Map<String, Object?>>[]) {
      _validateCapabilityExactKeys(surface, const {
        'id',
        'description',
        'resourceId',
        'attachmentPolicyId',
        'targetFieldId',
        'ownerGenerationFieldId',
        'consumerScope',
        'surfaceKind',
        'actualMountRequired',
        'actualMountCapability',
        'factoryPolicy',
        'identityPolicy',
        'surfaceOwner',
        'sourceOwner',
        'rendererOwner',
        'bindingOwner',
        'cleanupOwner',
        'ownerAccessPolicy',
        'factoryContract',
        'diagnosticPolicy',
        'platformImplementations',
        'mountSourceKindIds',
        'installSequenceIds',
        'mutationGate',
        'passiveFramePolicy',
        'revokeSequenceIds',
        'replacementSequenceIds',
        'cleanupExecution',
        'staleMutationPolicy',
        'replacementPolicy',
        'crossRuntimeProjection',
        'forbiddenRepresentationIds',
      }, '$path render surface policy');
      final id = surface['id'];
      if (id is! String) {
        errors.add('$path render surface policy 必须声明字符串 id');
        continue;
      }
      if (!seenSurfacePolicyIds.add(id)) {
        errors.add('$path render surface policy 包含重复 id：$id');
        continue;
      }
      final attachmentPolicyId = surface['attachmentPolicyId'];
      if (attachmentPolicyId is! String ||
          attachmentIdCounts[attachmentPolicyId] != 1) {
        errors.add(
          '$path render surface attachmentPolicyId 必须唯一引用一个 attachment policy',
        );
      } else if (!seenAttachmentPolicyReferences.add(attachmentPolicyId)) {
        errors.add(
          '$path 多个 render surface policy 不得引用同一 attachment policy：$attachmentPolicyId',
        );
      }
      final sourceKinds = _capabilityStringSet(
        surface['mountSourceKindIds'],
        '$path render surface mountSourceKindIds',
      );
      final forbidden = _capabilityStringSet(
        surface['forbiddenRepresentationIds'],
        '$path render surface forbiddenRepresentationIds',
      );
      final factory = _capabilityObject(
        surface['factoryContract'],
        '$path render surface factoryContract',
      );
      String? factoryOutputRoleId;
      String? factoryLifecyclePhaseId;
      if (factory != null) {
        _validateCapabilityExactKeys(factory, const {
          'ownerRoleId',
          'inputBindings',
          'output',
          'emptyOutputPolicy',
        }, '$path render surface factoryContract');
        final inputBindings = _capabilityObjectList(
          factory['inputBindings'],
          '$path render surface factoryContract.inputBindings',
        );
        final inputSignatures = <String>[];
        for (final input in inputBindings ?? const <Map<String, Object?>>[]) {
          _validateCapabilityExactKeys(input, const {
            'roleId',
            'bindingKind',
            'bindingId',
            'required',
          }, '$path render surface factory input');
          final roleId = input['roleId'];
          final bindingKind = input['bindingKind'];
          final bindingId = input['bindingId'];
          if (roleId is String &&
              bindingKind is String &&
              bindingId is String) {
            inputSignatures.add(
              '$roleId:$bindingKind:$bindingId:${input['required']}',
            );
            if (roleId == 'surface_lifecycle_owner') {
              factoryLifecyclePhaseId = bindingId;
            }
          }
          final bindingExists = switch (bindingKind) {
            'field' => bindingId is String && fields.containsKey(bindingId),
            'resource' =>
              bindingId is String && resourceIds.contains(bindingId),
            'ownership_phase' =>
              bindingId is String && ownershipPhaseIds.contains(bindingId),
            _ => false,
          };
          if (!bindingExists || input['required'] != true) {
            errors.add(
              '$path render surface factory input 必须绑定已声明且必需的 field/resource/ownership phase',
            );
          }
        }
        inputSignatures.sort();
        final output = _capabilityObject(
          factory['output'],
          '$path render surface factoryContract.output',
        );
        if (output != null) {
          _validateCapabilityExactKeys(output, const {
            'roleId',
            'resourceId',
            'platformConformanceRoleId',
            'nullable',
            'freshInstancePerInvocation',
            'identityPolicy',
          }, '$path render surface factory output');
          factoryOutputRoleId = output['roleId'] is String
              ? output['roleId'] as String
              : null;
          if (!resourceIds.contains(output['resourceId']) ||
              output['resourceId'] != surface['resourceId'] ||
              output['nullable'] != false ||
              output['freshInstancePerInvocation'] != true) {
            errors.add(
              '$path render surface factory 必须输出 non-null fresh concrete surface resource',
            );
          }
          factorySignatures[id] =
              '${factory['ownerRoleId']}|${inputSignatures.join(',')}|'
              '${output['roleId']}:${output['resourceId']}:'
              '${output['platformConformanceRoleId']}:'
              '${output['nullable']}:${output['freshInstancePerInvocation']}:'
              '${output['identityPolicy']}|${factory['emptyOutputPolicy']}';
        }
      }
      final diagnosticPolicy = _capabilityObject(
        surface['diagnosticPolicy'],
        '$path render surface diagnosticPolicy',
      );
      if (diagnosticPolicy != null) {
        _validateCapabilityExactKeys(diagnosticPolicy, const {
          'id',
          'allowedRecordKindIds',
          'allowedFieldIds',
          'allowedStatusIds',
          'fieldValueSources',
          'valuePolicy',
          'redactionPolicy',
          'forbiddenDataIds',
          'exceptionPolicy',
        }, '$path render surface diagnosticPolicy');
        final recordKinds = _capabilityStringSet(
          diagnosticPolicy['allowedRecordKindIds'],
          '$path render surface diagnostic allowedRecordKindIds',
        );
        final allowedFields = _capabilityStringSet(
          diagnosticPolicy['allowedFieldIds'],
          '$path render surface diagnostic allowedFieldIds',
        );
        final allowedStatuses = _capabilityStringSet(
          diagnosticPolicy['allowedStatusIds'],
          '$path render surface diagnostic allowedStatusIds',
        );
        final fieldValueSources = _capabilityObjectList(
          diagnosticPolicy['fieldValueSources'],
          '$path render surface diagnostic fieldValueSources',
        );
        final forbiddenData = _capabilityStringSet(
          diagnosticPolicy['forbiddenDataIds'],
          '$path render surface diagnostic forbiddenDataIds',
        );
        if (diagnosticPolicy['id'] is String) {
          diagnosticPolicyIds[id] = diagnosticPolicy['id'] as String;
        }
        final seenValueSourceFields = <String>{};
        var valueSourcesValid = fieldValueSources != null;
        for (final source
            in fieldValueSources ?? const <Map<String, Object?>>[]) {
          _validateCapabilityExactKeys(source, const {
            'fieldId',
            'sourceKind',
            'reference',
            'allowedValueIds',
          }, '$path render surface diagnostic field value source');
          final fieldId = source['fieldId'];
          if (fieldId is! String || !seenValueSourceFields.add(fieldId)) {
            valueSourcesValid = false;
            continue;
          }
          final reference = _capabilityObject(
            source['reference'],
            '$path render surface diagnostic value reference',
          );
          if (reference != null) {
            _validateCapabilityExactKeys(reference, const {
              'scopeId',
              'collectionId',
              'valueMemberId',
            }, '$path render surface diagnostic value reference');
          }
          final allowedValues = _capabilityStringSet(
            source['allowedValueIds'],
            '$path render surface diagnostic allowedValueIds',
          );
          String? expectedSourceKind;
          String? expectedScopeId;
          String? expectedCollectionId;
          String? expectedValueMemberId;
          Set<String>? expectedAllowedValues;
          switch (fieldId) {
            case 'record_kind':
              expectedSourceKind = 'declared_enum';
              expectedScopeId = 'diagnostic_policy';
              expectedCollectionId = 'allowed_record_kind_ids';
              expectedValueMemberId = 'item';
              expectedAllowedValues = recordKinds;
            case 'operation_id':
              expectedSourceKind = 'capability_collection';
              expectedScopeId = 'capability_contract';
              expectedCollectionId = 'operation';
              expectedValueMemberId = 'id';
              expectedAllowedValues = operationIds;
            case 'lifecycle_state':
              expectedSourceKind = 'capability_collection';
              expectedScopeId = 'capability_contract';
              expectedCollectionId = 'state_machines';
              expectedValueMemberId = 'state_id';
              expectedAllowedValues = stateIds;
            case 'redacted_status':
              expectedSourceKind = 'declared_enum';
              expectedScopeId = 'diagnostic_policy';
              expectedCollectionId = 'allowed_status_ids';
              expectedValueMemberId = 'item';
              expectedAllowedValues = allowedStatuses;
            case 'stable_failure_id':
              expectedSourceKind = 'capability_collection';
              expectedScopeId = 'capability_contract';
              expectedCollectionId = 'failure';
              expectedValueMemberId = 'id';
              expectedAllowedValues = failureIds;
          }
          if (expectedAllowedValues == null ||
              source['sourceKind'] != expectedSourceKind ||
              reference == null ||
              reference['scopeId'] != expectedScopeId ||
              reference['collectionId'] != expectedCollectionId ||
              reference['valueMemberId'] != expectedValueMemberId ||
              allowedValues == null ||
              !_sameStringSet(allowedValues, expectedAllowedValues)) {
            valueSourcesValid = false;
          }
        }
        if (!_sameStringSet(
              seenValueSourceFields,
              allowedFields ?? const <String>{},
            ) ||
            !valueSourcesValid) {
          errors.add(
            '$path render surface diagnostic value source 必须逐字段绑定实际 Capability operation/state/failure 或声明 enum',
          );
        }
        if (recordKinds == null ||
            !_sameStringSet(recordKinds, allowedDiagnosticRecordKinds) ||
            allowedFields == null ||
            !_sameStringSet(allowedFields, allowedDiagnosticFields) ||
            allowedStatuses == null ||
            !_sameStringSet(allowedStatuses, allowedDiagnosticStatuses) ||
            diagnosticPolicy['valuePolicy'] !=
                'stable_enum_or_redacted_status_only' ||
            diagnosticPolicy['redactionPolicy'] !=
                'redact_before_record_creation' ||
            forbiddenData == null ||
            !_sameStringSet(forbiddenData, forbiddenDiagnosticData) ||
            diagnosticPolicy['exceptionPolicy'] !=
                'stable_failure_id_only_no_raw_exception') {
          errors.add(
            '$path render surface 日志只能包含稳定 enum/脱敏 status，且必须禁止实例、generation、内部资源、SDK 描述、路径与 raw exception',
          );
        }
      }
      if (sourceKinds != null) {
        final sortedSources = sourceKinds.toList()..sort();
        surfaceSignatures[id] =
            '${surface['resourceId']}|${surface['attachmentPolicyId']}|'
            '${surface['surfaceKind']}|${sortedSources.join(',')}';
      }
      if (!resourceIds.contains(surface['resourceId']) ||
          !attachmentIds.contains(surface['attachmentPolicyId']) ||
          surface['targetFieldId'] != 'render_target_adapter' ||
          surface['ownerGenerationFieldId'] != 'owner_generation' ||
          !(fields['render_target_adapter'] ?? '').startsWith(
            'callback_resource|true|false|',
          ) ||
          !(fields['owner_generation'] ?? '').startsWith(
            'integer|true|false|',
          )) {
        errors.add(
          '$path render surface 必须绑定既有 V2 attachment、目标 identity 与 owner generation',
        );
      }
      if (surface['consumerScope'] != 'native_consumer_only' ||
          surface['actualMountRequired'] != true ||
          surface['actualMountCapability'] !=
              'module_accesses_private_source_and_backing_target' ||
          surface['factoryPolicy'] !=
              'module_defined_concrete_surface_factory_non_empty' ||
          surface['identityPolicy'] !=
              'concrete_surface_instance_identity_not_token' ||
          surface['surfaceOwner'] != 'native_consumer' ||
          surface['sourceOwner'] != 'native_module' ||
          surface['rendererOwner'] != 'native_module' ||
          surface['bindingOwner'] != 'native_module' ||
          surface['cleanupOwner'] != 'native_module' ||
          surface['ownerAccessPolicy'] !=
              'outer_surface_lifecycle_only_no_backing_source_renderer_or_binding_access' ||
          !matchesSequence(surface['installSequenceIds'], installSequence) ||
          surface['mutationGate'] !=
              'validate_active_scope_target_identity_owner_generation_and_lifecycle_before_install_mutation_observer_or_player_callback' ||
          surface['passiveFramePolicy'] !=
              'framework_pipeline_without_synthetic_per_hardware_frame_callback' ||
          !matchesSequence(surface['revokeSequenceIds'], revokeSequence) ||
          !matchesSequence(
            surface['replacementSequenceIds'],
            replacementSequence,
          ) ||
          surface['cleanupExecution'] != 'exactly_once_per_active_binding' ||
          surface['staleMutationPolicy'] != 'drop_without_surface_mutation' ||
          surface['replacementPolicy'] !=
              'fresh_surface_binding_for_strictly_new_owner_generation' ||
          surface['crossRuntimeProjection'] != 'forbidden_native_only' ||
          forbidden == null ||
          !_sameStringSet(forbidden, forbiddenRepresentations)) {
        errors.add(
          '$path render surface 缺少 actual mount、owner/module 隔离、lifecycle gate、有序 revoke、stale generation 或 Native-only 约束',
        );
      }

      final implementations = _capabilityObjectList(
        surface['platformImplementations'],
        '$path render surface platformImplementations',
      );
      final seenPlatforms = <String>{};
      for (final implementation
          in implementations ?? const <Map<String, Object?>>[]) {
        _validateCapabilityExactKeys(implementation, const {
          'platform',
          'moduleProduct',
          'publicSurfaceType',
          'factoryInputType',
          'factoryOutputType',
          'factoryOutputConformanceId',
          'concreteSurfaceRequired',
          'actualMountTargetIds',
          'moduleOwnedRendererIds',
          'ownerAccessibleIds',
          'sourceAccessPolicy',
          'rendererAccessPolicy',
          'targetConformance',
          'mountBinding',
        }, '$path platform render surface implementation');
        final platform = implementation['platform'];
        if (platform is! String) {
          errors.add('$path platform render surface 必须声明 platform');
          continue;
        }
        if (!seenPlatforms.add(platform)) {
          errors.add('$path render surface policy $id 包含重复 platform：$platform');
          continue;
        }
        final mountTargets = _capabilityStringSet(
          implementation['actualMountTargetIds'],
          '$path render surface actualMountTargetIds',
        );
        final renderers = _capabilityStringSet(
          implementation['moduleOwnedRendererIds'],
          '$path render surface moduleOwnedRendererIds',
        );
        final ownerAccessible = _capabilityStringSet(
          implementation['ownerAccessibleIds'],
          '$path render surface ownerAccessibleIds',
        );
        final conformance = _capabilityObject(
          implementation['targetConformance'],
          '$path render surface targetConformance',
        );
        Set<String>? acceptedTargets;
        if (conformance != null) {
          _validateCapabilityExactKeys(conformance, const {
            'id',
            'closed',
            'factoryOutputType',
            'acceptedTargetKindIds',
            'requiredMountEndpointType',
            'targetOwnerRoleId',
            'arbitraryTargetPolicy',
          }, '$path render target conformance');
          acceptedTargets = _capabilityStringSet(
            conformance['acceptedTargetKindIds'],
            '$path render target acceptedTargetKindIds',
          );
        }
        final mountBinding = _capabilityObject(
          implementation['mountBinding'],
          '$path render surface mountBinding',
        );
        if (mountBinding != null) {
          _validateCapabilityExactKeys(mountBinding, const {
            'endpointType',
            'endpointVisibility',
            'endpointOwnerRoleId',
            'backingTargetOwnerRoleId',
            'sourceOwnerRoleId',
            'rendererOwnerRoleId',
            'bindingOwnerRoleId',
            'surfaceResourceId',
            'attachmentPolicyId',
            'factoryOutputRoleId',
            'targetConformanceId',
            'lifecycleOwnershipPhaseId',
            'ownerGenerationFieldId',
            'mountMutationPolicy',
          }, '$path render mount binding');
        }
        if (mountTargets != null && renderers != null) {
          final sortedTargets = mountTargets.toList()..sort();
          final sortedRenderers = renderers.toList()..sort();
          platformSignatures['$id|$platform'] =
              '${implementation['moduleProduct']}|'
              '${implementation['publicSurfaceType']}|'
              '${implementation['factoryInputType']}|'
              '${implementation['factoryOutputType']}|'
              '${implementation['factoryOutputConformanceId']}|'
              '${sortedTargets.join(',')}|${sortedRenderers.join(',')}';
        }
        final key = '$id|$platform';
        if (conformance != null && acceptedTargets != null) {
          final sortedAcceptedTargets = acceptedTargets.toList()..sort();
          conformanceSignatures[key] =
              '${conformance['id']}|${conformance['closed']}|'
              '${conformance['factoryOutputType']}|'
              '${sortedAcceptedTargets.join(',')}|'
              '${conformance['requiredMountEndpointType']}|'
              '${conformance['targetOwnerRoleId']}|'
              '${conformance['arbitraryTargetPolicy']}';
        }
        if (mountBinding != null) {
          mountBindingSignatures[key] =
              '${mountBinding['endpointType']}|'
              '${mountBinding['endpointVisibility']}|'
              '${mountBinding['endpointOwnerRoleId']}|'
              '${mountBinding['backingTargetOwnerRoleId']}|'
              '${mountBinding['sourceOwnerRoleId']}|'
              '${mountBinding['rendererOwnerRoleId']}|'
              '${mountBinding['bindingOwnerRoleId']}|'
              '${mountBinding['surfaceResourceId']}|'
              '${mountBinding['attachmentPolicyId']}|'
              '${mountBinding['factoryOutputRoleId']}|'
              '${mountBinding['targetConformanceId']}|'
              '${mountBinding['lifecycleOwnershipPhaseId']}|'
              '${mountBinding['ownerGenerationFieldId']}|'
              '${mountBinding['mountMutationPolicy']}';
        }
        final targetRelationshipValid =
            conformance != null &&
            mountBinding != null &&
            acceptedTargets != null &&
            mountTargets != null &&
            _sameStringSet(acceptedTargets, mountTargets) &&
            conformance['closed'] == true &&
            conformance['factoryOutputType'] ==
                implementation['factoryOutputType'] &&
            implementation['factoryOutputType'] ==
                implementation['publicSurfaceType'] &&
            conformance['id'] == implementation['factoryOutputConformanceId'] &&
            conformance['requiredMountEndpointType'] ==
                mountBinding['endpointType'] &&
            conformance['targetOwnerRoleId'] == 'native_module' &&
            conformance['arbitraryTargetPolicy'] == 'reject' &&
            mountBinding['endpointVisibility'] == 'module_internal' &&
            mountBinding['endpointOwnerRoleId'] == 'native_module' &&
            mountBinding['backingTargetOwnerRoleId'] == 'native_module' &&
            mountBinding['sourceOwnerRoleId'] == surface['sourceOwner'] &&
            mountBinding['rendererOwnerRoleId'] == surface['rendererOwner'] &&
            mountBinding['bindingOwnerRoleId'] == surface['bindingOwner'] &&
            mountBinding['surfaceResourceId'] == surface['resourceId'] &&
            mountBinding['attachmentPolicyId'] ==
                surface['attachmentPolicyId'] &&
            mountBinding['factoryOutputRoleId'] == factoryOutputRoleId &&
            mountBinding['targetConformanceId'] == conformance['id'] &&
            mountBinding['lifecycleOwnershipPhaseId'] ==
                factoryLifecyclePhaseId &&
            ownershipPhaseIds.contains(
              mountBinding['lifecycleOwnershipPhaseId'],
            ) &&
            mountBinding['ownerGenerationFieldId'] ==
                surface['ownerGenerationFieldId'] &&
            mountBinding['mountMutationPolicy'] ==
                'validate_gate_before_endpoint_mutation';
        if (implementation['concreteSurfaceRequired'] != true ||
            ownerAccessible == null ||
            !_sameStringSet(ownerAccessible, const {
              'concrete_outer_surface',
              'surface_lifecycle',
            }) ||
            implementation['sourceAccessPolicy'] != 'module_internal_only' ||
            implementation['rendererAccessPolicy'] != 'module_internal_only' ||
            !targetRelationshipValid) {
          errors.add(
            '$path 平台 render surface 必须通过 closed conformance 与 module-only endpoint 绑定 factory output、target、ownership 和 lifecycle',
          );
        }
      }
      if (!_sameStringSet(seenPlatforms, const {'android', 'ios'})) {
        errors.add('$path 每类 render surface 必须同时实现 Android 与 iOS');
      }
      _validateCapabilityDescription(surface, '$path render surface policy');
    }
    if (!_sameStringSet(
          surfaceSignatures.keys.toSet(),
          expectedSurfaceSignatures.keys.toSet(),
        ) ||
        expectedSurfaceSignatures.entries.any(
          (entry) => surfaceSignatures[entry.key] != entry.value,
        )) {
      errors.add('$path 必须精确声明 live/unconfirmed 两类 V3 render surface');
    }
    if (!_sameStringSet(
          platformSignatures.keys.toSet(),
          expectedPlatformSignatures.keys.toSet(),
        ) ||
        expectedPlatformSignatures.entries.any(
          (entry) => platformSignatures[entry.key] != entry.value,
        )) {
      errors.add('$path V3 render surface 的双平台 concrete renderer 组成不完整');
    }
    if (!_sameStringSet(
          factorySignatures.keys.toSet(),
          expectedFactorySignatures.keys.toSet(),
        ) ||
        expectedFactorySignatures.entries.any(
          (entry) => factorySignatures[entry.key] != entry.value,
        )) {
      errors.add(
        '$path V3 render surface factory 必须有受约束 input 与 non-null fresh concrete output',
      );
    }
    if (!_sameStringSet(
          diagnosticPolicyIds.keys.toSet(),
          expectedDiagnosticPolicyIds.keys.toSet(),
        ) ||
        expectedDiagnosticPolicyIds.entries.any(
          (entry) => diagnosticPolicyIds[entry.key] != entry.value,
        )) {
      errors.add('$path 每类 V3 render surface 必须声明唯一结构化脱敏日志策略');
    }
    if (!_sameStringSet(
          conformanceSignatures.keys.toSet(),
          expectedConformanceSignatures.keys.toSet(),
        ) ||
        expectedConformanceSignatures.entries.any(
          (entry) => conformanceSignatures[entry.key] != entry.value,
        )) {
      errors.add('$path V3 render target conformance 必须是双平台闭合集合');
    }
    if (!_sameStringSet(
          mountBindingSignatures.keys.toSet(),
          expectedMountBindingSignatures.keys.toSet(),
        ) ||
        expectedMountBindingSignatures.entries.any(
          (entry) => mountBindingSignatures[entry.key] != entry.value,
        )) {
      errors.add(
        '$path V3 mount binding 必须由 Module endpoint 绑定 backing target、factory output、ownership 与 lifecycle',
      );
    }
  }
}
