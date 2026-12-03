import 'package:flutter/material.dart';

import '../../domain/hexagram_case.dart';
import '../../domain/relation_endpoint.dart';
import '../../domain/relation_type.dart';
import '../../domain/rules/evidence/derived_evidence.dart';
import '../../domain/rules/engine/rule_trace.dart';
import '../../domain/shensha/shensha_note_store.dart';
import '../../services/relation_annotation_store.dart';
import 'review_case_adapter.dart';
import 'review_demo_data.dart';
import 'review_page_state.dart';
import 'relation_display_model.dart';
import 'fuyin_fanyin_relations.dart';
import 'hidden_deity_badges.dart';
import 'hua_jue_relations.dart';
import 'jin_tui_shen.dart';
import 'line_corner_badges.dart';
import 'month_day_special_relations.dart';
import 'ordinary_relation_direction_label.dart';
import 'sanhe_relations.dart';
import 'tomb_relations.dart';
import 'xing_hai_relations.dart';
import 'yongshen_relations.dart';
import 'widgets/review_app_bar.dart';
import 'widgets/review_basic_info_card.dart';
import 'widgets/review_time_card.dart';
import 'widgets/review_hexagram_result_table.dart';
import 'widgets/review_shensha_card.dart';
import 'widgets/review_shensha_detail_dialog.dart';
import 'widgets/review_relation_toolbar.dart';
import 'widgets/relation_overlay.dart';
import 'widgets/relation_detail_sheet.dart';
import 'widgets/review_evidence_card.dart';
import 'widgets/review_rule_runs_card.dart';
import '../rules/widgets/rule_trace_tree.dart';
import '../casting/casting_tokens.dart';

/// 审卦页 —— 审卦一屏版（GUAYAN-2.0 审卦首屏总基准）。
///
/// 一屏先看完整：基本信息（问事/公历/农历/meta）→ 四柱 → 紧凑神煞 →
/// 完整卦盘（主/变卦标题 + 六行排盘，六亲地支与纳音拆两行、无省略号）。
/// 「关系焦点」不再常驻大卡：点击某一爻 → 高亮该爻 → Bottom Sheet
/// （当前爻关系列表 / 规则依据 / 关系备注 / 进入关系页）。
///
/// 数据接入：App Shell 传入最近排盘结果 [latestCase]；测试可注入
/// [initialCase] / [initialProfile]；皆无时渲染视觉定稿演示排盘。
class ReviewPage extends StatelessWidget {
  const ReviewPage({
    super.key,
    this.latestCase,
    this.initialCase,
    this.initialProfile,
    this.onOpenRelations,
    this.useDemoFallback = true,
    this.shenShaNoteStore,
    this.relationAnnotationStore,
    this.onRecompute,
    this.onOpenRules,
  });

  /// App Shell 传入的最近排盘结果；null 时回退演示排盘。
  final HexagramCase? latestCase;

  /// 测试注入（优先于 [latestCase]）。
  final HexagramCase? initialCase;

  /// 测试注入的传统排盘档案（与 [initialCase] 搭配使用）。
  final ReviewTraditionalProfile? initialProfile;

  /// 点爻弹层「进入关系页」回调（App Shell 切换到关系 Tab）。
  final VoidCallback? onOpenRelations;

  /// 仅测试/视觉基准允许演示数据；真实 App 路径关闭此回退。
  final bool useDemoFallback;
  final ShenShaNoteStore? shenShaNoteStore;
  final RelationAnnotationStore? relationAnnotationStore;
  final VoidCallback? onRecompute;
  final VoidCallback? onOpenRules;

  @override
  Widget build(BuildContext context) {
    final provided = initialCase ?? latestCase;
    final state = provided == null && useDemoFallback
        ? ReviewCaseAdapter.adapt(
            ReviewDemoData.hexagramCase(),
            profile: initialProfile ?? ReviewDemoData.profile(),
          )
        : provided == null
        ? ReviewPageState(
            question: '尚未生成排盘',
            lines: const [],
            focusedRelations: const [],
            allRelations: const [],
          )
        : ReviewCaseAdapter.adapt(provided, profile: initialProfile);
    return _ReviewWorkbench(
      state: state,
      onOpenRelations: onOpenRelations,
      shenShaNoteStore: shenShaNoteStore ?? ShenShaNoteStore(),
      relationAnnotationStore:
          relationAnnotationStore ?? RelationAnnotationStore(),
      onRecompute: onRecompute,
      onOpenRules: onOpenRules,
    );
  }
}

