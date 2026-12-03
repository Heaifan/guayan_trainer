import 'package:flutter/material.dart';

import '../../domain/hexagram_case.dart';
import '../../domain/cases/case_record.dart';
import '../../domain/shensha/shensha_note_store.dart';
import 'more_menu.dart';
import 'navigation/guayan_main_tab_bar.dart';
import 'navigation/main_tabs.dart';
import '../presentation/casting/casting_page.dart';
import '../presentation/cases/cases_page.dart';
import '../presentation/review/review_page.dart';
import '../presentation/rules/rule_library_page.dart';
import '../presentation/relations/relations_page.dart';
import '../services/calendar/casting_calendar_service.dart';
import '../services/cases/case_repository.dart';
import '../services/cases/json_case_repository.dart';
import '../services/cases/formal_case_recompute_service.dart';
import '../services/relation_annotation_store.dart';
import '../services/manual_relation_store.dart';
import '../../domain/rules/core/rule_definition.dart';
import '../../domain/rules/editor/custom_rule_service.dart';
import '../../domain/rules/editor/custom_rule_store.dart';
import '../../domain/rules/editor/user_governance_state.dart';
import '../../domain/rules/engine/runtime_rule_set_assembler.dart';
import '../../domain/rules/packs/rule_pack.dart';
import '../../domain/rules/packs/rule_pack_id.dart';
import '../../domain/rules/packages/global_rule_pack_registry.dart';
import '../../domain/rules/packages/rule_package_store.dart';

/// 卦眼 2.0 应用壳。
///
/// 持有唯一权威的底部导航状态 [AppShellState.selectedIndex]，
/// 通过 IndexedStack 保持已访问主页面在切换时不被销毁；未访问页面延迟构造。
/// 排卦页与审卦页自带 XYUI TopBar（无全局 AppBar）；其余页面沿用全局 AppBar。
/// 排卦生成结果经 [AppShellState._latestCase] 桥接给审卦页（T12 数据接入）。
class AppShell extends StatefulWidget {
  const AppShell({super.key, this.calendarService});

  final CastingCalendarService? calendarService;

  @override
  State<AppShell> createState() => AppShellState();
}

class AppShellState extends State<AppShell> {
  /// 底部导航唯一权威来源；默认进入排卦（Index 0）。
  int selectedIndex = 0;
  final Set<int> _initializedTabs = {0};

  /// 最近一次排卦生成结果（排卦 → 审卦 数据桥接）。
  HexagramCase? _latestCase;
  CaseRecord? _activeRecord;
  final ShenShaNoteStore _shenShaNoteStore = ShenShaNoteStore();
  CaseRepository? _caseRepository;
  final CustomRuleStore _customRuleStore = CustomRuleStore();
  final GlobalRulePackRegistry _globalRulePackRegistry = GlobalRulePackRegistry(
    RulePackageStore(),
  );
  late final CustomRuleService _customRuleService = CustomRuleService(
    _customRuleStore,
    UserGovernanceState(),
  );
  final RelationAnnotationStore _relationAnnotations =
      RelationAnnotationStore();
  final ManualRelationStore _manualRelations = ManualRelationStore();

  @override
  void initState() {
    super.initState();
    _customRuleService.load();
    _globalRulePackRegistry.load();
    JsonCaseRepository.open().then((repository) {
      if (mounted) setState(() => _caseRepository = repository);
    });
  }

  void _openCase(CaseRecord record) {
    _ensureTabInitialized(1);
    setState(() {
      _activeRecord = record;
      _latestCase = record.toHexagramCase();
      selectedIndex = 1;
    });
  }

  @override
  Widget build(BuildContext context) {
    final useCustomTopBar = selectedIndex == 0 || selectedIndex == 1;
    return Scaffold(
      appBar: useCustomTopBar
          ? null
          : AppBar(
              title: Text(mainTabs[selectedIndex].title),
              actions: [
                MoreMenuButton(
                  latestCase: _latestCase,
                  caseRepository: _caseRepository,
                  selectedTabIndex: selectedIndex,
                  onSelectTab: _selectTabFromRuleLibrary,
                ),
              ],
            ),
      body: IndexedStack(
        index: selectedIndex,
        children: [
          for (var i = 0; i < mainTabs.length; i++) _tabPage(context, i),
        ],
      ),
      bottomNavigationBar: GuayanMainTabBar(
        tabs: mainTabs,
        selectedIndex: selectedIndex,
        onSelect: (index) {
          _ensureTabInitialized(index);
          setState(() => selectedIndex = index);
        },
      ),
    );
  }

  void _ensureTabInitialized(int index) {
    _initializedTabs.add(index);
  }

  void _openRuleLibrary() {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => RuleLibraryPage(
          latestCase: _latestCase,
          caseRepository: _caseRepository,
          selectedTabIndex: selectedIndex,
          onSelectTab: _selectTabFromRuleLibrary,
        ),
      ),
    );
  }

  void _selectTabFromRuleLibrary(int index) {
    _ensureTabInitialized(index);
    setState(() => selectedIndex = index);
    Navigator.of(context).pop();
  }

  Widget _tabPage(BuildContext context, int index) {
    if (!_initializedTabs.contains(index)) {
      return SizedBox.shrink(key: ValueKey('uninitialized-tab-$index'));
    }

    return switch (index) {
      0 => CastingPage(
        calendarService: widget.calendarService,
        caseRepository: _caseRepository,
        useDemoDraft: false,
        onSelectTab: _selectTabFromRuleLibrary,
        onGenerated: (case_) {
          _ensureTabInitialized(1);
          setState(() {
            _latestCase = case_;
            _activeRecord = null;
            selectedIndex = 1;
          });
          _caseRepository?.read(case_.id).then((record) {
            if (mounted && record != null) {
              setState(() => _activeRecord = record);
            }
          });
        },
      ),
      1 => ReviewPage(
        latestCase: _latestCase,
        useDemoFallback: false,
        shenShaNoteStore: _shenShaNoteStore,
        relationAnnotationStore: _relationAnnotations,
        onRecompute: _recomputeActiveCase,
        onOpenRules: _openRuleLibrary,
        onOpenRelations: () {
          _ensureTabInitialized(2);
          setState(() => selectedIndex = 2);
        },
      ),
      2 => RelationsPage(
        latestCase: _latestCase,
        annotationStore: _relationAnnotations,
        manualStore: _manualRelations,
        showSectionTitle: false,
      ),
      3 => CasesPage(
        repository: _caseRepository,
        onOpenCase: _openCase,
        showAppBar: false,
      ),
      _ => mainTabs[4].builder(context),
    };
  }

  Future<void> _recomputeActiveCase() async {
    final record = _activeRecord;
    final repository = _caseRepository;
    if (record == null || repository == null) return;
    await _customRuleService.load();
    await _globalRulePackRegistry.load();
    final assembler = RuntimeRuleSetAssembler(
      customRuleService: _customRuleService,
      availableTopics: const <RulePack>[],
      topicRulesMap: const <RulePackId, List<RuleDefinition>>{},
      globalRegistry: _globalRulePackRegistry,
    );
    await FormalCaseRecomputeService(repository).recompute(
      record: record,
      rules: assembler.assemble(const []).activeRules,
    );
    if (!mounted) return;
    final refreshed = await repository.read(record.id);
    if (refreshed != null) setState(() => _activeRecord = refreshed);
  }
}
