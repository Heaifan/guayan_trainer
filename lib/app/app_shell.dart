import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:uuid/uuid.dart';

import '../../domain/bazi/bazi_chart_engine.dart';
import '../../domain/bazi/bazi_models.dart';
import '../../domain/bazi/bazi_shensha_engine.dart';
import '../../domain/hexagram_case.dart';
import '../../domain/cases/case_record.dart';
import '../../domain/shensha/shensha_note_store.dart';
import 'more_menu.dart';
import 'navigation/divination_mode.dart';
import 'navigation/guayan_main_tab_bar.dart';
import 'navigation/main_tabs.dart';
import '../presentation/bazi/bazi_cases_page.dart';
import '../presentation/bazi/bazi_chart_page.dart';
import '../presentation/bazi/bazi_input_page.dart';
import '../presentation/casting/casting_page.dart';
import '../presentation/cases/cases_page.dart';
import '../presentation/review/review_page.dart';
import '../presentation/rules/rule_library_page.dart';
import '../presentation/relations/relations_page.dart';
import '../services/bazi/bazi_case_record.dart';
import '../services/bazi/bazi_case_repository.dart';
import '../services/calendar/casting_calendar_service.dart';
import '../services/cases/case_repository.dart';
import '../services/cases/json_case_repository.dart';
import '../services/cases/formal_case_recompute_service.dart';
import '../services/rules/natural_preset_seeder.dart';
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
import '../../domain/rules/natural_rules/natural_rule_runtime.dart';
import '../../domain/rules/natural_rules/natural_rule_store.dart';
import '../../domain/rules/natural_rules/natural_system_rules.dart';
import '../../domain/rules/library/natural_rule_access.dart';
import '../../domain/rules/library/rule_library_service.dart';
import '../../domain/rules/library/rule_library_store.dart';

/// 卦眼 2.0 应用壳。
///
/// 持有唯一权威的底部导航状态 [AppShellState.selectedIndex]，
/// 通过 IndexedStack 保持已访问主页面在切换时不被销毁；未访问页面延迟构造。
/// 排卦页与审卦页自带 XYUI TopBar（无全局 AppBar）；其余页面沿用全局 AppBar。
/// 排卦生成结果经 [AppShellState._latestCase] 桥接给审卦页（T12 数据接入）。
class AppShell extends StatefulWidget {
  const AppShell({
    super.key,
    this.calendarService,
    this.baziRepository,
    this.baziShenShaEngine,
  });

  final CastingCalendarService? calendarService;
  final BaziCaseRepository? baziRepository;
  final BaziShenShaEngine? baziShenShaEngine;

  @override
  State<AppShell> createState() => AppShellState();
}

class AppShellState extends State<AppShell> {
  /// 底部导航唯一权威来源；默认进入排卦（Index 0）。
  int selectedIndex = 0;
  final Set<int> _initializedTabs = {0};

  /// 顶层术数模式：默认六爻（兼容既有路径与测试），可切换至四柱八字。
  DivinationMode _mode = DivinationMode.liuyao;
  int _baziTabIndex = 0;
  int _baziCasesTick = 0;
  BaziChart? _activeBaziChart;
  BaziCaseRecord? _activeBaziRecord;
  BaziCaseRepository? _baziRepository;
  BaziShenShaEngine? _baziShenShaEngine;
  List<BaziCaseRecord> _recentBaziCases = const [];