class _ReviewWorkbench extends StatefulWidget {
  const _ReviewWorkbench({
    required this.state,
    this.onOpenRelations,
    required this.shenShaNoteStore,
    required this.relationAnnotationStore,
    this.onRecompute,
    this.onOpenRules,
  });

  final ReviewPageState state;
  final VoidCallback? onOpenRelations;
  final ShenShaNoteStore shenShaNoteStore;
  final RelationAnnotationStore relationAnnotationStore;
  final VoidCallback? onRecompute;
  final VoidCallback? onOpenRules;

  @override
  State<_ReviewWorkbench> createState() => _ReviewWorkbenchState();
}

class _ReviewWorkbenchState extends State<_ReviewWorkbench> {
  int? _focusedPosition;
  String? _selectedOrdinaryRelationId;
  MonthDaySpecialLink? _selectedMonthDayLink;
  TombLink? _selectedTombLink;
  HiddenRelationLink? _selectedHiddenLink;
  JinTuiLink? _selectedJinTuiLink;
  HuaJueLink? _selectedHuaJueLink;
  SanHeLink? _selectedSanHeLink;
  FuFanYinLink? _selectedFuFanYinLink;
  String? _selectedRelative;
  bool _isYongShenMode = false;
  String _relationFilter = '全部';

  late MonthDaySpecialResult _specials;
  late List<TombLink> _tombLinks;
  late Map<int, LineRowCornerBadges> _cornerBadges;
  late Map<int, JinTuiLink> _jinTuiLinks;
  late Map<int, HuaJueLink> _huaJueLinks;
  late List<SanHeLink> _sanHeLinks;
  late List<FuFanYinLink> _fuFanYinLinks;
  late List<XingHaiLink> _xingHaiLinks;
  late List<HiddenRelationLink> _hiddenLinks;
  late Set<int> _movingPositions;

  final GlobalKey _timeCardKey = GlobalKey();
  late final _returnAnchorKeys = <String, GlobalKey>{
    for (var i = 1; i <= 6; i++) 'yao:original:$i': GlobalKey(),
    for (var i = 1; i <= 6; i++) 'yao:changed:$i': GlobalKey(),
  };
  late final _rowKeys = <int, GlobalKey>{
    for (var position = 1; position <= 6; position++) position: GlobalKey(),
  };

  @override
  void initState() {
    super.initState();
    _rebuildDerivedCache();
  }

