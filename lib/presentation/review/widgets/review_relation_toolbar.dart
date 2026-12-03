import 'package:flutter/material.dart';

import '../../../domain/relation_endpoint.dart';
import '../../../domain/relation_type.dart';
import '../../../domain/relations/relation_record.dart';
import '../month_day_special_relations.dart';
import '../relation_display_model.dart';
import '../review_page_state.dart';
import '../review_relation_filter.dart';
import '../ordinary_relation_direction_label.dart';
import '../tomb_relations.dart';
import '../yongshen_relations.dart';

class ReviewRelationToolbar extends StatelessWidget {
  const ReviewRelationToolbar({
    super.key,
    required this.state,
    this.focusedPosition,
    this.selectedFilter = '全部',
    this.onFilterChanged,
    this.selectedRelative,
    this.onRelativeChanged,
    this.isYongShenMode = false,
    this.onYongShenModeChanged,
    this.yongShenAnalysis,
    this.onRelationTap,
    this.selectedRelationId,
    this.selectedRelationLabel,
    this.tombCount = 0,
    this.hiddenCount = 0,
    this.sanHeCount = 0,
    this.xingHaiCount = 0,
    this.monthDayLinks = const [],
    this.tombLinks = const [],
    this.selectedMonthDayLink,
    this.selectedTombLink,
    this.onMonthDayLinkTap,
    this.onTombLinkTap,
  });
  final ReviewPageState state;
  final int? focusedPosition;
  final String selectedFilter;
  final ValueChanged<String>? onFilterChanged;
  final String? selectedRelative;
  final ValueChanged<String?>? onRelativeChanged;
  final bool isYongShenMode;
  final ValueChanged<bool>? onYongShenModeChanged;
  final YongShenAnalysis? yongShenAnalysis;
  final ValueChanged<String>? onRelationTap;
  final String? selectedRelationId;
  final String? selectedRelationLabel;
  final int tombCount;
  final int hiddenCount;
  final int sanHeCount;
  final int xingHaiCount;
  final List<MonthDaySpecialLink> monthDayLinks;
  final List<TombLink> tombLinks;
  final MonthDaySpecialLink? selectedMonthDayLink;
  final TombLink? selectedTombLink;
  final ValueChanged<MonthDaySpecialLink>? onMonthDayLinkTap;
  final ValueChanged<TombLink>? onTombLinkTap;

  @override
  Widget build(BuildContext context) => _RelationFilterPanel(
    state: state,
    focusedPosition: focusedPosition,
    selectedFilter: selectedFilter,
    onFilterChanged: onFilterChanged,
    selectedRelative: selectedRelative,
    onRelativeChanged: onRelativeChanged,
    isYongShenMode: isYongShenMode,
    onYongShenModeChanged: onYongShenModeChanged,
    yongShenAnalysis: yongShenAnalysis,
    onRelationTap: onRelationTap,
    selectedRelationId: selectedRelationId,
    selectedRelationLabel: selectedRelationLabel,
    tombCount: tombCount,
    hiddenCount: hiddenCount,
    sanHeCount: sanHeCount,
    xingHaiCount: xingHaiCount,
    monthDayLinks: monthDayLinks,
    tombLinks: tombLinks,
    selectedMonthDayLink: selectedMonthDayLink,
    selectedTombLink: selectedTombLink,
    onMonthDayLinkTap: onMonthDayLinkTap,
    onTombLinkTap: onTombLinkTap,
  );
}

class _RelationFilterPanel extends StatelessWidget {
  const _RelationFilterPanel({
    required this.state,
    this.focusedPosition,
    required this.selectedFilter,
    this.onFilterChanged,
    this.selectedRelative,
    this.onRelativeChanged,
    this.isYongShenMode = false,
    this.onYongShenModeChanged,
    this.yongShenAnalysis,
    this.onRelationTap,
    this.selectedRelationId,
    this.selectedRelationLabel,
    this.tombCount = 0,
    this.hiddenCount = 0,
    this.sanHeCount = 0,
    this.xingHaiCount = 0,
    this.monthDayLinks = const [],
    this.tombLinks = const [],
    this.selectedMonthDayLink,
    this.selectedTombLink,
    this.onMonthDayLinkTap,
    this.onTombLinkTap,
  });
  final ReviewPageState state;
  final int? focusedPosition;
  final String selectedFilter;
  final ValueChanged<String>? onFilterChanged;
  final String? selectedRelative;
  final ValueChanged<String?>? onRelativeChanged;
  final bool isYongShenMode;
  final ValueChanged<bool>? onYongShenModeChanged;
  final YongShenAnalysis? yongShenAnalysis;
  final ValueChanged<String>? onRelationTap;
  final String? selectedRelationId;
  final String? selectedRelationLabel;
  final int tombCount;
  final int hiddenCount;
  final int sanHeCount;
  final int xingHaiCount;
  final List<MonthDaySpecialLink> monthDayLinks;
  final List<TombLink> tombLinks;
  final MonthDaySpecialLink? selectedMonthDayLink;
  final TombLink? selectedTombLink;
  final ValueChanged<MonthDaySpecialLink>? onMonthDayLinkTap;
  final ValueChanged<TombLink>? onTombLinkTap;

