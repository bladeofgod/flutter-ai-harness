part of '../harness_validator.dart';

/// Capability Schema structure, references, and recursive value matching.
extension _HarnessCapabilitySchema on _HarnessChecker {
  void _validateCapabilitySchema(Map<String, Object?> schema, String path) {
    const expectedSchemaDigest =
        'fc491641bbdf5abb3e4ad73ab2888766da1745f2b6f32d0519785169c7be276e';
    final schemaDigest = calculateImplementationDigest(root, [path]);
    if (schemaDigest != expectedSchemaDigest) {
      errors.add('$path 的完整 Version 4 Schema 摘要不匹配');
    }
    const fields = {
      r'$schema',
      'contractId',
      'capabilityVersion',
      'versionHistory',
      'platform',
      'operation',
      'field',
      'request',
      'result',
      'event',
      'stateMachines',
      'failure',
      'permission',
      'lifecycle',
      'resourcePolicy',
    };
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
    if (schema[r'$schema'] != 'https://json-schema.org/draft/2020-12/schema') {
      errors.add('$path 必须使用 JSON Schema Draft 2020-12');
    }
    if (schema[r'$id'] != 'urn:flutter-ai-harness:schema:native-capability:4') {
      errors.add('$path 必须使用稳定的非网络 \$id');
    }
    if (schema['type'] != 'object' || schema['additionalProperties'] != false) {
      errors.add('$path 根节点必须是拒绝未知字段的 object schema');
    }
    final required = _capabilityStringSet(schema['required'], '$path required');
    if (required != null && !_sameStringSet(required, fields)) {
      errors.add('$path required 必须精确声明 Capability 顶层字段');
    }
    final properties = _capabilityObject(
      schema['properties'],
      '$path properties',
    );
    if (properties != null &&
        !_sameStringSet(properties.keys.toSet(), fields)) {
      errors.add('$path properties 必须精确声明 Capability 顶层字段');
    }
    final definitions = _capabilityObject(schema[r'$defs'], '$path \$defs');
    const requiredDefinitions = {
      'stableId',
      'semanticEntry',
      'versionEntry',
      'platformContract',
      'platformDifference',
      'operation',
      'operationValidFrom',
      'dataShape',
      'field',
      'fieldValidation',
      'conditionalRule',
      'stateMachine',
      'state',
      'transition',
      'emission',
      'failure',
      'permissionContract',
      'permissionResource',
      'lifecycleContract',
      'resourcePolicy',
      'resource',
      'ownershipPhase',
      'handlePolicy',
      'leasePolicy',
      'attachmentPolicy',
      'renderSurfacePolicy',
      'platformRenderSurface',
      'renderSurfaceFactoryContract',
      'renderSurfaceFactoryInput',
      'renderSurfaceFactoryOutput',
      'renderSurfaceDiagnosticPolicy',
      'diagnosticFieldValueSource',
      'diagnosticValueReference',
      'renderTargetConformance',
      'renderMountBinding',
      'boundedCopyPolicy',
      'roleBinding',
      'preconditionPolicy',
      'boundPolicy',
      'transformPolicy',
      'ownershipTransferPolicy',
      'executionPolicy',
      'preAccessRegistrationPolicy',
      'concurrencyBound',
      'workBudget',
      'raceArbitrationPolicy',
      'raceTriggerPolicy',
      'streamingCopyPolicy',
      'streamingSourceRepresentation',
      'streamingSinkProtocol',
      'streamingSinkMethod',
      'streamingExecutionPolicy',
      'streamingTerminalPolicy',
      'streamingFailureBehavior',
      'cleanupRule',
    };
    if (definitions != null &&
        !_sameStringSet(definitions.keys.toSet(), requiredDefinitions)) {
      errors.add('$path \$defs 必须精确声明受约束的 Capability 结构');
    }
    if (definitions?['stableId'] case final Map<String, Object?> stableId) {
      if (stableId['pattern'] != r'^[a-z][a-z0-9_]*$') {
        errors.add('$path 必须用固定 pattern 约束稳定语义 ID');
      }
    } else {
      errors.add('$path 缺少 stableId 定义');
    }
    if (properties != null) {
      _validateCapabilitySchemaPropertyRef(
        properties,
        'contractId',
        '#/\$defs/stableId',
        path,
      );
      for (final entry in const {
        'platform': '#/\$defs/platformContract',
        'permission': '#/\$defs/permissionContract',
        'lifecycle': '#/\$defs/lifecycleContract',
        'resourcePolicy': '#/\$defs/resourcePolicy',
      }.entries) {
        _validateCapabilitySchemaPropertyRef(
          properties,
          entry.key,
          entry.value,
          path,
        );
      }
      for (final entry in const {
        'versionHistory': '#/\$defs/versionEntry',
        'operation': '#/\$defs/operation',
        'field': '#/\$defs/field',
        'request': '#/\$defs/dataShape',
        'result': '#/\$defs/dataShape',
        'event': '#/\$defs/dataShape',
        'stateMachines': '#/\$defs/stateMachine',
        'failure': '#/\$defs/failure',
      }.entries) {
        _validateCapabilitySchemaArrayItemRef(
          properties,
          entry.key,
          entry.value,
          path,
        );
      }
    }
    if (definitions != null) {
      final field = _capabilityObject(
        definitions['field'],
        '$path \$defs.field',
      );
      final dataShape = _capabilityObject(
        definitions['dataShape'],
        '$path \$defs.dataShape',
      );
      final dataShapeProperties = dataShape == null
          ? null
          : _capabilityObject(
              dataShape['properties'],
              '$path \$defs.dataShape.properties',
            );
      final dataShapeFields = dataShapeProperties == null
          ? null
          : _capabilityObject(
              dataShapeProperties['fieldIds'],
              '$path \$defs.dataShape.fieldIds',
            );
      final dataShapeFieldItems = dataShapeFields == null
          ? null
          : _capabilityObject(
              dataShapeFields['items'],
              '$path \$defs.dataShape.fieldIds.items',
            );
      if (dataShapeFields?['type'] != 'array' ||
          dataShapeFields?.containsKey('minItems') == true ||
          dataShapeFieldItems?[r'$ref'] != '#/\$defs/stableId') {
        errors.add('$path 的 dataShape.fieldIds 必须是允许空值的稳定 ID 数组');
      }
      final fieldProperties = field == null
          ? null
          : _capabilityObject(
              field['properties'],
              '$path \$defs.field.properties',
            );
      final valueType = fieldProperties == null
          ? null
          : _capabilityObject(
              fieldProperties['valueType'],
              '$path \$defs.field.valueType',
            );
      final valueTypes = _capabilityStringSet(
        valueType?['enum'],
        '$path \$defs.field.valueType.enum',
      );
      const expectedValueTypes = {
        'boolean',
        'decimal',
        'enum',
        'integer',
        'bounded_copy',
        'callback_resource',
        'opaque_id',
        'sink_capability',
        'scoped_read_access',
        'string',
        'string_list',
        'timestamp',
      };
      if (valueTypes != null &&
          !_sameStringSet(valueTypes, expectedValueTypes)) {
        errors.add('$path 的 field.valueType enum 与能力类型快照不一致');
      }

      final transition = _capabilityObject(
        definitions['transition'],
        '$path \$defs.transition',
      );
      final transitionProperties = transition == null
          ? null
          : _capabilityObject(
              transition['properties'],
              '$path \$defs.transition.properties',
            );
      final triggerKind = transitionProperties == null
          ? null
          : _capabilityObject(
              transitionProperties['triggerKind'],
              '$path \$defs.transition.triggerKind',
            );
      final triggerKinds = _capabilityStringSet(
        triggerKind?['enum'],
        '$path \$defs.transition.triggerKind.enum',
      );
      if (triggerKinds != null &&
          !_sameStringSet(triggerKinds, const {'operation', 'lifecycle'})) {
        errors.add('$path 的 transition.triggerKind enum 不完整');
      }
      final outcome = transitionProperties == null
          ? null
          : _capabilityObject(
              transitionProperties['outcome'],
              '$path \$defs.transition.outcome',
            );
      final outcomes = _capabilityStringSet(
        outcome?['enum'],
        '$path \$defs.transition.outcome.enum',
      );
      if (outcomes != null &&
          !_sameStringSet(outcomes, const {
            'success',
            'cancelled',
            'failure',
            'expired',
          })) {
        errors.add('$path 的 transition.outcome enum 不完整');
      }

      final operation = _capabilityObject(
        definitions['operation'],
        '$path \$defs.operation',
      );
      final operationProperties = operation == null
          ? null
          : _capabilityObject(
              operation['properties'],
              '$path \$defs.operation.properties',
            );
      final validFrom = operationProperties == null
          ? null
          : _capabilityObject(
              operationProperties['validFrom'],
              '$path \$defs.operation.validFrom',
            );
      final validFromItems = validFrom == null
          ? null
          : _capabilityObject(
              validFrom['items'],
              '$path \$defs.operation.validFrom.items',
            );
      if (validFrom?['uniqueItems'] != true ||
          validFromItems?[r'$ref'] != '#/\$defs/operationValidFrom') {
        errors.add('$path 的 operation.validFrom 必须引用受约束定义并拒绝重复');
      }
      final stateMachine = _capabilityObject(
        definitions['stateMachine'],
        '$path \$defs.stateMachine',
      );
      final machineProperties = stateMachine == null
          ? null
          : _capabilityObject(
              stateMachine['properties'],
              '$path \$defs.stateMachine.properties',
            );
      final transitions = machineProperties == null
          ? null
          : _capabilityObject(
              machineProperties['transitions'],
              '$path \$defs.stateMachine.transitions',
            );
      final transitionItems = transitions == null
          ? null
          : _capabilityObject(
              transitions['items'],
              '$path \$defs.stateMachine.transitions.items',
            );
      if (transitions?['uniqueItems'] != true ||
          transitionItems?[r'$ref'] != '#/\$defs/transition') {
        errors.add('$path 的 state transitions 必须引用受约束定义并拒绝重复');
      }
      final resourcePolicy = _capabilityObject(
        definitions['resourcePolicy'],
        '$path \$defs.resourcePolicy',
      );
      final resourcePolicyProperties = resourcePolicy == null
          ? null
          : _capabilityObject(
              resourcePolicy['properties'],
              '$path \$defs.resourcePolicy.properties',
            );
      final renderSurfaces = resourcePolicyProperties == null
          ? null
          : _capabilityObject(
              resourcePolicyProperties['renderSurfaces'],
              '$path \$defs.resourcePolicy.renderSurfaces',
            );
      final renderSurfaceItems = renderSurfaces == null
          ? null
          : _capabilityObject(
              renderSurfaces['items'],
              '$path \$defs.resourcePolicy.renderSurfaces.items',
            );
      if (renderSurfaces?['type'] != 'array' ||
          renderSurfaces?['uniqueItems'] != true ||
          renderSurfaceItems?[r'$ref'] != '#/\$defs/renderSurfacePolicy') {
        errors.add('$path 的 resourcePolicy.renderSurfaces 必须引用通用受约束定义');
      }
      final streamingCopies = resourcePolicyProperties == null
          ? null
          : _capabilityObject(
              resourcePolicyProperties['streamingCopies'],
              '$path \$defs.resourcePolicy.streamingCopies',
            );
      final streamingCopyItems = streamingCopies == null
          ? null
          : _capabilityObject(
              streamingCopies['items'],
              '$path \$defs.resourcePolicy.streamingCopies.items',
            );
      if (streamingCopies?['type'] != 'array' ||
          streamingCopies?['uniqueItems'] != true ||
          streamingCopyItems?[r'$ref'] != '#/\$defs/streamingCopyPolicy') {
        errors.add('$path 的 resourcePolicy.streamingCopies 必须引用通用受约束定义');
      }
      _validateGenericRenderSurfaceSchema(definitions, path);
      _validateGenericBoundedCopySchema(definitions, path);
      _validateGenericStreamingCopySchema(definitions, path);
    }
    _validateObjectSchemasRejectUnknownFields(schema, path);
  }

