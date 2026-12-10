import 'package:flutter/material.dart';

import '../../../domain/bazi/bazi_models.dart';
import '../../../domain/bazi/bazi_strength_analyzer.dart';
import '../../../domain/wu_xing.dart';
import '../../../services/bazi/bazi_case_record.dart';
import '../../../theme/wuxing_colors.dart';
import '../../casting/casting_tokens.dart';

/// 专业详析子页（对齐 `docs/bazi_detail_ui_design.svg`）。
class BaziDetailView extends StatefulWidget {
  const BaziDetailView({
    super.key,
    required this.chart,
    required this.activePillars,
    this.record,
    this.onTapShenSha,
    this.onEditNote,
  });

  final BaziChart chart;
  final List<BaziPillar> activePillars;
  final BaziCaseRecord? record;
  final ValueChanged<BaziShenShaHit>? onTapShenSha;
  final VoidCallback? onEditNote;

  @override
  State<BaziDetailView> createState() => _BaziDetailViewState();
}

class _BaziDetailViewState extends State<BaziDetailView> {
  bool _weighted = true;

  @override
  Widget build(BuildContext context) {
    final report = BaziStrengthAnalyzer.analyze(widget.chart);
    final total = _weighted
        ? report.weightedScores.values.fold(0.0, (a, b) => a + b)
        : report.explicitCounts.values.fold(0, (a, b) => a + b).toDouble();
    final samePct = (report.samePartyRatio * 100).round();
    final otherPct = 100 - samePct;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _card(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  const Text(
                    '五行能量与旺衰透视',
                    style: TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w700,
                      color: CastingTokens.textPrimary,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                    decoration: BoxDecoration(
                      color: CastingTokens.accentSurface,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      report.summaryLabel,
                      style: const TextStyle(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w700,
                        color: CastingTokens.accent,
                      ),
                    ),
                  ),
                  const Spacer(),
                  _weightToggle(),
                ],
              ),
              const SizedBox(height: 12),
              for (final w in WuXing.values)
                Padding(
                  padding: const EdgeInsets.only(bottom: 7),
                  child: Row(
                    children: [
                      SizedBox(
                        width: 24,
                        child: Text(
                          w.label,
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: WuxingColors.getColor(w.label),
                          ),
                        ),
                      ),
                      Expanded(
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(5),
                          child: LinearProgressIndicator(
                            minHeight: 9,
                            value: total == 0
                                ? 0
                                : (_weighted
                                        ? report.weightedScores[w]!
                                        : report.explicitCounts[w]!.toDouble()) /
                                    total,
                            backgroundColor: WuxingColors.getSoftColor(w.label),
                            color: WuxingColors.getColor(w.label),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      SizedBox(
                        width: 42,
                        child: Text(
                          _weighted
                              ? '${((report.weightedScores[w]! / (total == 0 ? 1 : total)) * 100).round()}%'
                              : '${report.explicitCounts[w]}个',
                          textAlign: TextAlign.right,
                          style: const TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: CastingTokens.textBody,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              const SizedBox(height: 6),
              Row(
                children: [
                  _indicator(
                    '得令',
                    report.deLing
                        ? '月令${report.monthSeasonState}'
                        : '失令(${report.monthSeasonState})',
                    report.deLing,
                  ),
                  const SizedBox(width: 6),
                  _indicator(
                    '得地',
                    report.deDi ? '通根${report.rootPillars.join()}' : '无强根',
                    report.deDi,
                  ),
                  const SizedBox(width: 6),
                  _indicator(
                    '得势',
                    report.deShi ? '透干${report.stemHelpCount}助' : '无透助',
                    report.deShi,
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Text(
                    '同类（比劫印）$samePct%',
                    style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: CastingTokens.accent,
                    ),
                  ),
                  const Spacer(),
                  Text(
                    '异类（食伤财官）$otherPct%',
                    style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: CastingTokens.traditionalGold,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 5),
              ClipRRect(
                borderRadius: BorderRadius.circular(5),
                child: LinearProgressIndicator(
                  minHeight: 10,
                  value: report.samePartyRatio,
                  backgroundColor: const Color(0xFFFBF6EC),
                  color: CastingTokens.accent,
                ),
              ),
              const SizedBox(height: 6),
              const Text(
                '仅提供客观量化结构参考，不作武断吉凶断语',
                style: TextStyle(fontSize: 10.5, color: CastingTokens.textMuted),
              ),
            ],
          ),
        ),
        const SizedBox(height: 10),
        _card(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  const Text(
                    '胎元 · 命宫 · 身宫',
                    style: TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w700,
                      color: CastingTokens.textPrimary,
                    ),
                  ),
                  const Spacer(),
                  Text(
                    '人元司令：${widget.chart.termInfo.commanderStem.label}',
                    style: const TextStyle(
                      fontSize: 11,
                      color: CastingTokens.textMuted,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  _auxCard('胎元', widget.chart.taiYuan),
                  const SizedBox(width: 8),
                  _auxCard('命宫', widget.chart.mingGong),
                  const SizedBox(width: 8),
                  _auxCard('身宫', widget.chart.shenGong),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 10),
        _shenShaOverviewCard(),
        const SizedBox(height: 10),
        _noteCard(),
      ],
    );
  }

  Widget _weightToggle() {
    return Container(
      padding: const EdgeInsets.all(2),
      decoration: BoxDecoration(
        color: CastingTokens.chipSurface,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: CastingTokens.border),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _toggleItem('含藏干', _weighted, () => setState(() => _weighted = true)),
          _toggleItem('显性8字', !_weighted, () => setState(() => _weighted = false)),
        ],
      ),
    );
  }

  Widget _toggleItem(String text, bool active, VoidCallback onTap) => InkWell(
    onTap: onTap,
    borderRadius: BorderRadius.circular(6),
    child: Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
      decoration: BoxDecoration(
        color: active ? CastingTokens.accent : Colors.transparent,
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        text,
        style: TextStyle(
          fontSize: 10,
          fontWeight: active ? FontWeight.w700 : FontWeight.w500,
          color: active ? CastingTokens.surface : CastingTokens.textSecondary,
        ),
      ),
    ),
  );

