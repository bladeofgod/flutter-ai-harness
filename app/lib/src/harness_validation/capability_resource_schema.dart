part of '../harness_validator.dart';

/// Generic render surface, bounded copy, and streaming copy Schemas.
extension _HarnessCapabilityResourceSchema on _HarnessChecker {
  void _validateGenericRenderSurfaceSchema(
    Map<String, Object?> definitions,
    String path,
  ) {
    final renderSurface = _capabilityObject(
      definitions['renderSurfacePolicy'],
      '$path \$defs.renderSurfacePolicy',
    );
    if (renderSurface == null) {
      return;
    }
    final serialized = jsonEncode(renderSurface).toLowerCase();
    for (final forbiddenDomain in const {
      'media_capture',
      'camera',
      'thumbnail',
      'previewview',
      'uiview',
      'camerax',
      'avfoundation',
    }) {
      if (serialized.contains(forbiddenDomain)) {
        errors.add(
          '$path Base renderSurfacePolicy 不得写死领域或 Framework：$forbiddenDomain',
        );
      }
    }

    final nonMediaFixture = <String, Object?>{
      'id': 'diagnostic_dashboard_surface',
      'description': 'Mounts a module-owned diagnostic renderer.',
      'resourceId': 'dashboard_surface',
      'attachmentPolicyId': 'dashboard_attachment',
      'targetFieldId': 'dashboard_target',
      'ownerGenerationFieldId': 'owner_generation',
      'consumerScope': 'native_consumer_only',
      'surfaceKind': 'diagnostic_dashboard',
      'actualMountRequired': true,
      'actualMountCapability': 'module_mounts_private_renderer',
      'factoryPolicy': 'module_defined_factory',
      'identityPolicy': 'concrete_instance_identity',
      'surfaceOwner': 'native_consumer',
      'sourceOwner': 'native_module',
      'rendererOwner': 'native_module',
      'bindingOwner': 'native_module',
      'cleanupOwner': 'native_module',
      'ownerAccessPolicy': 'outer_surface_only',
      'factoryContract': <String, Object?>{
        'ownerRoleId': 'native_module',
        'inputBindings': <Object?>[
          <String, Object?>{
            'roleId': 'surface_owner',
            'bindingKind': 'ownership_phase',
            'bindingId': 'dashboard_surface_owner',
            'required': true,
          },
        ],
        'output': <String, Object?>{
          'roleId': 'surface_instance',
          'resourceId': 'dashboard_surface',
          'platformConformanceRoleId': 'closed_target_conformance',
          'nullable': false,
          'freshInstancePerInvocation': true,
          'identityPolicy': 'concrete_instance_identity',
        },
        'emptyOutputPolicy': 'reject',
      },
      'diagnosticPolicy': <String, Object?>{
        'id': 'diagnostic_surface_log_policy',
        'allowedRecordKindIds': <Object?>['mount_failed'],
        'allowedFieldIds': <Object?>['record_kind', 'redacted_status'],
        'allowedStatusIds': <Object?>['redacted_failure'],
        'fieldValueSources': <Object?>[
          <String, Object?>{
            'fieldId': 'record_kind',
            'sourceKind': 'declared_enum',
            'reference': <String, Object?>{
              'scopeId': 'diagnostic_policy',
              'collectionId': 'allowed_record_kind_ids',
              'valueMemberId': 'item',
            },
            'allowedValueIds': <Object?>['mount_failed'],
          },
          <String, Object?>{
            'fieldId': 'redacted_status',
            'sourceKind': 'declared_enum',
            'reference': <String, Object?>{
              'scopeId': 'diagnostic_policy',
              'collectionId': 'allowed_status_ids',
              'valueMemberId': 'item',
            },
            'allowedValueIds': <Object?>['redacted_failure'],
          },
        ],
        'valuePolicy': 'stable_enum_or_redacted_status_only',
        'redactionPolicy': 'redact_before_record_creation',
        'forbiddenDataIds': <Object?>['surface_instance', 'raw_exception'],
        'exceptionPolicy': 'stable_failure_id_only_no_raw_exception',
      },
      'platformImplementations': <Object?>[
        <String, Object?>{
          'platform': 'android',
          'moduleProduct': 'diagnostic_android',
          'publicSurfaceType': 'DiagnosticSurface',
          'factoryInputType': 'DiagnosticSurfaceOwner',
          'factoryOutputType': 'DiagnosticSurface',
          'factoryOutputConformanceId': 'diagnostic_target_conformance',
          'concreteSurfaceRequired': true,
          'actualMountTargetIds': <Object?>['dashboard_target'],
          'moduleOwnedRendererIds': <Object?>['dashboard_renderer'],
          'ownerAccessibleIds': <Object?>['outer_surface'],
          'sourceAccessPolicy': 'module_internal_only',
          'rendererAccessPolicy': 'module_internal_only',
          'targetConformance': <String, Object?>{
            'id': 'diagnostic_target_conformance',
            'closed': true,
            'factoryOutputType': 'DiagnosticSurface',
            'acceptedTargetKindIds': <Object?>['dashboard_target'],
            'requiredMountEndpointType': 'DiagnosticMountEndpoint',
            'targetOwnerRoleId': 'native_module',
            'arbitraryTargetPolicy': 'reject',
          },
          'mountBinding': <String, Object?>{
            'endpointType': 'DiagnosticMountEndpoint',
            'endpointVisibility': 'module_internal',
            'endpointOwnerRoleId': 'native_module',
            'backingTargetOwnerRoleId': 'native_module',
            'sourceOwnerRoleId': 'native_module',
            'rendererOwnerRoleId': 'native_module',
            'bindingOwnerRoleId': 'native_module',
            'surfaceResourceId': 'dashboard_surface',
            'attachmentPolicyId': 'dashboard_attachment',
            'factoryOutputRoleId': 'surface_instance',
            'targetConformanceId': 'diagnostic_target_conformance',
            'lifecycleOwnershipPhaseId': 'dashboard_surface_owner',
            'ownerGenerationFieldId': 'owner_generation',
            'mountMutationPolicy': 'validate_before_mutation',
          },
        },
      ],
      'mountSourceKindIds': <Object?>['diagnostic_snapshot'],
      'installSequenceIds': <Object?>['validate_scope', 'mount_renderer'],
      'mutationGate': 'validate_before_mutation',
      'passiveFramePolicy': 'framework_pipeline',
      'revokeSequenceIds': <Object?>['invalidate_gate', 'detach_renderer'],
      'replacementSequenceIds': <Object?>[
        'advance_generation',
        'detach_renderer',
        'mount_renderer',
      ],
      'cleanupExecution': 'exactly_once',
      'staleMutationPolicy': 'drop',
      'replacementPolicy': 'fresh_generation',
      'crossRuntimeProjection': 'forbidden',
      'forbiddenRepresentationIds': <Object?>['untyped_object'],
    };
    if (!_matchesCapabilitySchemaValue(
      nonMediaFixture,
      renderSurface,
      definitions,
    )) {
      errors.add('$path Base renderSurfacePolicy 无法表达非媒体平台 surface 正例');
    }
  }

