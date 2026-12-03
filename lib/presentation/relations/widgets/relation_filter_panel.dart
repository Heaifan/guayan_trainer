import 'package:flutter/material.dart';

import '../../../domain/relations/relation_record.dart';
import '../../casting/casting_tokens.dart';

/// 关系页筛选面板：三段直选（全部 / 关系 / 状态）+ 单行爻位与分类直选。
class RelationFilterPanel extends StatelessWidget {
  const RelationFilterPanel({
    super.key,
    required this.kind,
    required this.position,
    required this.category,
    required this.categories,
    this.categoryCounts = const {},
    this.relative,
    this.onRelative,
    required this.allCount,
    required this.relationCount,
    required this.stateCount,
    required this.showAdvanced,
    required this.onToggleAdvanced,
    required this.onKind,
    required this.onPosition,
    required this.onCategory,
    required this.onClear,
  });

  final RelationKind? kind;
  final int? position;
  final String? category;
  final Set<String> categories;
  final Map<String, int> categoryCounts;
  final String? relative;
  final ValueChanged<String?>? onRelative;
  final int allCount;
  final int relationCount;
  final int stateCount;
  final bool showAdvanced;
  final VoidCallback onToggleAdvanced;
  final ValueChanged<RelationKind?> onKind;
  final ValueChanged<int?> onPosition;
  final ValueChanged<String?> onCategory;
  final VoidCallback onClear;

  static const _positions = ['初爻', '二爻', '三爻', '四爻', '五爻', '上爻'];
  static const _relatives = ['父母', '兄弟', '子孙', '妻财', '官鬼'];

  @override
  Widget build(BuildContext context) {
    final hasSubFilter =
        position != null || category != null || relative != null;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Container(
                height: 34,
                padding: const EdgeInsets.all(3),
                decoration: BoxDecoration(
                  color: CastingTokens.accentSurface,
                  borderRadius: BorderRadius.circular(9),
                  border: Border.all(color: CastingTokens.border),
                ),
                child: Row(
                  children: [
                    _SegmentTab(
                      key: const Key('filter_kind_all'),
                      label: '全部 ($allCount)',
                      selected: kind == null,
                      onTap: () => onKind(null),
                    ),
                    _SegmentTab(
                      key: const Key('filter_kind_relation'),
                      label: '关系 ($relationCount)',
                      selected: kind == RelationKind.relation,
                      onTap: () => onKind(RelationKind.relation),
                    ),
                    _SegmentTab(
                      key: const Key('filter_kind_state'),
                      label: '状态 ($stateCount)',
                      selected: kind == RelationKind.state,
                      onTap: () => onKind(RelationKind.state),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(width: 8),
            InkWell(
              key: const Key('filter_advanced_toggle'),
              onTap: onToggleAdvanced,
              borderRadius: BorderRadius.circular(9),
              child: Container(
                height: 34,
                padding: const EdgeInsets.symmetric(horizontal: 10),
                decoration: BoxDecoration(
                  color: showAdvanced || position != null
                      ? CastingTokens.surfaceActive
                      : CastingTokens.surface,
                  borderRadius: BorderRadius.circular(9),
                  border: Border.all(
                    color: position != null
                        ? CastingTokens.accentBorder
                        : CastingTokens.border,
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      showAdvanced ? '收起 ▴' : '爻位 ▾',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: position != null
                            ? CastingTokens.accent
                            : CastingTokens.textBody,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
        // 1. 先筛选六亲
        if (onRelative != null) ...[
          const SizedBox(height: 8),
          Row(
            children: [
              for (var i = 0; i < _relatives.length; i++) ...[
                if (i > 0) const SizedBox(width: 5),
                Expanded(
                  child: _ChipChoice(
                    label: _relatives[i],
                    selected: relative == _relatives[i],
                    onTap: () => onRelative!(
                      relative == _relatives[i] ? null : _relatives[i],
                    ),
                  ),
                ),
              ],
              if (hasSubFilter || kind != null) ...[
                const SizedBox(width: 4),
                InkWell(
                  onTap: onClear,
                  borderRadius: BorderRadius.circular(10),
                  child: const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 6, vertical: 4),
                    child: Text(
                      '重置',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: CastingTokens.accent,
                      ),
                    ),
                  ),
                ),
              ],
            ],
          ),
        ],
        // 2. 然后是各种关系
        if (categories.isNotEmpty) ...[
          const SizedBox(height: 6),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                _ChipChoice(
                  label: '全部分类',
                  selected: category == null,
                  onTap: () => onCategory(null),
                ),
                for (final item in categories) ...[
                  const SizedBox(width: 5),
                  _ChipChoice(
                    label: categoryCounts[item] == null
                        ? item
                        : '$item ${categoryCounts[item]}',
                    selected: category == item,
                    onTap: () => onCategory(category == item ? null : item),
                  ),
                ],
              ],
            ),
          ),
        ],
        // 3. 最后再看爻位
        if (showAdvanced) ...[
          const SizedBox(height: 6),
          Container(
            padding: const EdgeInsets.fromLTRB(10, 7, 10, 7),
            decoration: BoxDecoration(
              color: CastingTokens.surface,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: CastingTokens.border),
            ),
            child: Row(
              children: [
                for (var i = 6; i >= 1; i--) ...[
                  if (i < 6) const SizedBox(width: 4),
                  Expanded(
                    child: _ChipChoice(
                      label: _positions[i - 1],
                      selected: position == i,
                      onTap: () => onPosition(position == i ? null : i),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ],
    );
  }
}

class _SegmentTab extends StatelessWidget {
  const _SegmentTab({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(7),
        child: Container(
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: selected ? CastingTokens.accent : Colors.transparent,
            borderRadius: BorderRadius.circular(7),
          ),
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 11,
              fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
              color: selected ? CastingTokens.surface : CastingTokens.textBody,
            ),
          ),
        ),
      ),
    );
  }
}

class _ChipChoice extends StatelessWidget {
  const _ChipChoice({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        height: 26,
        padding: const EdgeInsets.symmetric(horizontal: 8),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: selected ? CastingTokens.accentSurface : CastingTokens.surfaceSoft,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: selected ? CastingTokens.accentBorder : CastingTokens.border,
          ),
        ),
        child: Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.clip,
          style: TextStyle(
            fontSize: 10.5,
            fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
            color: selected ? CastingTokens.accent : CastingTokens.textBody,
          ),
        ),
      ),
    );
  }
}
