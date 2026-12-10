import 'package:flutter/material.dart';

import '../../domain/bazi/bazi_hidden_stems.dart';
import '../../domain/bazi/bazi_liuqin_analysis.dart';
import '../../domain/bazi/bazi_luck_engine.dart';
import '../../domain/bazi/bazi_models.dart';
import '../../domain/bazi/bazi_pro_analysis.dart';
import '../../domain/bazi/bazi_relations.dart';
import '../../domain/bazi/bazi_relations_engine.dart';
import '../../domain/bazi/bazi_shensha_engine.dart';
import '../../domain/bazi/bazi_twelve_stages.dart';
import '../../services/bazi/bazi_case_record.dart';
import '../casting/casting_tokens.dart';
import 'widgets/bazi_app_bar.dart';
import 'widgets/bazi_detail_view.dart';
import 'widgets/bazi_luck_panel.dart';
import 'widgets/bazi_pillar_grid.dart';
import 'widgets/bazi_relation_overlay.dart';

/// 四柱八字命盘主视图（专业细盘 | 旺衰详析 | 断事笔记 三段，含干支/流通/宫位/六亲连线）。
class BaziChartPage extends StatefulWidget {
  const BaziChartPage({
    super.key,
    this.chart,
    this.record,
    this.shenShaEngine,
    this.modeSwitch,
    this.onGoInput,
    this.onToggleFavorite,
    this.onUpdateNote,
  });

  final BaziChart? chart;
  final BaziCaseRecord? record;
  final BaziShenShaEngine? shenShaEngine;
  final Widget? modeSwitch;
  final VoidCallback? onGoInput;
  final ValueChanged<bool>? onToggleFavorite;
  final ValueChanged<String>? onUpdateNote;

  @override
  State<BaziChartPage> createState() => _BaziChartPageState();
}

class _BaziChartPageState extends State<BaziChartPage> {
  int _subTabIndex = 0; // 0: 专业细盘, 1: 旺衰详析, 2: 断事笔记
  bool _showTaiMingShen = false;
  int? _selectedDaYunIndex;
  int? _selectedLiuNianIndex;
  int? _selectedLiuYueIndex;
  int? _selectedPillarIndex;
  BaziRelationViewMode _viewMode = BaziRelationViewMode.ganZhi;
  BaziRelationCategory? _categoryFilter;
  bool _includeLuckRelations = true;
  String? _selectedRelative;
  String? _focusedRelationId;
  late final TextEditingController _noteCtrl = TextEditingController(
    text: widget.record?.note ?? '',
  );

  @override
  void initState() {
    super.initState();
    _initDefaultLuck();
  }

  void _initDefaultLuck() {
    final chart = widget.chart;
    if (chart == null || chart.daYun.isEmpty) {
      _selectedDaYunIndex = null;
      _selectedLiuNianIndex = null;
      _selectedLiuYueIndex = null;
      return;
    }
    final nowYear = DateTime.now().year;
    final dyIdx = chart.daYun.indexWhere((d) => nowYear >= d.startYear && nowYear <= d.endYear);
    _selectedDaYunIndex = dyIdx >= 0 ? dyIdx : 0;
    final dy = chart.daYun[_selectedDaYunIndex!];
    if (dy.liuNian.isNotEmpty) {
      final lnIdx = dy.liuNian.indexWhere((n) => n.year == nowYear);
      _selectedLiuNianIndex = lnIdx >= 0 ? lnIdx : 0;
    } else {
      _selectedLiuNianIndex = null;
    }
    _selectedLiuYueIndex = null;
  }