  void _validateGenericBoundedCopySchema(
    Map<String, Object?> definitions,
    String path,
  ) {
    final boundedCopy = _capabilityObject(
      definitions['boundedCopyPolicy'],
      '$path \$defs.boundedCopyPolicy',
    );
    if (boundedCopy == null) {
      return;
    }
    final serialized = jsonEncode(boundedCopy).toLowerCase();
    for (final forbiddenRole in const {
      'pixelwidth',
      'pixelheight',
      'orientationfield',
      'sampletime',
      'poster',
      'maxpixeledge',
      'contenttypefield',
      'mediatype',
      'thumbnail',
    }) {
      if (serialized.contains(forbiddenRole)) {
        errors.add('$path Base boundedCopyPolicy 不得强制媒体角色：$forbiddenRole');
      }
    }

    final nonMediaFixture = <String, Object?>{
      'id': 'bounded_diagnostic_export',
      'description': 'Exports a bounded redacted diagnostic text copy.',
      'operationId': 'read_diagnostic_excerpt',
      'roleBindings': <Object?>[
        <String, Object?>{
          'roleId': 'source_resource',
          'bindingKind': 'resource',
          'bindingId': 'diagnostic_buffer',
        },
        <String, Object?>{
          'roleId': 'result_copy',
          'bindingKind': 'resource',
          'bindingId': 'diagnostic_excerpt',
        },
        <String, Object?>{
          'roleId': 'module_scope',
          'bindingKind': 'scope',
          'bindingId': 'module_instance',
        },
      ],
      'preconditions': <Object?>[],
      'bounds': <Object?>[
        <String, Object?>{
          'id': 'excerpt_byte_bound',
          'roleId': 'result_copy',
          'minimum': 1,
          'maximum': 4096,
          'boundaryRoleId': null,
          'enforcement': 'verify_before_commit',
        },
      ],
      'transforms': <Object?>[
        <String, Object?>{
          'id': 'redact_diagnostic_text',
          'inputRoleIds': <Object?>['source_resource'],
          'outputRoleIds': <Object?>['result_copy'],
          'guaranteeIds': <Object?>['remove_sensitive_values'],
        },
      ],
      'ownershipTransfer': <String, Object?>{
        'initialOwnerRoleId': 'source_resource',
        'transferAtId': 'atomic_result_commit',
        'transferredOwnerRoleId': 'result_copy',
        'atomic': true,
        'postTransferPolicy': 'caller_copy_independent',
      },
      'execution': <String, Object?>{
        'preAccessRegistration': <String, Object?>{
          'managedRoleId': 'source_resource',
          'beforeAccessRoleId': 'source_resource',
          'required': true,
        },
        'concurrencyBounds': <Object?>[
          <String, Object?>{'scopeRoleId': 'module_scope', 'maximum': 1},
        ],
        'workBudgets': <Object?>[
          <String, Object?>{
            'id': 'excerpt_memory_budget',
            'scopeRoleId': 'module_scope',
            'unitId': 'byte',
            'maximum': 8192,
            'enforcement': 'reject_before_budget_exceeded',
          },
        ],
        'sourceReductionPolicy': 'stream_before_full_materialization',
        'overloadFailureId': 'resource_overloaded',
      },
      'raceArbitration': <String, Object?>{
        'linearizationPoint': 'atomic_terminal_outcome_commit',
        'winnerPolicy': 'first_terminal_trigger_wins',
        'outcomeDelivery': 'exactly_once',
        'cleanupExecution': 'exactly_once_for_non_success_winner',
        'successFinalizationExecution': 'exactly_once_before_result_delivery',
        'successCommitEffect': 'caller_copy_independent',
        'failureCleanupSequenceIds': <Object?>['discard_partial_copy'],
        'successFinalizationSequenceIds': <Object?>[
          'close_source_access',
          'preserve_caller_copy',
        ],
        'triggerPolicies': <Object?>[
          <String, Object?>{
            'triggerKind': 'commit',
            'triggerId': 'result_commit',
            'outcomeKind': 'result',
            'outcomeId': 'diagnostic_excerpt',
            'sequenceKind': 'success_finalization',
            'sequenceIds': <Object?>[
              'close_source_access',
              'preserve_caller_copy',
            ],
          },
        ],
      },
      'privacyPolicyIds': <Object?>['redact_sensitive_values'],
      'forbiddenRepresentationIds': <Object?>['unbounded_source'],
      'backendDetailsPolicy': 'redact_backend_details',
    };
    if (!_matchesCapabilitySchemaValue(
      nonMediaFixture,
      boundedCopy,
      definitions,
    )) {
      errors.add('$path Base boundedCopyPolicy 无法表达非媒体 bounded-copy 正例');
    }
  }