  /// 最近一次排卦生成结果（排卦 → 审卦 数据桥接）。
  HexagramCase? _latestCase;
  CaseRecord? _activeRecord;
  final ShenShaNoteStore _shenShaNoteStore = ShenShaNoteStore();
  CaseRepository? _caseRepository;
  final CustomRuleStore _customRuleStore = CustomRuleStore();
  final NaturalRuleStore _naturalRuleStore = NaturalRuleStore();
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
    _baziRepository = widget.baziRepository;
    _baziShenShaEngine = widget.baziShenShaEngine;
    _customRuleService.load();
    _globalRulePackRegistry.load();
    JsonCaseRepository.open().then((repository) {
      if (mounted) setState(() => _caseRepository = repository);
    });
    if (_baziRepository == null) {
      JsonBaziCaseRepository.open().then((repo) {
        if (!mounted) return;
        _baziRepository = repo;
        _refreshRecentBaziCases();
      });
    } else {
      _refreshRecentBaziCases();
    }
    if (_baziShenShaEngine == null) {
      rootBundle.loadString('assets/shensha/bazi.v1.json').then((json) {
        if (mounted) {
          setState(() => _baziShenShaEngine = BaziShenShaEngine.fromJson(json));
        }
      }).catchError((_) {});
    }
  }

  void _openCase(CaseRecord record) {
    _ensureTabInitialized(1);
    setState(() {
      _activeRecord = record;
      _latestCase = record.toHexagramCase();
      selectedIndex = 1;
    });
  }

  Widget _buildModeSwitch() => DivinationModeSwitch(
    mode: _mode,
    onChanged: (next) => setState(() => _mode = next),
  );

  @override
  Widget build(BuildContext context) {
    final modeSwitch = _buildModeSwitch();
    if (_mode == DivinationMode.bazi) {
      return _buildBaziShell(modeSwitch);
    }
    final useCustomTopBar = selectedIndex == 0 || selectedIndex == 1;
    return Scaffold(
      appBar: useCustomTopBar
          ? null
          : AppBar(
              title: Text(mainTabs[selectedIndex].title),
              actions: [
                Padding(
                  padding: const EdgeInsets.only(right: 4),
                  child: Center(child: modeSwitch),
                ),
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
          for (var i = 0; i < mainTabs.length; i++)
            _tabPage(context, i, modeSwitch),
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

  Widget _buildBaziShell(Widget modeSwitch) {
    final baziTabs = [
      MainTab(
        title: '排盘',
        iconBuilder: GuayanTabIcons.cast,
        builder: (_) => const SizedBox.shrink(),
      ),
      MainTab(
        title: '命盘',
        iconBuilder: GuayanTabIcons.review,
        builder: (_) => const SizedBox.shrink(),
      ),
      MainTab(
        title: '命例',
        iconBuilder: GuayanTabIcons.cases,
        builder: (_) => const SizedBox.shrink(),
      ),
    ];
    return Scaffold(
      body: IndexedStack(
        index: _baziTabIndex,
        children: [
          BaziInputPage(
            modeSwitch: modeSwitch,
            recentCases: _recentBaziCases.take(2).toList(),
            onOpenRecent: _openBaziCase,
            onGenerate: _generateBazi,
          ),
          BaziChartPage(
            chart: _activeBaziChart,
            record: _activeBaziRecord,
            shenShaEngine: _baziShenShaEngine,
            modeSwitch: modeSwitch,
            onGoInput: () => setState(() => _baziTabIndex = 0),
            onToggleFavorite: _toggleBaziFavorite,
            onUpdateNote: _updateBaziNote,
          ),
          BaziCasesPage(
            repository: _baziRepository,
            modeSwitch: modeSwitch,
            refreshTick: _baziCasesTick,
            onOpenCase: _openBaziCase,
            onChanged: _refreshRecentBaziCases,
          ),
        ],
      ),
      bottomNavigationBar: GuayanMainTabBar(
        tabs: baziTabs,
        selectedIndex: _baziTabIndex,
        onSelect: (i) => setState(() => _baziTabIndex = i),
      ),
    );
  }

  Future<void> _refreshRecentBaziCases() async {
    final repo = _baziRepository;
    if (repo == null) return;
    final list = await repo.list();
    if (mounted) setState(() => _recentBaziCases = list);
  }

  Future<void> _generateBazi(BaziInput input) async {
    final engine = BaziChartEngine(shenShaEngine: _baziShenShaEngine);
    final chart = engine.build(input);
    final summary = chart.pillars.map((p) => p.label).join(' ');
    final now = DateTime.now();
    final record = BaziCaseRecord(
      id: const Uuid().v4(),
      input: input,
      pillarSummary: summary,
      createdAt: now,
      updatedAt: now,
    );
    await _baziRepository?.save(record);
    await _refreshRecentBaziCases();
    if (!mounted) return;
    setState(() {
      _activeBaziChart = chart;
      _activeBaziRecord = record;
      _baziCasesTick++;
      _baziTabIndex = 1;
    });
  }

  void _openBaziCase(BaziCaseRecord record) {
    final engine = BaziChartEngine(shenShaEngine: _baziShenShaEngine);
    final chart = engine.build(record.input);
    setState(() {
      _activeBaziChart = chart;
      _activeBaziRecord = record;
      _baziTabIndex = 1;
    });
  }

  Future<void> _toggleBaziFavorite(bool value) async {
    final rec = _activeBaziRecord;
    if (rec == null) return;
    final updated = rec.copyWith(isFavorite: value, updatedAt: DateTime.now());
    await _baziRepository?.save(updated);
    if (!mounted) return;
    setState(() {
      _activeBaziRecord = updated;
      _baziCasesTick++;
    });
  }

  Future<void> _updateBaziNote(String note) async {
    final rec = _activeBaziRecord;
    if (rec == null) return;
    final updated = rec.copyWith(note: note, updatedAt: DateTime.now());
    await _baziRepository?.save(updated);
    if (!mounted) return;
    setState(() {
      _activeBaziRecord = updated;
      _baziCasesTick++;
    });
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

  Widget _tabPage(BuildContext context, int index, Widget modeSwitch) {
    if (!_initializedTabs.contains(index)) {
      return SizedBox.shrink(key: ValueKey('uninitialized-tab-$index'));
    }

    return switch (index) {
      0 => CastingPage(
        calendarService: widget.calendarService,
        caseRepository: _caseRepository,
        useDemoDraft: false,
        modeSwitch: modeSwitch,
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
        modeSwitch: modeSwitch,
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
    try {
      await _customRuleService.load();
      await _globalRulePackRegistry.load();
      await _naturalRuleStore.load();
      final libraryService = RuleLibraryService(RuleLibraryStore());
      await libraryService.load();
      await NaturalPresetSeeder.seedAll(
        store: _naturalRuleStore,
        library: libraryService,
      );
      final naturalIndex = libraryService.index;
      final assembler = RuntimeRuleSetAssembler(
        customRuleService: _customRuleService,
        availableTopics: const <RulePack>[],
        topicRulesMap: const <RulePackId, List<RuleDefinition>>{},
        globalRegistry: _globalRulePackRegistry,
      );
      await FormalCaseRecomputeService(repository).recompute(
        record: record,
        rules: assembler.assemble(const []).activeRules,
        naturalRuntime: NaturalRuleRuntime(
          _naturalRuleStore,
          systemRules: NaturalSystemRules.common(),
          allowedRuleIds: enabledNaturalRuleIds(
            naturalIndex,
            _naturalRuleStore.rules,
          ),
        ),
      );
      if (!mounted) return;
      final refreshed = await repository.read(record.id);
      if (!mounted || _activeRecord?.id != record.id) return;
      if (refreshed != null) {
        setState(() {
          _activeRecord = refreshed;
          _latestCase = refreshed.toHexagramCase();
        });
      }
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('规则重算失败：$error')));
    }
  }
}
