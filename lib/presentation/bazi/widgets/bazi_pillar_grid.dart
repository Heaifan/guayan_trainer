import 'package:flutter/material.dart';

import '../../../domain/bazi/bazi_models.dart';
import '../../../domain/bazi/bazi_pro_analysis.dart';
import '../../../domain/bazi/bazi_relations.dart';
import '../../../theme/wuxing_colors.dart';
import '../../casting/casting_tokens.dart';
import 'bazi_relation_overlay.dart';

/// 问真风格专业细盘主表（岁运在左、原局在右 + 胎命身可选 + 完整十神藏干 + 神煞竖排直出 + 六爻走廊连线）。
class BaziPillarGrid extends StatefulWidget {
  const BaziPillarGrid({
    super.key,
    required this.pillars,
    required this.stemRelations,
    required this.branchRelations,
    this.focusedRelation,
    this.highlightedPillars = const {},
    this.selectedPillarIndex,
    this.onTapPillar,
    this.onTapShenSha,
    this.palaceHeaders = false,
  });

  final List<BaziPillar> pillars;
  final List<BaziRelation> stemRelations;
  final List<BaziRelation> branchRelations;
  final BaziRelation? focusedRelation;
  final Set<int> highlightedPillars;
  final int? selectedPillarIndex;
  final ValueChanged<int>? onTapPillar;
  final ValueChanged<BaziShenShaHit>? onTapShenSha;
  final bool palaceHeaders;

  @override
  State<BaziPillarGrid> createState() => _BaziPillarGridState();
}

class _BaziPillarGridState extends State<BaziPillarGrid> {
  static const double _labelWidth = 36.0;
  bool _expandShenSha = true;

  bool _isLuck(PillarRole role) =>
      role == PillarRole.daYun ||
      role == PillarRole.liuNian ||
      role == PillarRole.liuYue;

  String _headerText(BaziPillar p) {
    if (!widget.palaceHeaders) return p.role.label;
    return switch (p.role) {
      PillarRole.year => '年·祖上',
      PillarRole.month => '月·父母',
      PillarRole.day => '日·配偶',
      PillarRole.hour => '时·子女',
      _ => p.role.label,
    };
  }

