part of '../harness_validator.dart';

/// Shared contract object readers, stable IDs, signatures, and comparisons.
extension _HarnessContractValues on _HarnessChecker {
  String _capabilityValidationSignature(
    Map<String, Object?>? validation,
    String label,
  ) {
    if (validation == null) {
      return 'invalid';
    }
    _validateCapabilityExactKeys(validation, const {
      'finite',
      'minimum',
      'maximum',
      'allowedIntegers',
      'minItems',
      'maxItems',
      'format',
      'boundarySource',
      'outOfRangePolicy',
      'conditionalRules',
    }, label);
    if (validation['finite'] is! bool ||
        (validation['minimum'] != null && validation['minimum'] is! num) ||
        (validation['maximum'] != null && validation['maximum'] is! num) ||
        (validation['minItems'] != null && validation['minItems'] is! int) ||
        (validation['maxItems'] != null && validation['maxItems'] is! int) ||
        validation['format'] is! String ||
        (validation['boundarySource'] != null &&
            validation['boundarySource'] is! String) ||
        !const {
          'reject',
          'clamp',
          'not_applicable',
        }.contains(validation['outOfRangePolicy'])) {
      errors.add('$label 的标量约束无效');
    }
    final integers = validation['allowedIntegers'];
    final integerValues = <int>[];
    if (integers is! List<Object?> || integers.any((item) => item is! int)) {
      errors.add('$label.allowedIntegers 必须是整数数组');
    } else {
      integerValues.addAll(integers.cast<int>()..sort());
      if (integerValues.toSet().length != integerValues.length) {
        errors.add('$label.allowedIntegers 不得重复');
      }
    }
    final conditionalRules = _capabilityObjectList(
      validation['conditionalRules'],
      '$label.conditionalRules',
    );
    final ruleSignatures = <String>[];
    for (final rule in conditionalRules ?? const <Map<String, Object?>>[]) {
      _validateCapabilityExactKeys(rule, const {
        'whenFieldId',
        'operator',
        'value',
        'effect',
      }, '$label conditional rule');
      final signature =
          '${rule['whenFieldId']}:${rule['operator']}:${rule['value']}:'
          '${rule['effect']}';
      if (!ruleSignatures.contains(signature)) {
        ruleSignatures.add(signature);
      } else {
        errors.add('$label 包含重复 conditional rule');
      }
    }
    ruleSignatures.sort();
    return '${validation['finite']}|${validation['minimum']}|'
        '${validation['maximum']}|${integerValues.join(',')}|'
        '${validation['minItems']}|${validation['maxItems']}|'
        '${validation['format']}|${validation['boundarySource']}|'
        '${validation['outOfRangePolicy']}|${ruleSignatures.join(',')}';
  }

  Set<String>? _capabilitySemanticEntryIds(Object? value, String label) {
    final entries = _capabilityObjectList(value, label);
    if (entries == null) {
      return null;
    }
    final ids = <String>{};
    for (final entry in entries) {
      _validateCapabilityExactKeys(entry, const {'id', 'description'}, label);
      _addStableCapabilityId(ids, entry['id'], label);
      _validateCapabilityDescription(entry, label);
    }
    return ids;
  }

  Map<String, Object?>? _capabilityObject(Object? value, String label) {
    if (value is! Map<String, Object?>) {
      errors.add('$label 必须是 JSON Object');
      return null;
    }
    return value;
  }

  List<Map<String, Object?>>? _capabilityObjectList(
    Object? value,
    String label,
  ) {
    if (value is! List<Object?>) {
      errors.add('$label 必须是 JSON Array');
      return null;
    }
    final result = <Map<String, Object?>>[];
    for (final item in value) {
      if (item is! Map<String, Object?>) {
        errors.add('$label 的元素必须是 JSON Object');
      } else {
        result.add(item);
      }
    }
    return result;
  }

  Set<String>? _capabilityStringSet(Object? value, String label) {
    if (value is! List<Object?> || value.any((item) => item is! String)) {
      errors.add('$label 必须是字符串数组');
      return null;
    }
    final result = value.cast<String>().toSet();
    if (result.length != value.length) {
      errors.add('$label 不得包含重复值');
    }
    return result;
  }

