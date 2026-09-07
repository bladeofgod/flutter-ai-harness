part of '../harness_validator.dart';

/// Wire Schema structure and approved shape.
extension _HarnessWireSchema on _HarnessChecker {
  void _validateWireSchema(Map<String, Object?> schema, String path) {
    const expectedDigest =
        'bbbd0bb192b3f329b1736fed0570a5d057489386e462ce36779ccf7d11f541ab';
    if (calculateImplementationDigest(root, [path]) != expectedDigest) {
      errors.add('$path 的完整 Version 3 Schema 摘要不匹配');
    }
    _validateCapabilityExactKeys(schema, const {
      r'$schema',
      r'$id',
      'title',
      'description',
      'type',
      'additionalProperties',
      'required',
      'properties',
      r'$defs',
    }, '$path 根节点');
    if (schema[r'$schema'] != 'https://json-schema.org/draft/2020-12/schema' ||
        schema[r'$id'] != 'urn:flutter-ai-harness:schema:bridge-wire:2') {
      errors.add('$path 必须使用固定 Draft 2020-12 Schema 与稳定 \$id');
    }
    if (schema['type'] != 'object' || schema['additionalProperties'] != false) {
      errors.add('$path 根节点必须拒绝未知字段');
    }
    const fields = {
      r'$schema',
      'contractId',
      'wireVersion',
      'capability',
      'payloadKeyStyle',
      'channels',
      'fieldMappings',
      'transportConstraints',
      'payloads',
      'failurePayloads',
      'methods',
      'failureDelivery',
      'events',
      'asyncFailures',
      'errors',
      'errorDetailFields',
      'coverage',
      'platform',
      'lifecycle',
      'security',
      'changeLog',
    };
    const propertiesFields = {...fields, 'transferStore', 'codeGeneration'};
    final required = _capabilityStringSet(schema['required'], '$path required');
    final properties = _capabilityObject(
      schema['properties'],
      '$path properties',
    );
    if (required != null && !_sameStringSet(required, fields)) {
      errors.add('$path required 必须精确声明 Wire 顶层字段');
    }
    if (properties != null &&
        !_sameStringSet(properties.keys.toSet(), propertiesFields)) {
      errors.add('$path properties 必须精确声明 Wire 顶层字段');
    }
    final definitions = _capabilityObject(schema[r'$defs'], '$path \$defs');
    final codeGeneration = definitions == null
        ? null
        : _capabilityObject(
            definitions['codeGeneration'],
            '$path codeGeneration',
          );
    final generatedReferences = definitions == null
        ? null
        : _capabilityObject(
            definitions['generatedContractReferences'],
            '$path generatedContractReferences',
          );
    final manualReference = definitions == null
        ? null
        : _capabilityObject(
            definitions['manualContractReference'],
            '$path manualContractReference',
          );
    if (codeGeneration?['type'] != 'object' ||
        codeGeneration?['additionalProperties'] != false ||
        generatedReferences?['type'] != 'object' ||
        generatedReferences?['additionalProperties'] != false ||
        manualReference?['type'] != 'object' ||
        manualReference?['additionalProperties'] != false) {
      errors.add('$path Base codeGeneration manifest 与引用必须是闭合 object');
    }
    final fieldMapping = definitions == null
        ? null
        : _capabilityObject(definitions['fieldMapping'], '$path fieldMapping');
    final fieldMappingProperties = _capabilityObject(
      fieldMapping?['properties'],
      '$path fieldMapping.properties',
    );
    final wireType = _capabilityObject(
      fieldMappingProperties?['wireType'],
      '$path fieldMapping.wireType',
    );
    final wireTypes = _capabilityStringSet(
      wireType?['enum'],
      '$path fieldMapping.wireType.enum',
    );
    if (wireTypes == null ||
        !_sameStringSet(wireTypes, const {
          'bool',
          'bytes',
          'double',
          'int',
          'string',
          'list_bool',
          'list_double',
          'list_int',
          'list_string',
        })) {
      errors.add('$path Base field mapping 必须声明受支持的 Channel bytes 类型');
    }
    final method = definitions == null
        ? null
        : _capabilityObject(definitions['method'], '$path method');
    final methodVariants = _capabilityObjectList(
      method?['oneOf'],
      '$path method.oneOf',
    );
    final variantRefs = methodVariants
        ?.map((entry) => entry[r'$ref'])
        .whereType<String>()
        .toSet();
    if (variantRefs == null ||
        !_sameStringSet(variantRefs, const {
          '#/\$defs/directMethod',
          '#/\$defs/adapterMethod',
          '#/\$defs/presentationMethod',
        }) ||
        definitions?['directMethod'] is! Map<String, Object?> ||
        definitions?['adapterMethod'] is! Map<String, Object?> ||
        definitions?['presentationMethod'] is! Map<String, Object?> ||
        definitions?['presentationPolicy'] is! Map<String, Object?> ||
        definitions?['presentationSlotPolicy'] is! Map<String, Object?> ||
        definitions?['ownerLifecyclePolicy'] is! Map<String, Object?> ||
        definitions?['presentationTerminalOutcome'] is! Map<String, Object?>) {
      errors.add(
        '$path Base method 必须通用地区分 direct、adapter operation 与 presentation',
      );
    }
    final coverage = definitions == null
        ? null
        : _capabilityObject(definitions['coverage'], '$path coverage');
    final coverageRequired = _capabilityStringSet(
      coverage?['required'],
      '$path coverage.required',
    );
    if (coverageRequired != null &&
        !_sameStringSet(coverageRequired, const {
          'operations',
          'results',
          'events',
          'failures',
          'resources',
          'ownershipScopes',
          'nativeInputs',
          'nativeArtifacts',
        })) {
      errors.add(
        '$path Base coverage 必须包含 resource、ownership scope 与 Native artifact 类别',
      );
    }
    final nativeArtifactCoverage = definitions == null
        ? null
        : _capabilityObject(
            definitions['nativeArtifactCoverageEntry'],
            '$path nativeArtifactCoverageEntry',
          );
    final nativeInputCoverage = definitions == null
        ? null
        : _capabilityObject(
            definitions['nativeInputCoverageEntry'],
            '$path nativeInputCoverageEntry',
          );
    if (nativeInputCoverage == null) {
      errors.add('$path Base coverage 必须结构化描述 Native-only input binding');
    }
    if (nativeArtifactCoverage == null) {
      errors.add('$path Base coverage 必须用领域中立结构描述 Native-only artifact');
    } else {
      _validateCapabilityExactKeys(nativeArtifactCoverage, const {
        'type',
        'additionalProperties',
        'required',
        'properties',
      }, '$path nativeArtifactCoverageEntry');
      final required = _capabilityStringSet(
        nativeArtifactCoverage['required'],
        '$path nativeArtifactCoverageEntry.required',
      );
      final properties = _capabilityObject(
        nativeArtifactCoverage['properties'],
        '$path nativeArtifactCoverageEntry.properties',
      );
      const expectedFields = {
        'capabilityId',
        'artifactKind',
        'ownerPolicyId',
        'platform',
        'disposition',
        'wireId',
        'reason',
      };
      if (nativeArtifactCoverage['type'] != 'object' ||
          nativeArtifactCoverage['additionalProperties'] != false ||
          required == null ||
          !_sameStringSet(required, expectedFields) ||
          properties == null ||
          !_sameStringSet(properties.keys.toSet(), expectedFields)) {
        errors.add('$path Base Native artifact coverage 字段必须闭合');
      }
      final wireIdSchema = _capabilityObject(
        properties?['wireId'],
        '$path nativeArtifactCoverageEntry.wireId',
      );
      if (!_wireJsonEquals(wireIdSchema, const {'type': 'null'})) {
        errors.add('$path Base Native artifact wireId 必须固定为 null');
      }
      final reasonSchema = _capabilityObject(
        properties?['reason'],
        '$path nativeArtifactCoverageEntry.reason',
      );
      if (!_wireJsonEquals(reasonSchema, const {
        r'$ref': r'#/$defs/nonEmptyString',
      })) {
        errors.add('$path Base Native artifact reason 必须引用 nonEmptyString');
      }
    }
    final lifecycle = definitions == null
        ? null
        : _capabilityObject(
            definitions['lifecycleContract'],
            '$path lifecycleContract',
          );
    final lifecycleRequired = _capabilityStringSet(
      lifecycle?['required'],
      '$path lifecycleContract.required',
    );
    if (lifecycleRequired != null &&
        !_sameStringSet(lifecycleRequired, const {
          'requestEnvelope',
          'resultEnvelope',
          'methodCompletion',
          'callbackThread',
        })) {
      errors.add('$path Base lifecycle 不得强制 Event/Failure/Session/资源边界');
    }
    final boundary = definitions == null
        ? null
        : _capabilityObject(
            definitions['boundaryPolicy'],
            '$path boundaryPolicy',
          );
    final boundaryRequired = _capabilityStringSet(
      boundary?['required'],
      '$path boundaryPolicy.required',
    );
    if (boundaryRequired != null &&
        !_sameStringSet(boundaryRequired, const {
          'id',
          'description',
          'actions',
        })) {
      errors.add('$path Base boundary 只能要求通用 ID、说明和 action 集合');
    }
  }
}
