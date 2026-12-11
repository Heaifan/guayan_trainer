import 'natural_query.dart';

class NaturalQueryCodec {
  const NaturalQueryCodec._();

  static Map<String, Object?> encode(NaturalQuery query) => switch (query) {
    FindObjects(:final field, :final value, :final scope, :final filters) => {
      'type': 'object',
      'field': field,
      'value': value,
      'scope': scope,
      'filters': [
        for (final f in filters)
          {'field': f.field, 'value': f.value, 'negated': f.negated},
      ],
    },
    AnyObjects(:final items) => {
      'type': 'any',
      'items': items.map(encode).toList(),
    },
    AllObjects(:final items) => {
      'type': 'all',
      'items': items.map(encode).toList(),
    },
    ObjectRelation(:final source, :final action, :final target) => {
      'type': 'relation',
      'source': encode(source),
      'action': action,
      'target': encode(target),
    },
    ReferencedObjects(:final ruleId, :final outputId) => {
      'type': 'reference',
      'ruleId': ruleId,
      'outputId': outputId,
    },
    OrderedTrigram(:final side, :final branches) => {
      'type': 'ordered_trigram',
      'side': side,
      'branches': branches,
    },
  };

  static NaturalQuery decode(Map<String, Object?> json) {
    String requiredText(Map<String, Object?> item, String key) {
      final value = item[key];
      if (value is! String || value.isEmpty) {
        throw FormatException('缺少有效字段: $key');
      }
      return value;
    }

    Map<String, Object?> object(Object? value) {
      if (value is! Map) throw const FormatException('规则节点必须是对象');
      try {
        return Map<String, Object?>.from(value);
      } catch (_) {
        throw const FormatException('规则字段名必须是文本');
      }
    }

    switch (json['type']) {
      case 'object':
        final raw = json['filters'] ?? const [];
        if (raw is! List) throw const FormatException('对象限定必须是列表');
        final scope = json['scope'] ?? 'default';
        if (scope is! String ||
            !const {'default', 'base', 'changed', 'hidden', 'inner', 'outer'}
                .contains(scope)) {
          throw const FormatException('对象范围无效');
        }
        return FindObjects(
          field: requiredText(json, 'field'),
          value: requiredText(json, 'value'),
          scope: scope,
          filters: [for (final item in raw) _filter(object(item))],
        );
      case 'any':
      case 'all':
        final items = json['items'];
        if (items is! List || items.isEmpty) {
          throw const FormatException('逻辑条件不能为空');
        }
        final parsed = [for (final item in items) decode(object(item))];
        return json['type'] == 'all' ? AllObjects(parsed) : AnyObjects(parsed);
      case 'relation':
        return ObjectRelation(
          source: decode(object(json['source'])),
          action: requiredText(json, 'action'),
          target: decode(object(json['target'])),
        );
      case 'reference':
        return ReferencedObjects(
          ruleId: requiredText(json, 'ruleId'),
          outputId: requiredText(json, 'outputId'),
        );
      case 'ordered_trigram':
        final side = requiredText(json, 'side');
        final branches = json['branches'];
        if (!const {'inner', 'outer'}.contains(side) ||
            branches is! List ||
            branches.length != 3 ||
            branches.any(
              (item) =>
                  item is! String ||
                  !const {
                    '子',
                    '丑',
                    '寅',
                    '卯',
                    '辰',
                    '巳',
                    '午',
                    '未',
                    '申',
                    '酉',
                    '戌',
                    '亥',
                  }.contains(item),
            )) {
          throw const FormatException('内外卦需要按顺序填写三个有效地支');
        }
        return OrderedTrigram(
          side: side,
          branches: List<String>.from(branches),
        );
      default:
        throw const FormatException('未知规则节点');
    }
  }

  static ObjectFilter _filter(Map<String, Object?> json) {
    final field = json['field'];
    final value = json['value'];
    final negated = json['negated'] ?? false;
    if (field is! String ||
        field.isEmpty ||
        value is! String ||
        value.isEmpty ||
        negated is! bool) {
      throw const FormatException('对象限定无效');
    }
    return ObjectFilter(field: field, value: value, negated: negated);
  }
}