  bool _sameStringSet(Set<String> left, Set<String> right) =>
      left.length == right.length && left.containsAll(right);

  void _validateCapabilityExactKeys(
    Map<String, Object?> value,
    Set<String> expected,
    String label,
  ) {
    final actual = value.keys.toSet();
    for (final key in expected.difference(actual)) {
      errors.add('$label 缺少字段：$key');
    }
    for (final key in actual.difference(expected)) {
      errors.add('$label 包含未知字段：$key');
    }
  }

  void _addStableCapabilityId(Set<String> ids, Object? value, String label) {
    if (value is! String) {
      errors.add('$label 必须声明字符串 id');
      return;
    }
    _validateStableCapabilityId(value, label);
    if (!ids.add(value)) {
      errors.add('$label 包含重复 id：$value');
    }
  }

  void _validateStableCapabilityId(String value, String label) {
    if (!RegExp(r'^[a-z][a-z0-9_]*$').hasMatch(value)) {
      errors.add('$label 包含不稳定语义 ID：$value');
    }
  }

  void _validateCapabilityDescription(
    Map<String, Object?> value,
    String label,
  ) {
    final description = value['description'];
    if (description is! String || description.trim().isEmpty) {
      errors.add('$label 必须声明非空 description');
    }
  }

  Map<String, Map<String, Object?>> _wireCoverageEntries(
    Object? value,
    String label,
  ) {
    final entries = _wireObjectsById(value, 'capabilityId', label);
    for (final entry in entries.entries) {
      _validateCapabilityExactKeys(entry.value, const {
        'capabilityId',
        'disposition',
        'wireId',
        'reason',
      }, '$label ${entry.key}');
      final wireId = entry.value['wireId'];
      if (wireId != null && wireId is! String) {
        errors.add('$label ${entry.key}.wireId 必须是字符串或 null');
      }
      final reason = entry.value['reason'];
      if (reason != null && reason is! String) {
        errors.add('$label ${entry.key}.reason 必须是字符串或 null');
      }
    }
    return entries;
  }

  Map<String, Map<String, Object?>> _wireObjectsById(
    Object? value,
    String idKey,
    String label,
  ) {
    final items = _capabilityObjectList(value, label);
    if (items == null) {
      return {};
    }
    final result = <String, Map<String, Object?>>{};
    for (final item in items) {
      final id = item[idKey];
      if (id is! String || !RegExp(r'^[a-z][a-z0-9_]*$').hasMatch(id)) {
        errors.add('$label.$idKey 必须是小写 snake_case 稳定 ID');
      } else if (result.containsKey(id)) {
        errors.add('$label 包含重复 $idKey：$id');
      } else {
        result[id] = item;
      }
    }
    return result;
  }

  Map<String, Map<String, Object?>> _wireObjectsByWireKey(
    Object? value,
    String keyName,
    String label,
  ) {
    final items = _capabilityObjectList(value, label);
    if (items == null) {
      return {};
    }
    final result = <String, Map<String, Object?>>{};
    for (final item in items) {
      final key = item[keyName];
      if (key is! String || !RegExp(r'^[a-z][a-zA-Z0-9]*$').hasMatch(key)) {
        errors.add('$label.$keyName 必须是 lowerCamelCase key');
      } else if (result.containsKey(key)) {
        errors.add('$label 包含重复 $keyName：$key');
      } else {
        result[key] = item;
      }
    }
    return result;
  }

  String _wireLowerCamel(String value) {
    final parts = value.split('_');
    return parts.first +
        parts
            .skip(1)
            .map(
              (part) => part.isEmpty
                  ? part
                  : '${part[0].toUpperCase()}${part.substring(1)}',
            )
            .join();
  }

  bool _wireJsonEquals(Object? left, Object? right) =>
      jsonEncode(left) == jsonEncode(right);

  bool _wireNonEmpty(Object? value) =>
      value is String && value.trim().isNotEmpty;
}