  void _validateGenericStreamingCopySchema(
    Map<String, Object?> definitions,
    String path,
  ) {
    final streamingCopy = _capabilityObject(
      definitions['streamingCopyPolicy'],
      '$path \$defs.streamingCopyPolicy',
    );
    if (streamingCopy == null) {
      return;
    }
    final serialized = jsonEncode(streamingCopy).toLowerCase();
    for (final forbiddenDomain in const {
      'media_capture',
      'media_handle',
      'image_jpeg',
      'video_mp4',
      '52428800',
      '262144',
    }) {
      if (serialized.contains(forbiddenDomain)) {
        errors.add(
          '$path Base streamingCopyPolicy 不得写死领域字段或预算：$forbiddenDomain',
        );
      }
    }

    final nonMediaFixture = <String, Object?>{
      'id': 'bounded_diagnostic_stream',
      'description': 'Streams a bounded diagnostic archive to a typed sink.',
      'operationId': 'copy_diagnostic_archive',
      'roleBindings': <Object?>[
        <String, Object?>{
          'roleId': 'source_resource',
          'bindingKind': 'resource',
          'bindingId': 'diagnostic_archive',
        },
        <String, Object?>{
          'roleId': 'sink_capability',
          'bindingKind': 'field',
          'bindingId': 'diagnostic_sink',
        },
        <String, Object?>{
          'roleId': 'job',
          'bindingKind': 'resource',
          'bindingId': 'diagnostic_export_job',
        },
        <String, Object?>{
          'roleId': 'buffer',
          'bindingKind': 'resource',
          'bindingId': 'diagnostic_export_buffer',
        },
      ],
      'preconditions': <Object?>[],
      'sourceRepresentations': <Object?>[
        <String, Object?>{
          'sourceValueId': 'diagnostic_archive',
          'formatId': 'compressed_archive',
          'contentType': 'application/x-diagnostic-archive',
        },
      ],
      'bounds': <Object?>[
        <String, Object?>{
          'id': 'stream_bound',
          'roleId': 'buffer',
          'minimum': 1,
          'maximum': 4096,
          'boundaryRoleId': null,
          'enforcement': 'verify_before_write',
        },
      ],
      'sinkProtocol': <String, Object?>{
        'sinkRoleId': 'sink_capability',
        'consumerScope': 'native_call_only',
        'serializationPolicy': 'forbidden',
        'registryStoragePolicy': 'forbidden',
        'methods': <Object?>[
          <String, Object?>{
            'id': 'begin_sink',
            'phase': 'begin',
            'cardinality': 'once',
            'payloadRoleIds': <Object?>[],
          },
          <String, Object?>{
            'id': 'write_sink',
            'phase': 'write',
            'cardinality': 'zero_or_more',
            'payloadRoleIds': <Object?>['buffer'],
          },
          <String, Object?>{
            'id': 'commit_sink',
            'phase': 'commit',
            'cardinality': 'success_once',
            'payloadRoleIds': <Object?>[],
          },
          <String, Object?>{
            'id': 'abort_sink',
            'phase': 'abort',
            'cardinality': 'failure_once',
            'payloadRoleIds': <Object?>[],
          },
        ],
        'invocationOrderIds': <Object?>[
          'begin_sink',
          'write_sink',
          'commit_or_abort',
        ],
        'sequentialWrites': true,
        'terminalExclusivity': 'commit_xor_abort',
        'cancellationAware': true,
        'cancellationConvergenceSeconds': 3,
      },
      'execution': <String, Object?>{
        'reservationRoleIds': <Object?>['job', 'buffer'],
        'beforeAccessRoleIds': <Object?>['source_resource', 'sink_capability'],
        'atomicReservation': true,
        'capacityPolicy': 'reject_before_access',
        'concurrencyBounds': <Object?>[
          <String, Object?>{'scopeRoleId': 'job', 'maximum': 1},
        ],
        'workBudgets': <Object?>[
          <String, Object?>{
            'id': 'buffer_budget',
            'scopeRoleId': 'job',
            'unitId': 'byte',
            'maximum': 4096,
            'enforcement': 'reject_before_allocation',
          },
        ],
        'deadlineSeconds': 10,
        'deadlineStartId': 'reservation_committed',
        'cancellationPolicy': 'cooperative',
        'lateResultPolicy': 'drop',
        'lengthCheckIds': <Object?>['before_copy', 'before_commit'],
        'fullBufferingPolicy': 'forbidden',
        'overloadFailureId': 'diagnostic_overloaded',
      },
      'terminalPolicy': <String, Object?>{
        'linearizationPoint': 'terminal_commit',
        'winnerPolicy': 'first_wins',
        'outcomeDelivery': 'exactly_once',
        'successSinkActionId': 'commit_sink',
        'failureSinkActionId': 'abort_sink',
        'successSinkActionCardinality': 'exactly_once',
        'failureSinkActionCardinality': 'exactly_once_after_begin',
        'terminalExclusivity': 'commit_xor_abort',
        'failureCleanupSequenceIds': <Object?>['abort_sink', 'release_job'],
        'successFinalizationSequenceIds': <Object?>[
          'commit_sink',
          'release_job',
        ],
      },
      'failureBehaviors': <Object?>[
        <String, Object?>{
          'failureId': 'diagnostic_write_failed',
          'recoverable': true,
          'terminal': false,
          'triggerIds': <Object?>['sink_write_failed'],
          'raceWinnerId': 'sink_failure',
          'sinkActionId': 'abort_after_begin',
          'sourceLeaseEffect': 'unchanged',
          'detailsPolicy': 'redacted',
        },
      ],
      'successResultId': 'diagnostic_exported',
      'successResultFieldIds': <Object?>['byte_length'],
      'sourceLeasePolicy': 'unchanged',
      'privacyPolicyIds': <Object?>['redact_diagnostics'],
      'forbiddenRepresentationIds': <Object?>['path'],
      'backendDetailsPolicy': 'redact_backend_details',
    };
    if (!_matchesCapabilitySchemaValue(
      nonMediaFixture,
      streamingCopy,
      definitions,
    )) {
      errors.add('$path Base streamingCopyPolicy 无法表达非媒体 bounded stream 正例');
    }
  }
}