  @override
  void didUpdateWidget(covariant _ReviewWorkbench oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!identical(oldWidget.state, widget.state)) {
      _rebuildDerivedCache();
    }
  }

  void _rebuildDerivedCache() {
    _specials = computeMonthDaySpecials(widget.state);
    _tombLinks = computeTombLinks(widget.state);
    _cornerBadges = computeBoardCornerBadges(
      state: widget.state,
      monthDayLinks: _specials.links,
      tombLinks: _tombLinks,
    );
    _jinTuiLinks = computeJinTuiLinks(widget.state);
    _huaJueLinks = computeHuaJueLinks(widget.state);
    _sanHeLinks = computeSanHeLinks(widget.state);
    _fuFanYinLinks = computeFuFanYinLinks(widget.state);
    _xingHaiLinks = computeXingHaiLinks(widget.state);
    _hiddenLinks = [
      for (final row in _cornerBadges.values) ...[
        if (row.primaryHidden.badge?.hiddenLink != null)
          row.primaryHidden.badge!.hiddenLink!,
        if (row.oppositeHidden.badge?.hiddenLink != null)
          row.oppositeHidden.badge!.hiddenLink!,
      ],
    ];
    _movingPositions = {
      for (final line in widget.state.lines)
        if (line.movementType.isMoving) line.position,
      ..._specials.darkMovingPositions,
    };
  }
  void _clearSoloSelections({bool keepRelative = false}) {
    _selectedOrdinaryRelationId = null;
    _selectedMonthDayLink = null;
    _selectedTombLink = null;
    _selectedHiddenLink = null;
    _selectedJinTuiLink = null;
    _selectedHuaJueLink = null;
    _selectedSanHeLink = null;
    _selectedFuFanYinLink = null;
    if (!keepRelative) _selectedRelative = null;
  }

  Set<YaoEndpoint> _endpointsForRelative(String? relative) {
    if (relative == null) return const {};
    final set = <YaoEndpoint>{};
    for (final line in widget.state.lines) {
      final mainRel = line.identity?.relative ?? line.sixRelative ?? '';
      if (mainRel.startsWith(relative)) {
        set.add(YaoEndpoint(LineScope.original, line.position));
      }
      final chgRel =
          line.changed?.identity?.relative ?? line.changed?.sixRelative ?? '';
      if (chgRel.startsWith(relative)) {
        set.add(YaoEndpoint(LineScope.changed, line.position));
      }
    }
    return set;
  }

  void _onLineTap(int position) {
    setState(() {
      _focusedPosition = _focusedPosition == position ? null : position;
      _clearSoloSelections();
    });
  }

  bool _sameMonthDay(MonthDaySpecialLink? a, MonthDaySpecialLink? b) =>
      a != null &&
      b != null &&
      a.isMonth == b.isMonth &&
      a.isChong == b.isChong &&
      a.targetScope == b.targetScope &&
      a.targetPosition == b.targetPosition &&
      a.label == b.label;

  bool _sameTomb(TombLink? a, TombLink? b) =>
      a != null &&
      b != null &&
      a.sourceScope == b.sourceScope &&
      a.sourcePosition == b.sourcePosition &&
      a.isOut == b.isOut;

  bool _sameHidden(HiddenRelationLink? a, HiddenRelationLink? b) =>
      a != null &&
      b != null &&
      a.position == b.position &&
      a.isPrimary == b.isPrimary &&
      a.kind == b.kind;

  void _toggleMonthDayLink(MonthDaySpecialLink link) {
    setState(() {
      final keep = !_sameMonthDay(_selectedMonthDayLink, link);
      _clearSoloSelections();
      if (keep) _selectedMonthDayLink = link;
    });
  }

  void _toggleTombLink(TombLink link) {
    setState(() {
      final keep = !_sameTomb(_selectedTombLink, link);
      _clearSoloSelections();
      if (keep) _selectedTombLink = link;
    });
  }

  void _toggleHiddenLink(HiddenRelationLink link) {
    setState(() {
      final keep = !_sameHidden(_selectedHiddenLink, link);
      _clearSoloSelections();
      if (keep) _selectedHiddenLink = link;
    });
  }

  void _toggleJinTuiLink(JinTuiLink link) {
    setState(() {
      final keep = _selectedJinTuiLink?.position != link.position;
      _clearSoloSelections();
      if (keep) _selectedJinTuiLink = link;
    });
  }

  void _toggleHuaJueLink(HuaJueLink link) {
    setState(() {
      final keep = _selectedHuaJueLink?.position != link.position;
      _clearSoloSelections();
      if (keep) _selectedHuaJueLink = link;
    });
  }

  void _toggleSanHeLink(SanHeLink link) {
    setState(() {
      final keep = _selectedSanHeLink?.element != link.element;
      _clearSoloSelections();
      if (keep) _selectedSanHeLink = link;
    });
  }

  void _toggleFuFanYinLink(FuFanYinLink link) {
    setState(() {
      final keep =
          _selectedFuFanYinLink?.kind != link.kind ||
          _selectedFuFanYinLink?.scope != link.scope;
      _clearSoloSelections();
      if (keep) _selectedFuFanYinLink = link;
    });
  }

  void _onCornerBadgeTap(LineCornerBadge badge) {
    if (badge.monthDayLink != null) {
      _toggleMonthDayLink(badge.monthDayLink!);
    } else if (badge.tombLink != null) {
      _toggleTombLink(badge.tombLink!);
    } else if (badge.hiddenLink != null) {
      _toggleHiddenLink(badge.hiddenLink!);
    }
  }

  bool _isBadgeSelected(LineCornerBadge badge) {
    if (badge.monthDayLink != null) {
      return _sameMonthDay(_selectedMonthDayLink, badge.monthDayLink);
    }
    if (badge.tombLink != null) {
      return _sameTomb(_selectedTombLink, badge.tombLink);
    }
    if (badge.hiddenLink != null) {
      return _sameHidden(_selectedHiddenLink, badge.hiddenLink);
    }
    return false;
  }

  Future<void> _onShenShaTap(ReviewShenShaItem item) async {
    final id = item.id;
    if (id == null) return;
    final note = await showDialog<String>(
      context: context,
      builder: (_) => ReviewShenShaDetailDialog(
        item: item,
        note: widget.shenShaNoteStore.noteFor(
          caseId: widget.state.caseId ?? widget.state.question,
          shenShaId: id,
        ),
      ),
    );
    if (note == null) return;
    setState(() {
      widget.shenShaNoteStore.save(
        caseId: widget.state.caseId ?? widget.state.question,
        shenShaId: id,
        content: note,
      );
    });
  }

  Future<void> _showEvidence(DerivedEvidence evidence) async {
    await showDialog<void>(
      context: context,
      builder: (_) => AlertDialog(
        title: Text(evidence.value),
        content: Text(
          '来源：${evidence.ruleOrigin.name == 'CUSTOM' ? '自定义规则' : '系统规则'}\n'
          '规则：${evidence.ruleId.id}\n'
          '版本：${evidence.ruleVersion.version}\n'
          '目标：${evidence.targetRefs.map((ref) => '${ref.kind}/${ref.key}').join(' → ')}\n'
          '依据：${evidence.supports.length} 条',
        ),
      ),
    );
  }

  Future<void> _showRelation(String id) async {
    final record = widget.state.relationRecords.firstWhere(
      (item) => item.id == id,
    );
    final model = RelationDisplayModel.fromRecord(record);
    final caseId = widget.state.caseId ?? widget.state.question;
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (_) => RelationDetailSheet(
        model: model,
        initialNote:
            widget.relationAnnotationStore
                .annotationFor(caseId: caseId, recordId: id)
                ?.note ??
            '',
        onSaveNote: (note) {
          widget.relationAnnotationStore.upsert(
            caseId: caseId,
            recordId: id,
            note: note,
          );
        },
      ),
    );
  }

  void _selectRelation(String id) {
    final record = widget.state.relationRecords.firstWhere(
      (item) => item.id == id,
    );
    final isOrdinary =
        record.relationType == RelationType.sheng ||
        record.relationType == RelationType.ke ||
        record.relationType == RelationType.liuChong ||
        record.relationType == RelationType.liuHe;
    if (!isOrdinary || _selectedOrdinaryRelationId == id) {
      _showRelation(id);
      return;
    }
    setState(() {
      _selectedOrdinaryRelationId = id;
      final source = record.fromRef;
      if (source is YaoEndpoint && source.scope == LineScope.original) {
        _focusedPosition = source.position;
      }
    });
  }

  Future<void> _showTrace(RuleTrace trace) async {
    await showDialog<void>(
      context: context,
      builder: (_) => AlertDialog(
        title: Text(trace.label),
        content: SingleChildScrollView(child: RuleTraceTree(trace: trace)),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final yongShenAnalysis = _isYongShenMode && _selectedRelative != null
        ? analyzeYongShen(widget.state, _selectedRelative!, _specials.links)
        : null;
    final visibleRecordsForOverlay = yongShenAnalysis == null
        ? widget.state.relationRecords
        : widget.state.relationRecords
              .where((r) => yongShenAnalysis.relationIds.contains(r.id))
              .toList();
    final visibleMonthDayForOverlay = yongShenAnalysis == null
        ? _specials.links
        : yongShenAnalysis.monthDayLinks;
    final effectiveSelectedEndpoints = yongShenAnalysis != null
        ? <YaoEndpoint>{
            for (final pos in yongShenAnalysis.yongShenPositions)
              YaoEndpoint(LineScope.original, pos),
            for (final pos in yongShenAnalysis.yuanShenPositions)
              YaoEndpoint(LineScope.original, pos),
            for (final pos in yongShenAnalysis.jiShenPositions)
              YaoEndpoint(LineScope.original, pos),
          }
        : _endpointsForRelative(_selectedRelative);

    return Scaffold(
      backgroundColor: CastingTokens.page,
      body: SafeArea(
        top: true,
        bottom: false,
        child: Column(
          children: [
            ReviewAppBar(
              onRecompute: widget.onRecompute,
              onOpenRules: widget.onOpenRules,
            ),
            Expanded(
              child: SingleChildScrollView(
                padding: EdgeInsets.fromLTRB(
                  14,
                  8,
                  14,
                  // 页面可滚动，但底部导航不能覆盖关系栏或卦盘尾部。
                  MediaQuery.of(context).viewPadding.bottom + 112,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    ReviewBasicInfoCard(state: widget.state),
                    const SizedBox(height: 6),
                    ReviewShenShaCard(
                      state: widget.state,
                      onItemTap: _onShenShaTap,
                    ),
                    const SizedBox(height: 6),
                    Builder(
                      builder: (context) {
                        final specials = _specials;
                        final tombLinks = _tombLinks;
                        final cornerBadges = _cornerBadges;
                        return Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Stack(
                              clipBehavior: Clip.none,
                              children: [
                                Column(
                                  children: [
                                    KeyedSubtree(
                                      key: _timeCardKey,
                                      child: ReviewTimeCard(
                                        state: widget.state,
                                      ),
                                    ),
                                    const SizedBox(height: 6),
                                    RepaintBoundary(
                                      child: ReviewHexagramResultTable(
                                        state: widget.state,
                                        selectedPosition: _focusedPosition,
                                        onLineTap: _onLineTap,
                                        returnAnchorKeys: _returnAnchorKeys,
                                        rowKeys: _rowKeys,
                                        cornerBadgesByPosition: cornerBadges,
                                        showHiddenBadges:
                                            _relationFilter == '飞伏',
                                        isBadgeSelected: _isBadgeSelected,
                                        onBadgeTap: _onCornerBadgeTap,
                                        jinTuiLinksByPosition: _jinTuiLinks,
                                        selectedJinTuiPosition:
                                            _selectedJinTuiLink?.position,
                                        onJinTuiTap: _toggleJinTuiLink,
                                        huaJueLinksByPosition: _huaJueLinks,
                                        selectedHuaJuePosition:
                                            _selectedHuaJueLink?.position,
                                        onHuaJueTap: _toggleHuaJueLink,
                                        sanHeLinks: _sanHeLinks,
                                        selectedSanHeElement:
                                            _selectedSanHeLink?.element,
                                        onSanHeTap: _toggleSanHeLink,
                                        fuFanYinLinks: _fuFanYinLinks,
                                        selectedFuFanYin: _selectedFuFanYinLink,
                                        onFuFanYinTap: _toggleFuFanYinLink,
                                      ),
                                    ),
                                  ],
                                ),
                                RelationOverlay(
                                  records: visibleRecordsForOverlay,
                                  movingPositions: _movingPositions,
                                  selectedOrdinaryRelationId:
                                      _selectedOrdinaryRelationId,
                                  onRelationTap: _selectRelation,
                                  returnAnchorKeys: _returnAnchorKeys,
                                  rowKeys: _rowKeys,
                                  timeCardKey: _timeCardKey,
                                  monthDayLinks: visibleMonthDayForOverlay,
                                  tombLinks: tombLinks,
                                  hiddenLinks: _hiddenLinks,
                                  sanHeLinks: _sanHeLinks,
                                  xingHaiLinks: _xingHaiLinks,
                                  selectedMonthDayLink: _selectedMonthDayLink,
                                  selectedTombLink: _selectedTombLink,
                                  selectedHiddenLink: _selectedHiddenLink,
                                  selectedJinTuiLink: _selectedJinTuiLink,
                                  selectedHuaJueLink: _selectedHuaJueLink,
                                  selectedSanHeLink: _selectedSanHeLink,
                                  selectedFuFanYinLink: _selectedFuFanYinLink,
                                  selectedRelativeEndpoints:
                                      effectiveSelectedEndpoints,
                                  category: yongShenAnalysis != null
                                      ? '生克'
                                      : _relationFilter,
                                  focus: _focusedPosition == null
                                      ? null
                                      : YaoEndpoint(
                                          LineScope.original,
                                          _focusedPosition!,
                                        ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 6),
                            ReviewRelationToolbar(
                              state: widget.state,
                              focusedPosition: _focusedPosition,
                              selectedFilter: _relationFilter,
                              selectedRelative: _selectedRelative,
                              isYongShenMode: _isYongShenMode,
                              yongShenAnalysis: yongShenAnalysis,
                              onYongShenModeChanged: (v) => setState(() {
                                _clearSoloSelections(keepRelative: true);
                                _isYongShenMode = v;
                                if (v && _selectedRelative != null) {
                                  _relationFilter = '生克';
                                }
                              }),
                              onRelativeChanged: (rel) => setState(() {
                                _clearSoloSelections(keepRelative: true);
                                _selectedRelative = rel;
                                if (rel != null && _relationFilter == '无') {
                                  _relationFilter =
                                      _isYongShenMode ? '生克' : '全部';
                                }
                              }),
                              tombCount: tombLinks.length,
                              hiddenCount: _hiddenLinks.length,
                              sanHeCount: _sanHeLinks.length,
                              xingHaiCount: _xingHaiLinks.length,
                              monthDayLinks: specials.links,
                              tombLinks: tombLinks,
                              selectedMonthDayLink: _selectedMonthDayLink,
                              selectedTombLink: _selectedTombLink,
                              onMonthDayLinkTap: _toggleMonthDayLink,
                              onTombLinkTap: _toggleTombLink,
                              selectedRelationId: _selectedOrdinaryRelationId,
                              selectedRelationLabel:
                                  _selectedOrdinaryRelationId == null
                                  ? null
                                  : ordinaryRelationDirectionLabel(
                                      widget.state.relationRecords.firstWhere(
                                        (record) =>
                                            record.id ==
                                            _selectedOrdinaryRelationId,
                                      ),
                                      widget.state,
                                    ),
                              onFilterChanged: (filter) => setState(() {
                                if (filter == '全部') {
                                  final hasAny =
                                      _relationFilter != '无' ||
                                      _selectedRelative != null ||
                                      _focusedPosition != null ||
                                      _selectedOrdinaryRelationId != null ||
                                      _selectedMonthDayLink != null ||
                                      _selectedTombLink != null ||
                                      _selectedHiddenLink != null ||
                                      _selectedJinTuiLink != null ||
                                      _selectedHuaJueLink != null ||
                                      _selectedSanHeLink != null ||
                                      _selectedFuFanYinLink != null;
                                  _clearSoloSelections();
                                  _focusedPosition = null;
                                  _relationFilter = hasAny ? '无' : '全部';
                                } else {
                                  _clearSoloSelections(keepRelative: true);
                                  if (_relationFilter == filter) {
                                    _relationFilter = _selectedRelative != null
                                        ? '全部'
                                        : '无';
                                  } else {
                                    _relationFilter = filter;
                                  }
                                }
                              }),
                              onRelationTap: _selectRelation,
                            ),
                          ],
                        );
                      },
                    ),
                    const SizedBox(height: 6),
                    ReviewEvidenceCard(
                      state: widget.state,
                      onOpen: _showEvidence,
                    ),
                    const SizedBox(height: 6),
                    ReviewRuleRunsCard(state: widget.state, onOpen: _showTrace),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