  @override
  Widget build(BuildContext context) {
    final pillars = widget.pillars;
    final highlighted = {
      ...widget.highlightedPillars,
      ...?widget.focusedRelation?.pillarIndices,
    };
    final denseMode = pillars.length >= 7;

    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: CastingTokens.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: CastingTokens.border),
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final innerW = (constraints.maxWidth - 12 - _labelWidth).clamp(0.0, 9999.0);
          final colW = pillars.isEmpty ? 0.0 : innerW / pillars.length;
          final luckCount = pillars.where((p) => _isLuck(p.role)).length;
          return Stack(
            children: [
              for (var i = 0; i < pillars.length; i++)
                if (_isLuck(pillars[i].role))
                  Positioned(
                    top: 0,
                    bottom: 0,
                    left: 6 + _labelWidth + i * colW,
                    width: colW,
                    child: const ColoredBox(color: Color(0xFFFBF8F1)),
                  ),
              if (luckCount > 0)
                Positioned(
                  top: 0,
                  bottom: 0,
                  left: 6 + _labelWidth + luckCount * colW,
                  width: 1.2,
                  child: ColoredBox(
                    color: CastingTokens.traditionalGold.withValues(alpha: 0.38),
                  ),
                ),
              Padding(
                padding: const EdgeInsets.fromLTRB(6, 9, 6, 9),
                child: Column(
                  children: [
                    _row(
                      label: '日期',
                      cells: [
                        for (var i = 0; i < pillars.length; i++)
                          _headerCell(pillars[i], i, highlighted.contains(i), denseMode),
                      ],
                    ),
                    const Divider(height: 9, color: CastingTokens.divider),
                    _row(
                      label: '主星',
                      cells: [
                        for (final p in pillars)
                          Center(
                            child: Text(
                              p.tenGod,
                              style: TextStyle(
                                fontSize: denseMode ? 9.5 : 10.5,
                                fontWeight: p.role == PillarRole.day
                                    ? FontWeight.w700
                                    : FontWeight.w600,
                                color: p.role == PillarRole.day
                                    ? CastingTokens.accent
                                    : CastingTokens.textBody,
                              ),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                      ],
                    ),
                    if (widget.stemRelations.isNotEmpty)
                      _arcRow(
                        BaziRelationArcStrip(
                          columnCount: pillars.length,
                          relations: widget.stemRelations,
                          isTopStem: true,
                          focusedRelationId: widget.focusedRelation?.id,
                        ),
                      ),
                    _row(
                      label: '天干',
                      cells: [
                        for (var i = 0; i < pillars.length; i++)
                          _ganZhiCell(
                            label: pillars[i].gan.label,
                            element: pillars[i].gan.wuXing.label,
                            isHighlighted: highlighted.contains(i) &&
                                (widget.focusedRelation == null ||
                                    widget.focusedRelation?.scope == BaziRelationScope.stem),
                            dense: denseMode,
                            onTap: () => widget.onTapPillar?.call(i),
                          ),
                      ],
                    ),
                    _row(
                      label: '地支',
                      cells: [
                        for (var i = 0; i < pillars.length; i++)
                          _ganZhiCell(
                            label: pillars[i].zhi.label,
                            element: pillars[i].zhi.wuXing.label,
                            badge: pillars[i].isKongWangByDay ? '空' : null,
                            isHighlighted: highlighted.contains(i) &&
                                (widget.focusedRelation == null ||
                                    widget.focusedRelation?.scope == BaziRelationScope.branch),
                            dense: denseMode,
                            onTap: () => widget.onTapPillar?.call(i),
                          ),
                      ],
                    ),
                    if (widget.branchRelations.isNotEmpty)
                      _arcRow(
                        BaziRelationArcStrip(
                          columnCount: pillars.length,
                          relations: widget.branchRelations,
                          isTopStem: false,
                          focusedRelationId: widget.focusedRelation?.id,
                        ),
                      ),
                    const Divider(height: 9, color: CastingTokens.divider),
                    _row(
                      label: '藏干',
                      crossAxisAlignment: CrossAxisAlignment.start,
                      cells: [
                        for (final p in pillars)
                          Column(
                            children: [
                              for (final h in p.hiddenStems)
                                Padding(
                                  padding: const EdgeInsets.symmetric(vertical: 1),
                                  child: Text(
                                    denseMode
                                        ? '${h.gan.label}${h.tenGod.shortLabel}'
                                        : '${h.gan.label}${h.tenGod.label}',
                                    style: TextStyle(
                                      fontSize: denseMode ? 9 : 9.5,
                                      fontWeight: h.qiType == '本气'
                                          ? FontWeight.w700
                                          : FontWeight.w500,
                                      color: WuxingColors.getColor(h.gan.wuXing.label),
                                    ),
                                  ),
                                ),
                            ],
                          ),
                      ],
                    ),
                    const SizedBox(height: 5),
                    _simpleRow('星运', [for (final p in pillars) p.xingYun], denseMode),
                    _simpleRow('自坐', [for (final p in pillars) p.ziZuo], denseMode),
                    _simpleRow('空亡', [for (final p in pillars) p.kongWang], denseMode),
                    _simpleRow('纳音', [for (final p in pillars) p.naYin], denseMode, fontSize: 9.0),
                    const Divider(height: 9, color: CastingTokens.divider),
                    _row(
                      labelWidget: InkWell(
                        onTap: () => setState(() => _expandShenSha = !_expandShenSha),
                        child: Row(
                          children: [
                            const Text(
                              '神煞',
                              style: TextStyle(
                                fontSize: 9.5,
                                color: CastingTokens.textSecondary,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            Icon(
                              _expandShenSha ? Icons.arrow_drop_down : Icons.arrow_right,
                              size: 14,
                              color: CastingTokens.textSecondary,
                            ),
                          ],
                        ),
                      ),
                      crossAxisAlignment: CrossAxisAlignment.start,
                      cells: [
                        for (final p in pillars) _shenShaList(p, denseMode),
                      ],
                    ),
                    const SizedBox(height: 4),
                    _row(
                      label: '',
                      cells: [
                        for (final p in pillars)
                          Center(
                            child: Text(
                              BaziProAnalysis.stemBranchTag(p) ?? '',
                              style: const TextStyle(
                                fontSize: 8.5,
                                fontWeight: FontWeight.w700,
                                color: CastingTokens.traditionalGold,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _shenShaList(BaziPillar p, bool dense) {
    if (p.shenSha.isEmpty) {
      return const Center(
        child: Text('—', style: TextStyle(fontSize: 9.5, color: CastingTokens.textMuted)),
      );
    }
    final list = _expandShenSha ? p.shenSha : p.shenSha.take(3).toList();
    return Column(
      children: [
        for (final hit in list)
          InkWell(
            onTap: () => widget.onTapShenSha?.call(hit),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 1.2),
              child: Text(
                hit.name,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: dense ? 8.2 : 9.0,
                  height: 1.25,
                  color: hit.category == '吉神'
                      ? CastingTokens.accent
                      : hit.category == '凶煞'
                      ? CastingTokens.relationRed
                      : CastingTokens.textBody,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ),
        if (!_expandShenSha && p.shenSha.length > 3)
          Text(
            '+${p.shenSha.length - 3}',
            style: const TextStyle(fontSize: 8.5, color: CastingTokens.textMuted),
          ),
      ],
    );
  }

  Widget _headerCell(BaziPillar p, int index, bool isFocused, bool dense) {
    final isSelected = widget.selectedPillarIndex == index;
    return InkWell(
      onTap: () => widget.onTapPillar?.call(index),
      borderRadius: BorderRadius.circular(6),
      child: Container(
        padding: EdgeInsets.zero,
        decoration: BoxDecoration(
          color: (isSelected || isFocused)
              ? CastingTokens.accentSurface
              : Colors.transparent,
          borderRadius: BorderRadius.circular(6),
        ),
        child: Center(
          child: Text(
            _headerText(p),
            style: TextStyle(
              fontSize: dense ? 9.0 : 10.0,
              fontWeight: (isSelected || isFocused) ? FontWeight.w700 : FontWeight.w600,
              color: _isLuck(p.role)
                  ? CastingTokens.traditionalGold
                  : CastingTokens.textSecondary,
            ),
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ),
    );
  }

  Widget _ganZhiCell({
    required String label,
    required String element,
    String? badge,
    required bool isHighlighted,
    required bool dense,
    required VoidCallback onTap,
  }) {
    final color = WuxingColors.getColor(element);
    final soft = WuxingColors.getSoftColor(element);
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(7),
      child: Container(
        padding: EdgeInsets.zero,
        decoration: BoxDecoration(
          color: isHighlighted ? soft : Colors.transparent,
          borderRadius: BorderRadius.circular(7),
          border: isHighlighted ? Border.all(color: color, width: 1.2) : null,
        ),
        child: Stack(
          alignment: Alignment.center,
          children: [
            Text(
              label,
              style: TextStyle(
                fontSize: dense ? 18 : 21,
                fontWeight: FontWeight.w800,
                color: color,
                height: 1.15,
              ),
            ),
            if (badge != null)
              Positioned(
                top: 0,
                right: 2,
                child: Text(
                  badge,
                  style: const TextStyle(
                    fontSize: 8,
                    fontWeight: FontWeight.w700,
                    color: CastingTokens.textMuted,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _simpleRow(String label, List<String> values, bool dense, {double? fontSize}) {
    final fs = fontSize ?? (dense ? 9.0 : 10.0);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 1.5),
      child: _row(
        label: label,
        cells: [
          for (final v in values)
            Center(
              child: Text(
                v,
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: fs, color: CastingTokens.textBody),
                overflow: TextOverflow.ellipsis,
              ),
            ),
        ],
      ),
    );
  }

  Widget _arcRow(Widget arcStrip) => Row(
    children: [
      const SizedBox(width: _labelWidth),
      Expanded(child: arcStrip),
    ],
  );

  Widget _row({
    String? label,
    Widget? labelWidget,
    required List<Widget> cells,
    CrossAxisAlignment crossAxisAlignment = CrossAxisAlignment.center,
  }) => Row(
    crossAxisAlignment: crossAxisAlignment,
    children: [
      SizedBox(
        width: _labelWidth,
        child: labelWidget ??
            Text(
              label ?? '',
              style: const TextStyle(
                fontSize: 9.5,
                color: CastingTokens.textSecondary,
                fontWeight: FontWeight.w600,
              ),
            ),
      ),
      for (final cell in cells) Expanded(child: cell),
    ],
  );
}