  Widget _indicator(String title, String detail, bool active) => Expanded(
    child: Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 7),
      decoration: BoxDecoration(
        color: active ? CastingTokens.accentSurface : CastingTokens.surfaceSoft,
        borderRadius: BorderRadius.circular(9),
        border: Border.all(
          color: active ? CastingTokens.accentBorder : CastingTokens.border,
        ),
      ),
      child: Column(
        children: [
          Text(
            title,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              color: active ? CastingTokens.accent : CastingTokens.textSecondary,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            detail,
            style: const TextStyle(
              fontSize: 10.5,
              fontWeight: FontWeight.w600,
              color: CastingTokens.textPrimary,
            ),
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    ),
  );

  Widget _auxCard(String title, GanZhiPair pair) => Expanded(
    child: Container(
      padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 6),
      decoration: BoxDecoration(
        color: CastingTokens.surfaceSoft,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: CastingTokens.border),
      ),
      child: Column(
        children: [
          Text(
            title,
            style: const TextStyle(fontSize: 10.5, color: CastingTokens.textSecondary),
          ),
          const SizedBox(height: 4),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                pair.gan.label,
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                  color: WuxingColors.getColor(pair.gan.wuXing.label),
                ),
              ),
              Text(
                pair.zhi.label,
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                  color: WuxingColors.getColor(pair.zhi.wuXing.label),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            '${pair.naYin}·空${pair.kongWang}',
            style: const TextStyle(fontSize: 9.5, color: CastingTokens.textSecondary),
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    ),
  );

  Widget _shenShaOverviewCard() {
    final grouped = <String, List<(String, BaziShenShaHit)>>{
      '吉神': [],
      '中性': [],
      '凶煞': [],
    };
    for (final p in widget.activePillars) {
      final colName = p.role.label.substring(0, 1);
      for (final hit in p.shenSha) {
        (grouped[hit.category] ?? grouped['中性']!).add((colName, hit));
      }
    }
    return _card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Row(
            children: [
              Text(
                '神煞分类总览',
                style: TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w700,
                  color: CastingTokens.textPrimary,
                ),
              ),
              Spacer(),
              Text(
                '点击神煞查看查法',
                style: TextStyle(fontSize: 10.5, color: CastingTokens.textMuted),
              ),
            ],
          ),
          const SizedBox(height: 8),
          for (final cat in ['吉神', '中性', '凶煞'])
            if (grouped[cat]!.isNotEmpty) ...[
              Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SizedBox(
                      width: 34,
                      child: Padding(
                        padding: const EdgeInsets.only(top: 4),
                        child: Text(
                          cat,
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            color: cat == '吉神'
                                ? CastingTokens.accent
                                : cat == '凶煞'
                                ? CastingTokens.relationRed
                                : CastingTokens.textBody,
                          ),
                        ),
                      ),
                    ),
                    Expanded(
                      child: Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        children: [
                          for (final (col, hit) in grouped[cat]!)
                            InkWell(
                              onTap: () => widget.onTapShenSha?.call(hit),
                              borderRadius: BorderRadius.circular(6),
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 4,
                                ),
                                decoration: BoxDecoration(
                                  color: cat == '吉神'
                                      ? CastingTokens.accentSurface
                                      : cat == '凶煞'
                                      ? CastingTokens.relationRedSurface
                                      : CastingTokens.chipSurface,
                                  borderRadius: BorderRadius.circular(6),
                                ),
                                child: Text(
                                  '$col·${hit.name}',
                                  style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w600,
                                    color: cat == '吉神'
                                        ? CastingTokens.accent
                                        : cat == '凶煞'
                                        ? CastingTokens.relationRed
                                        : CastingTokens.textBody,
                                  ),
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
        ],
      ),
    );
  }

  Widget _noteCard() {
    final note = widget.record?.note ?? '';
    return _card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const Text(
                '命例批注',
                style: TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w700,
                  color: CastingTokens.textPrimary,
                ),
              ),
              const Spacer(),
              if (widget.record != null)
                InkWell(
                  onTap: widget.onEditNote,
                  borderRadius: BorderRadius.circular(7),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: CastingTokens.accentSurface,
                      borderRadius: BorderRadius.circular(7),
                    ),
                    child: const Text(
                      '编辑',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: CastingTokens.accent,
                      ),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: CastingTokens.surfaceSoft,
              borderRadius: BorderRadius.circular(9),
              border: Border.all(color: CastingTokens.border),
            ),
            child: Text(
              note.isEmpty ? '暂无批注（点击右上角「编辑」记录命主背景与岁运反馈）' : note,
              style: TextStyle(
                fontSize: 12,
                color: note.isEmpty ? CastingTokens.textMuted : CastingTokens.textBody,
                height: 1.4,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _card({required Widget child}) => Container(
    padding: const EdgeInsets.all(12),
    decoration: BoxDecoration(
      color: CastingTokens.surface,
      borderRadius: BorderRadius.circular(14),
      border: Border.all(color: CastingTokens.border),
    ),
    child: child,
  );
}