  bool _matchesCapabilitySchemaValue(
    Object? value,
    Map<String, Object?> schema,
    Map<String, Object?> definitions,
  ) {
    final reference = schema[r'$ref'];
    if (reference is String && reference.startsWith('#/\$defs/')) {
      final definition = definitions[reference.substring('#/\$defs/'.length)];
      return definition is Map<String, Object?> &&
          _matchesCapabilitySchemaValue(value, definition, definitions);
    }
    final oneOf = schema['oneOf'];
    if (oneOf is List<Object?>) {
      return oneOf.whereType<Map<String, Object?>>().any(
        (candidate) =>
            _matchesCapabilitySchemaValue(value, candidate, definitions),
      );
    }
    final enumValues = schema['enum'];
    if (enumValues is List<Object?> && !enumValues.contains(value)) {
      return false;
    }
    final type = schema['type'];
    if (type is List<Object?>) {
      return type.any(
        (candidate) => _matchesCapabilitySchemaValue(value, <String, Object?>{
          'type': candidate,
        }, definitions),
      );
    }
    if (type == 'object') {
      if (value is! Map<String, Object?>) {
        return false;
      }
      final required =
          (schema['required'] as List<Object?>?)?.whereType<String>().toSet() ??
          const <String>{};
      final properties = schema['properties'];
      if (properties is! Map<String, Object?> ||
          !value.keys.toSet().containsAll(required) ||
          (schema['additionalProperties'] == false &&
              !properties.keys.toSet().containsAll(value.keys))) {
        return false;
      }
      for (final entry in value.entries) {
        final propertySchema = properties[entry.key];
        if (propertySchema is! Map<String, Object?> ||
            !_matchesCapabilitySchemaValue(
              entry.value,
              propertySchema,
              definitions,
            )) {
          return false;
        }
      }
    } else if (type == 'array') {
      final minItems = schema['minItems'];
      if (value is! List<Object?> ||
          (minItems is int && value.length < minItems)) {
        return false;
      }
      final itemSchema = schema['items'];
      if (itemSchema is Map<String, Object?> &&
          value.any(
            (item) =>
                !_matchesCapabilitySchemaValue(item, itemSchema, definitions),
          )) {
        return false;
      }
    } else if (type == 'string' && value is! String) {
      return false;
    } else if (type == 'integer' && value is! int) {
      return false;
    } else if (type == 'number' && value is! num) {
      return false;
    } else if (type == 'boolean' && value is! bool) {
      return false;
    } else if (type == 'null' && value != null) {
      return false;
    }
    final pattern = schema['pattern'];
    return pattern is! String ||
        (value is String && RegExp(pattern).hasMatch(value));
  }