  @override
  void didUpdateWidget(covariant BaziChartPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!identical(oldWidget.chart, widget.chart)) {
      _initDefaultLuck();
      _selectedPillarIndex = null;
      _focusedRelationId = null;
      _selectedRelative = null;
    }
    if (oldWidget.record?.note != widget.record?.note) {
      _noteCtrl.text = widget.record?.note ?? '';
    }
  }

  @override
  void dispose() {
    _noteCtrl.dispose();
    super.dispose();
  }

  /// 问真专业细盘列顺序：岁运在左（[流月] | 流年 | 大运）+ 分隔线 + 原局（年 | 月 | 日 | 时）。
  List<BaziPillar> _activePillars(BaziChart chart) {
    final list = <BaziPillar>[];
    if (_selectedDaYunIndex != null) {
      final dy = chart.daYun[_selectedDaYunIndex!];
      if (_selectedLiuNianIndex != null) {
        final ln = dy.liuNian[_selectedLiuNianIndex!];
        if (_selectedLiuYueIndex != null) {
          final months = BaziLuckEngine.liuYueOf(ln.year, chart.dayMaster);
          if (_selectedLiuYueIndex! < months.length) {
            final lm = months[_selectedLiuYueIndex!];
            list.add(_luckPillar(
              PillarRole.liuYue,
              lm.gan,
              lm.zhi,
              lm.tenGod,
              baziTwelveStage(chart.dayMaster, lm.zhi),
              baziTwelveStage(lm.gan, lm.zhi),
              lm.naYin,
              chart,
            ));
          }
        }
        list.add(_luckPillar(PillarRole.liuNian, ln.gan, ln.zhi, ln.tenGod, ln.xingYun, ln.ziZuo, ln.naYin, chart));
      }
      list.add(_luckPillar(PillarRole.daYun, dy.gan, dy.zhi, dy.tenGod, dy.xingYun, dy.ziZuo, dy.naYin, chart));
    }
    list.addAll(chart.pillars);
    if (_showTaiMingShen) {
      list.add(_auxPillar(PillarRole.liuYue, chart.taiYuan, chart)); // 复用轻量展示
    }
    return widget.shenShaEngine?.attachToPillars(list) ?? list;
  }

  BaziPillar _luckPillar(
    PillarRole role,
    dynamic gan,
    dynamic zhi,
    String tenGod,
    String xingYun,
    String ziZuo,
    String naYin,
    BaziChart chart,
  ) => BaziPillar(
    role: role,
    gan: gan,
    zhi: zhi,
    tenGod: tenGod,
    hiddenStems: hiddenStemsFor(zhi, chart.dayMaster),
    xingYun: xingYun,
    ziZuo: ziZuo,
    naYin: naYin,
    kongWang: '—',
    isKongWangByDay: false,
  );

  BaziPillar _auxPillar(PillarRole role, GanZhiPair pair, BaziChart chart) => BaziPillar(
    role: role,
    gan: pair.gan,
    zhi: pair.zhi,
    tenGod: '胎元',
    hiddenStems: hiddenStemsFor(pair.zhi, chart.dayMaster),
    xingYun: '—',
    ziZuo: '—',
    naYin: pair.naYin,
    kongWang: pair.kongWang,
    isKongWangByDay: false,
  );

  Future<void> _showShenShaDetail(BaziShenShaHit hit) async {
    await showDialog<void>(
      context: context,
      builder: (_) => AlertDialog(
        title: Text('${hit.name}（${hit.category}）'),
        content: Text(hit.basisDesc),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('知道了'),
          ),
        ],
      ),
    );
  }

  Future<void> _editNoteDialog() async {
    final rec = widget.record;
    if (rec == null) return;
    final ctrl = TextEditingController(text: rec.note);
    final saved = await showDialog<String>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('断事笔记'),
        content: TextField(
          controller: ctrl,
          maxLines: 4,
          decoration: const InputDecoration(hintText: '输入断语验证、命主背景或笔记'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('取消'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(ctrl.text.trim()),
            child: const Text('保存'),
          ),
        ],
      ),
    );
    if (saved != null) widget.onUpdateNote?.call(saved);
  }

  @override
  Widget build(BuildContext context) {
    final chart = widget.chart;
    if (chart == null) {
      return Scaffold(
        backgroundColor: CastingTokens.page,
        body: SafeArea(
          top: true,
          bottom: false,
          child: Column(
            children: [
              BaziAppBar(subtitle: '四柱八字 · 专业细盘', modeSwitch: widget.modeSwitch),
              Expanded(
                child: Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Text(
                        '尚未排盘',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          color: CastingTokens.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 8),
                      FilledButton(onPressed: widget.onGoInput, child: const Text('去排盘')),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    }

    final activePillars = _activePillars(chart);
    final relOptions = BaziLiuQinAnalysis.relativeOptions(chart.input.gender);
    final effectiveRel = _selectedRelative ?? relOptions.first;

    Set<int> highlightedPillars = const {};
    late List<BaziRelation> modeRelations;
    String? analysisSummary;
    if (_viewMode == BaziRelationViewMode.liuTong) {
      modeRelations = BaziProAnalysis.liuTongLinks(activePillars);
      analysisSummary = BaziProAnalysis.liuTongSummary(activePillars);
    } else if (_viewMode == BaziRelationViewMode.gongWei) {
      modeRelations = BaziProAnalysis.gongWeiLinks(activePillars);
      analysisSummary = BaziProAnalysis.gongWeiSummary(activePillars);
    } else if (_viewMode == BaziRelationViewMode.liuQin) {
      final res = BaziLiuQinAnalysis.focus(
        pillars: activePillars,
        gender: chart.input.gender,
        relative: effectiveRel,
        dayMaster: chart.dayMaster,
      );
      highlightedPillars = res.highlightedPillars;
      modeRelations = res.relations;
      analysisSummary = res.summary;
    } else {
      modeRelations = BaziRelationsEngine.analyze(activePillars);
    }

    final filtered = modeRelations.where((r) {
      if (!_includeLuckRelations && r.involvesLuck) return false;
      if (_viewMode == BaziRelationViewMode.ganZhi) {
        if (_categoryFilter != null && r.category != _categoryFilter) return false;
        if (_categoryFilter == null && r.category == BaziRelationCategory.ke) return false;
      }
      if (_selectedPillarIndex != null && !r.pillarIndices.contains(_selectedPillarIndex)) {
        return false;
      }
      return true;
    }).toList();

    final focused = _focusedRelationId == null
        ? null
        : filtered.where((r) => r.id == _focusedRelationId).firstOrNull;
    final stemRelations = filtered.where((r) => r.scope == BaziRelationScope.stem).toList();
    final branchRelations = filtered.where((r) => r.scope == BaziRelationScope.branch).toList();

    return Scaffold(
      backgroundColor: CastingTokens.page,
      body: SafeArea(
        top: true,
        bottom: false,
        child: Column(
          children: [
            BaziAppBar(subtitle: '四柱八字 · 专业细盘', modeSwitch: widget.modeSwitch),
            Padding(
              padding: const EdgeInsets.fromLTRB(10, 6, 10, 0),
              child: _subTabBar(),
            ),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(10, 6, 10, 24),
                child: switch (_subTabIndex) {
                  0 => Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _compactHeader(chart),
                      const SizedBox(height: 6),
                      BaziPillarGrid(
                        pillars: activePillars,
                        stemRelations: stemRelations,
                        branchRelations: branchRelations,
                        focusedRelation: focused,
                        highlightedPillars: highlightedPillars,
                        selectedPillarIndex: _selectedPillarIndex,
                        palaceHeaders: _viewMode == BaziRelationViewMode.gongWei,
                        onTapPillar: (idx) => setState(() {
                          _selectedPillarIndex = _selectedPillarIndex == idx ? null : idx;
                          _focusedRelationId = null;
                        }),
                        onTapShenSha: _showShenShaDetail,
                      ),
                      const SizedBox(height: 6),
                      _relationToolbar(
                        activePillars,
                        filtered,
                        activePillars.length > 4,
                        relOptions,
                        effectiveRel,
                        analysisSummary,
                      ),
                      const SizedBox(height: 6),
                      BaziLuckPanel(
                        chart: chart,
                        selectedDaYunIndex: _selectedDaYunIndex,
                        selectedLiuNianIndex: _selectedLiuNianIndex,
                        selectedLiuYueIndex: _selectedLiuYueIndex,
                        onSelectDaYun: (idx) => setState(() {
                          _selectedDaYunIndex = idx;
                          _selectedLiuNianIndex = idx == null ? null : 0;
                          _selectedLiuYueIndex = null;
                          _selectedPillarIndex = null;
                          _focusedRelationId = null;
                        }),
                        onSelectLiuNian: (idx) => setState(() {
                          _selectedLiuNianIndex = idx;
                          _selectedLiuYueIndex = null;
                          _focusedRelationId = null;
                        }),
                        onSelectLiuYue: (idx) => setState(() {
                          _selectedLiuYueIndex = idx;
                          _focusedRelationId = null;
                        }),
                      ),
                    ],
                  ),
                  1 => BaziDetailView(
                    chart: chart,
                    activePillars: activePillars,
                    record: widget.record,
                    onTapShenSha: _showShenShaDetail,
                    onEditNote: _editNoteDialog,
                  ),
                  _ => _notesView(chart),
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _subTabBar() => Container(
    padding: const EdgeInsets.all(3),
    decoration: BoxDecoration(
      color: CastingTokens.surface,
      borderRadius: BorderRadius.circular(10),
      border: Border.all(color: CastingTokens.border),
    ),
    child: Row(
      children: [
        _subTabBtn(const Key('bazi_subtab_chart'), '专业细盘', _subTabIndex == 0, () => setState(() => _subTabIndex = 0)),
        _subTabBtn(const Key('bazi_subtab_detail'), '旺衰详析', _subTabIndex == 1, () => setState(() => _subTabIndex = 1)),
        _subTabBtn(const Key('bazi_subtab_notes'), '断事笔记', _subTabIndex == 2, () => setState(() => _subTabIndex = 2)),
      ],
    ),
  );

  Widget _subTabBtn(Key key, String label, bool active, VoidCallback onTap) => Expanded(
    child: InkWell(
      key: key,
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 6),
        decoration: BoxDecoration(
          color: active ? CastingTokens.accentSurface : Colors.transparent,
          borderRadius: BorderRadius.circular(8),
          border: active ? Border.all(color: CastingTokens.accentBorder) : null,
        ),
        child: Center(
          child: Text(
            label,
            style: TextStyle(
              fontSize: 11.5,
              fontWeight: active ? FontWeight.w700 : FontWeight.w600,
              color: active ? CastingTokens.accent : CastingTokens.textSecondary,
            ),
          ),
        ),
      ),
    ),
  );

  Widget _compactHeader(BaziChart chart) {
    final name = chart.input.name.isEmpty ? '未命名命例' : chart.input.name;
    final eff = chart.effectiveTime;
    final solarText =
        '${eff.year}-${eff.month.toString().padLeft(2, '0')}-${eff.day.toString().padLeft(2, '0')} '
        '${eff.hour.toString().padLeft(2, '0')}:${eff.minute.toString().padLeft(2, '0')}';
    final rec = widget.record;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
      decoration: BoxDecoration(
        color: CastingTokens.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: CastingTokens.border),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
            decoration: BoxDecoration(
              color: CastingTokens.accentSurface,
              borderRadius: BorderRadius.circular(6),
            ),
            child: Text(
              chart.input.gender.zaoLabel,
              style: const TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.w700,
                color: CastingTokens.accent,
              ),
            ),
          ),
          const SizedBox(width: 7),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '$name · ${chart.input.useTrueSolarTime ? '真太阳 ' : ''}$solarText',
                  style: const TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                    color: CastingTokens.textPrimary,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
                Text(
                  '${chart.lunarLabel} · ${chart.termInfo.elapsedText} · ${chart.termInfo.commanderStem.label}司令',
                  style: const TextStyle(fontSize: 9.8, color: CastingTokens.textSecondary),
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
          const Text('胎元', style: TextStyle(fontSize: 10, color: CastingTokens.textSecondary)),
          Transform.scale(
            scale: 0.72,
            child: Switch.adaptive(
              key: const Key('bazi_tai_ming_shen_switch'),
              value: _showTaiMingShen,
              onChanged: (v) => setState(() => _showTaiMingShen = v),
            ),
          ),
          if (rec != null)
            InkWell(
              onTap: () => widget.onToggleFavorite?.call(!rec.isFavorite),
              child: Icon(
                rec.isFavorite ? Icons.star : Icons.star_border,
                size: 19,
                color: rec.isFavorite ? CastingTokens.traditionalGold : CastingTokens.textSecondary,
              ),
            ),
        ],
      ),
    );
  }

  Widget _relationToolbar(
    List<BaziPillar> activePillars,
    List<BaziRelation> filtered,
    bool hasLuck,
    List<String> relOptions,
    String effectiveRel,
    String? analysisSummary,
  ) {
    return Container(
      padding: const EdgeInsets.all(9),
      decoration: BoxDecoration(
        color: CastingTokens.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: CastingTokens.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                for (final mode in BaziRelationViewMode.values) ...[
                  _modePill(mode),
                  const SizedBox(width: 5),
                ],
                if (hasLuck) ...[
                  const SizedBox(width: 4),
                  InkWell(
                    onTap: () => setState(() {
                      _includeLuckRelations = !_includeLuckRelations;
                      _focusedRelationId = null;
                    }),
                    borderRadius: BorderRadius.circular(10),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        color: _includeLuckRelations ? const Color(0xFFFBF6EC) : CastingTokens.chipSurface,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(
                          color: _includeLuckRelations ? CastingTokens.traditionalGold : CastingTokens.border,
                        ),
                      ),
                      child: Text(
                        _includeLuckRelations ? '含岁运' : '仅原局',
                        style: TextStyle(
                          fontSize: 10.5,
                          fontWeight: FontWeight.w700,
                          color: _includeLuckRelations ? CastingTokens.traditionalGold : CastingTokens.textSecondary,
                        ),
                      ),
                    ),
                  ),
                ],
                if (_selectedPillarIndex != null || _focusedRelationId != null) ...[
                  const SizedBox(width: 6),
                  InkWell(
                    onTap: () => setState(() {
                      _selectedPillarIndex = null;
                      _focusedRelationId = null;
                    }),
                    child: const Text(
                      '清除聚焦',
                      style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w700, color: CastingTokens.accent),
                    ),
                  ),
                ],
              ],
            ),
          ),
          if (_viewMode == BaziRelationViewMode.ganZhi) ...[
            const SizedBox(height: 6),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  _catChip('全部', null),
                  for (final c in BaziRelationCategory.values) ...[
                    const SizedBox(width: 5),
                    _catChip(c.label, c),
                  ],
                ],
              ),
            ),
          ] else if (_viewMode == BaziRelationViewMode.liuQin) ...[
            const SizedBox(height: 6),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  for (final r in relOptions) ...[
                    InkWell(
                      onTap: () => setState(() {
                        _selectedRelative = r;
                        _focusedRelationId = null;
                      }),
                      borderRadius: BorderRadius.circular(10),
                      child: Container(
                        margin: const EdgeInsets.only(right: 6),
                        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                        decoration: BoxDecoration(
                          color: effectiveRel == r ? CastingTokens.accentSurface : CastingTokens.chipSurface,
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(
                            color: effectiveRel == r ? CastingTokens.accent : CastingTokens.border,
                          ),
                        ),
                        child: Text(
                          r,
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: effectiveRel == r ? FontWeight.w700 : FontWeight.w500,
                            color: effectiveRel == r ? CastingTokens.accent : CastingTokens.textBody,
                          ),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
          const SizedBox(height: 6),
          if (analysisSummary != null) ...[
            Container(
              key: const Key('bazi_view_analysis_summary'),
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
              decoration: BoxDecoration(
                color: CastingTokens.surfaceSoft,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: CastingTokens.divider),
              ),
              child: Text(
                analysisSummary,
                style: const TextStyle(
                  fontSize: 11,
                  height: 1.45,
                  color: CastingTokens.textBody,
                ),
              ),
            ),
            const SizedBox(height: 6),
          ],
          if (filtered.isEmpty)
            const Text(
              '当前视角下暂无可连线关系',
              style: TextStyle(fontSize: 11, color: CastingTokens.textMuted),
            )
          else
            ..._groupedRelationChips(activePillars, filtered),
        ],
      ),
    );
  }

  List<Widget> _groupedRelationChips(
    List<BaziPillar> pillars,
    List<BaziRelation> filtered,
  ) {
    String bucketOf(BaziRelation r) {
      final roles = {
        for (final idx in r.pillarIndices)
          if (idx >= 0 && idx < pillars.length) pillars[idx].role,
      };
      if (roles.contains(PillarRole.liuYue)) return '流月';
      if (roles.contains(PillarRole.liuNian)) return '流年';
      if (roles.contains(PillarRole.daYun)) return '大运';
      return '原盘';
    }

    const order = ['原盘', '大运', '流年', '流月'];
    final groups = <String, List<BaziRelation>>{
      for (final k in order) k: [],
    };
    for (final r in filtered) {
      groups[bucketOf(r)]!.add(r);
    }

    return [
      for (final key in order)
        if (groups[key]!.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(bottom: 5),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 34,
                  margin: const EdgeInsets.only(top: 2, right: 6),
                  padding: const EdgeInsets.symmetric(vertical: 2),
                  decoration: BoxDecoration(
                    color: key == '原盘' ? CastingTokens.accentSurface : const Color(0xFFFBF6EC),
                    borderRadius: BorderRadius.circular(5),
                  ),
                  child: Center(
                    child: Text(
                      key,
                      style: TextStyle(
                        fontSize: 9.5,
                        fontWeight: FontWeight.w700,
                        color: key == '原盘' ? CastingTokens.accent : CastingTokens.traditionalGold,
                      ),
                    ),
                  ),
                ),
                Expanded(
                  child: Wrap(
                    spacing: 5,
                    runSpacing: 5,
                    children: [
                      for (final r in groups[key]!)
                        InkWell(
                          key: Key('bazi_rel_${r.id}'),
                          onTap: () => setState(() {
                            _focusedRelationId = _focusedRelationId == r.id ? null : r.id;
                          }),
                          borderRadius: BorderRadius.circular(8),
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3.5),
                            decoration: BoxDecoration(
                              color: _focusedRelationId == r.id
                                  ? baziRelationColor(r.category).withValues(alpha: 0.16)
                                  : CastingTokens.surfaceSoft,
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(
                                color: _focusedRelationId == r.id
                                    ? baziRelationColor(r.category)
                                    : CastingTokens.border,
                              ),
                            ),
                            child: Text(
                              _viewMode == BaziRelationViewMode.ganZhi
                                  ? '${r.scope == BaziRelationScope.stem ? '干' : '支'}·${r.label}'
                                  : r.label,
                              style: TextStyle(
                                fontSize: 10.5,
                                fontWeight: _focusedRelationId == r.id ? FontWeight.w700 : FontWeight.w500,
                                color: baziRelationColor(r.category),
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
    ];
  }

  Widget _modePill(BaziRelationViewMode mode) {
    final active = _viewMode == mode;
    return InkWell(
      key: Key('bazi_view_${mode.name}'),
      onTap: () => setState(() {
        _viewMode = mode;
        _focusedRelationId = null;
      }),
      borderRadius: BorderRadius.circular(11),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4.5),
        decoration: BoxDecoration(
          color: active ? CastingTokens.accent : CastingTokens.chipSurface,
          borderRadius: BorderRadius.circular(11),
          border: Border.all(color: active ? CastingTokens.accent : CastingTokens.border),
        ),
        child: Text(
          mode.label,
          style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w700,
            color: active ? CastingTokens.surface : CastingTokens.textBody,
          ),
        ),
      ),
    );
  }

  Widget _catChip(String label, BaziRelationCategory? cat) {
    final selected = _categoryFilter == cat;
    return InkWell(
      onTap: () => setState(() {
        _categoryFilter = cat;
        _focusedRelationId = null;
      }),
      borderRadius: BorderRadius.circular(9),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3.5),
        decoration: BoxDecoration(
          color: selected ? CastingTokens.accentSurface : CastingTokens.surfaceSoft,
          borderRadius: BorderRadius.circular(9),
          border: Border.all(color: selected ? CastingTokens.accentBorder : CastingTokens.border),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 10.5,
            fontWeight: FontWeight.w600,
            color: selected ? CastingTokens.accent : CastingTokens.textSecondary,
          ),
        ),
      ),
    );
  }

  Widget _notesView(BaziChart chart) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: CastingTokens.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: CastingTokens.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text(
            '断事笔记',
            style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: CastingTokens.textPrimary),
          ),
          const SizedBox(height: 8),
          TextField(
            controller: _noteCtrl,
            maxLines: 7,
            decoration: const InputDecoration(
              hintText: '记录命主反馈、岁运应期、格局推演心得…',
            ),
          ),
          const SizedBox(height: 12),
          Align(
            alignment: Alignment.centerRight,
            child: FilledButton(
              onPressed: () {
                widget.onUpdateNote?.call(_noteCtrl.text.trim());
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('断事笔记已保存')),
                );
              },
              style: FilledButton.styleFrom(backgroundColor: CastingTokens.accent),
              child: const Text('保存笔记'),
            ),
          ),
        ],
      ),
    );
  }
}