  RelationEndpoint? get _focus => focusedPosition == null
      ? null
      : YaoEndpoint(LineScope.original, focusedPosition!);
  List<RelationRecord> get _scope => filterReviewRelationRecords(
    state.relationRecords,
    focus: _focus,
    category: '全部',
  );
  List<RelationRecord> get _relations => filterReviewRelationRecords(
    state.relationRecords,
    focus: _focus,
    category: selectedFilter,
  );
  List<String> get _stateLabels => focusedPosition == null
      ? const []
      : state.lineAt(focusedPosition!).stateLabels;

  @override
  Widget build(BuildContext context) {
    const row1 = ['全部', '生克', '冲合', '库'];
    const row2 = ['飞伏', '三合', '刑害', '特殊'];
    const relatives = ['父母', '兄弟', '子孙', '妻财', '官鬼'];
    final counts = {
      ...relationFilterCounts(_scope),
      '库': tombCount,
      '飞伏': hiddenCount,
      '三合': sanHeCount,
      '刑害': xingHaiCount,
    };
    Widget buildFilterRow(List<String> items) => Row(
      children: [
        for (var i = 0; i < items.length; i++) ...[
          if (i > 0) const SizedBox(width: 6),
          Expanded(
            child: GestureDetector(
              onTap: () => onFilterChanged?.call(items[i]),
              child: _FilterChip(
                label: '${items[i]} ${counts[items[i]] ?? 0}',
                isActive: selectedFilter == items[i],
              ),
            ),
          ),
        ],
      ],
    );
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFDCE5E1)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const Text(
                '关系',
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: Color(0xFF243744),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  isYongShenMode && yongShenAnalysis != null
                      ? '用神：${yongShenAnalysis!.yongShen}'
                            ' · 元神：${yongShenAnalysis!.yuanShen ?? '无'}'
                            ' · 忌神：${yongShenAnalysis!.jiShen ?? '无'}'
                      : isYongShenMode
                      ? '定用神模式 · 请点选下方六亲作为用神'
                      : selectedRelative != null
                      ? (selectedFilter != '全部' && selectedFilter != '无'
                            ? '六亲：$selectedRelative · 仅看$selectedFilter'
                            : '六亲：$selectedRelative · 显示全部相关连线')
                      : focusedPosition == null
                      ? '全卦关系 · 点击某爻查看当前爻关系'
                      : selectedRelationLabel == null
                      ? '当前聚焦：${_lineName(focusedPosition!)}'
                      : '方向：$selectedRelationLabel',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 10,
                    color: Color(0xFF71838B),
                  ),
                ),
              ),
              Text(
                '${selectedFilter == '无' ? 0 : _relations.length} 条',
                style: const TextStyle(fontSize: 10, color: Color(0xFF71838B)),
              ),
              const SizedBox(width: 8),
              GestureDetector(
                onTap: () => onYongShenModeChanged?.call(!isYongShenMode),
                child: Container(
                  width: 60,
                  height: 26,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: isYongShenMode
                        ? const Color(0xFFE6F0EB)
                        : const Color(0xFFF7F9F8),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(
                      color: isYongShenMode
                          ? const Color(0xFF83A491)
                          : const Color(0xFFDCE5E1),
                    ),
                  ),
                  child: Text(
                    '定用神',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: isYongShenMode
                          ? const Color(0xFF567866)
                          : const Color(0xFF405E6C),
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          // 先排六亲作为主筛选项，再排具体关系筛选项
          Row(
            children: [
              for (var i = 0; i < relatives.length; i++) ...[
                if (i > 0) const SizedBox(width: 5),
                Expanded(
                  child: GestureDetector(
                    key: Key('relative_filter_${relatives[i]}'),
                    onTap: () => onRelativeChanged?.call(
                      selectedRelative == relatives[i] ? null : relatives[i],
                    ),
                    child: _FilterChip(
                      label: relatives[i],
                      isActive: selectedRelative == relatives[i],
                      isRelative: true,
                    ),
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: 6),
          buildFilterRow(row1),
          const SizedBox(height: 6),
          buildFilterRow(row2),
          if (focusedPosition != null) ...[
            const SizedBox(height: 8),
            SizedBox(
              height: 25,
              child: Builder(
                builder: (_) {
                  final pos = focusedPosition!;
                  final focusedMonthDays = [
                    for (final link in monthDayLinks)
                      if (link.targetPosition == pos) link,
                  ];
                  final focusedTombs = [
                    for (final link in tombLinks)
                      if (link.sourcePosition == pos ||
                          link.targetPosition == pos)
                        link,
                  ];
                  final items = <Widget>[
                    if (_stateLabels.isNotEmpty)
                      _pill(
                        "状态 ${_stateLabels.join(' · ')}",
                        const Color(0xFF536575),
                        const Color(0xFFF1F4F8),
                      ),
                    for (final link in focusedMonthDays)
                      InkWell(
                        onTap: () => onMonthDayLinkTap?.call(link),
                        child: _pill(
                          link.label,
                          link.isChong
                              ? const Color(0xFFDC2626)
                              : const Color(0xFF1565C0),
                          selectedMonthDayLink == link
                              ? const Color(0xFFE6F0EB)
                              : const Color(0xFFF8F4EE),
                        ),
                      ),
                    for (final link in focusedTombs)
                      InkWell(
                        onTap: () => onTombLinkTap?.call(link),
                        child: _pill(
                          link.label,
                          link.isOut
                              ? const Color(0xFF119E57)
                              : const Color(0xFF0D9488),
                          selectedTombLink == link
                              ? const Color(0xFFE6F0EB)
                              : const Color(0xFFF8F4EE),
                        ),
                      ),
                    for (final record in _relations)
                      Builder(
                        builder: (_) {
                          final model = RelationDisplayModel.fromRecord(record);
                          final selected = selectedRelationId == record.id;
                          return InkWell(
                            onTap: () => onRelationTap?.call(record.id),
                            child: _pill(
                              model.isOrdinaryWuxing
                                  ? ordinaryRelationChipLabel(record, state)
                                  : model.type.displayName,
                              model.type == RelationType.ke
                                  ? const Color(0xFFEC407A)
                                  : model.type == RelationType.sheng
                                  ? const Color(0xFF119E57)
                                  : model.type == RelationType.liuChong ||
                                        model.type == RelationType.huiTouChong
                                  ? const Color(0xFFF4511E)
                                  : model.type == RelationType.liuHe ||
                                        model.type == RelationType.huiTouHe
                                  ? const Color(0xFF1565C0)
                                  : const Color(0xFF5D5146),
                              selected
                                  ? const Color(0xFFE6F0EB)
                                  : const Color(0xFFF8F4EE),
                            ),
                          );
                        },
                      ),
                  ];
                  return ListView.separated(
                    scrollDirection: Axis.horizontal,
                    itemCount: items.length,
                    separatorBuilder: (_, _) => const SizedBox(width: 6),
                    itemBuilder: (_, index) => items[index],
                  );
                },
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _pill(String text, Color color, Color background) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 9),
    alignment: Alignment.center,
    decoration: BoxDecoration(
      color: background,
      borderRadius: BorderRadius.circular(12),
      border: Border.all(color: color.withValues(alpha: .35)),
    ),
    child: Text(text, style: TextStyle(fontSize: 10, color: color)),
  );
  String _lineName(int p) => switch (p) {
    1 => '初爻',
    2 => '二爻',
    3 => '三爻',
    4 => '四爻',
    5 => '五爻',
    6 => '上爻',
    _ => '$p爻',
  };
}

class _FilterChip extends StatelessWidget {
  const _FilterChip({
    required this.label,
    required this.isActive,
    this.isRelative = false,
  });
  final String label;
  final bool isActive;
  final bool isRelative;
  @override
  Widget build(BuildContext context) => Container(
    height: 25,
    padding: const EdgeInsets.symmetric(horizontal: 4),
    alignment: Alignment.center,
    decoration: BoxDecoration(
      color: isActive
          ? (isRelative ? const Color(0xFF2F7D5B) : const Color(0xFFE6F0EB))
          : (isRelative ? const Color(0xFFFAF9F5) : const Color(0xFFF3F7F5)),
      borderRadius: BorderRadius.circular(12.5),
      border: Border.all(
        color: isActive
            ? (isRelative ? const Color(0xFF2F7D5B) : const Color(0xFF83A491))
            : const Color(0xFFD6E1DC),
        width: isActive ? 1.2 : 1,
      ),
    ),
    child: Text(
      label,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: TextStyle(
        fontSize: 10,
        fontWeight: isActive ? FontWeight.w700 : FontWeight.w500,
        color: isActive
            ? (isRelative ? Colors.white : const Color(0xFF243744))
            : const Color(0xFF71838B),
      ),
    ),
  );
}