  void _validateCapabilitySchemaPropertyRef(
    Map<String, Object?> properties,
    String field,
    String expectedRef,
    String path,
  ) {
    final property = _capabilityObject(
      properties[field],
      '$path properties.$field',
    );
    if (property?[r'$ref'] != expectedRef) {
      errors.add('$path 的 properties.$field 必须引用 $expectedRef');
    }
  }

  void _validateCapabilitySchemaArrayItemRef(
    Map<String, Object?> properties,
    String field,
    String expectedRef,
    String path,
  ) {
    final property = _capabilityObject(
      properties[field],
      '$path properties.$field',
    );
    final items = property == null
        ? null
        : _capabilityObject(property['items'], '$path properties.$field.items');
    if (property?['type'] != 'array' || items?[r'$ref'] != expectedRef) {
      errors.add('$path 的 properties.$field 必须是引用 $expectedRef 的数组');
    }
  }

  void _validateObjectSchemasRejectUnknownFields(Object? value, String path) {
    if (value is Map<String, Object?>) {
      if (value['type'] == 'object') {
        if (value['additionalProperties'] != false) {
          errors.add(
            '$path 的所有 object schema 必须声明 additionalProperties: false',
          );
        }
        final required = value['required'];
        final properties = value['properties'];
        if (required is! List<Object?> ||
            required.any((item) => item is! String) ||
            properties is! Map<String, Object?> ||
            !_sameStringSet(
              required.cast<String>().toSet(),
              properties.keys.toSet(),
            )) {
          errors.add('$path 的所有 object schema 必须让 required 精确匹配 properties');
        }
      }
      for (final child in value.values) {
        _validateObjectSchemasRejectUnknownFields(child, path);
      }
    } else if (value is List<Object?>) {
      for (final child in value) {
        _validateObjectSchemasRejectUnknownFields(child, path);
      }
    }
  }
}
