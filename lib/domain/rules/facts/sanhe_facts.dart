import '../../calendar/day/xun_kong.dart';
import '../../casting/cast_chart.dart';
import '../../casting/fushen_engine.dart';
import '../../di_zhi.dart';
import '../../wu_xing.dart';
import 'fact_record.dart';
import 'rule_value.dart';
import 'semantic_ref.dart';
import 'derived_state_fact.dart';

const _sanHeGroups = <(List<String>, String, String)>[
  (['申', '子', '辰'], '水', 'san_he_shui'),
  (['亥', '卯', '未'], '木', 'san_he_mu'),
  (['寅', '午', '戌'], '火', 'san_he_huo'),
  (['巳', '酉', '丑'], '金', 'san_he_jin'),
];

const _relativeTombKeys = <String, String>{
  'fuMu': 'fu_ku',
  'xiongDi': 'xiong_ku',
  'ziSun': 'zi_ku',
  'qiCai': 'cai_ku',
  'guanGui': 'gui_ku',
};

void addSanHeFacts(
  List<FactRecord> facts,
  CastChart chart,
  Set<int> voidPos,
  Set<int> brokenPos,
  XunKong xk,
  DiZhi? monthBranch,
  DiZhi? dayBranch,
  Map<WuXing, DiZhi> tombBranches,
) {
  final allBranches = <(bool isChanged, int pos, DiZhi zhi)>[
    for (final line in chart.lines) ...[
      (false, line.position, line.branch),
      if (line.isMoving && line.changedBranch != null)
        (true, line.position, line.changedBranch!),
    ],
  ];
  bool clashedByOther(bool isChanged, int pos, DiZhi zhi) => allBranches.any(
    (o) => (o.$1 != isChanged || o.$2 != pos) && _isChong(o.$3, zhi),
  );
  final branchToLines = <String, Set<int>>{};
  for (final line in chart.lines) {
    if (!line.isMoving) continue;
    if (voidPos.contains(line.position)) continue;
    if (!brokenPos.contains(line.position) &&
        !clashedByOther(false, line.position, line.branch)) {
      branchToLines.putIfAbsent(line.branch.label, () => {}).add(line.position);
    }
    final chg = line.changedBranch;
    if (chg != null &&
        !xk.contains(chg) &&
        (monthBranch == null || !_isChong(monthBranch, chg)) &&
        (dayBranch == null || !_isChong(dayBranch, chg)) &&
        !clashedByOther(true, line.position, chg)) {
      branchToLines.putIfAbsent(chg.label, () => {}).add(line.position);
    }
  }
  for (final (branches, _, groupKey) in _sanHeGroups) {
    if (branches.every((b) => (branchToLines[b] ?? const {}).isNotEmpty)) {
      final members = {for (final b in branches) ...branchToLines[b]!};
      for (final pos in members) {
        addDerivedState(facts, SemanticRef.line(pos), 'in_san_he');
        addDerivedState(facts, SemanticRef.line(pos), groupKey);
      }
      for (final line in chart.lines) {
        final tomb = tombBranches[line.branch.wuXing]?.label;
        if (tomb != null && branches.contains(tomb)) {
          facts.add(
            FactRecord(
              factId: 'tomb_san_he-${line.position}-$tomb',
              subject: SemanticRef.line(line.position),
              predicateId: 'tomb_san_he',
              value: RuleValue.string(_relativeId(line)),
              origin: FactOrigin.derived,
            ),
          );
        }
      }
    }
  }
  _addRelativeTombFacts(facts, chart, tombBranches);
}

void _addRelativeTombFacts(
  List<FactRecord> facts,
  CastChart chart,
  Map<WuXing, DiZhi> tombBranches,
) {
  final tombByKey = <String, Set<DiZhi>>{};
  for (final line in chart.lines) {
    final key = _relativeTombKeys[line.relative.name];
    final tomb = tombBranches[line.branch.wuXing];
    if (key != null && tomb != null) {
      tombByKey.putIfAbsent(key, () => {}).add(tomb);
    }
  }
  for (final hidden in FushenEngine.calculate(chart)) {
    final key = _relativeTombKeys[hidden.relative.name];
    final tomb = tombBranches[hidden.branch.wuXing];
    if (key != null && tomb != null) {
      tombByKey.putIfAbsent(key, () => {}).add(tomb);
    }
  }
  for (final line in chart.lines) {
    for (final entry in tombByKey.entries) {
      if (entry.value.contains(line.branch)) {
        addDerivedState(facts, SemanticRef.line(line.position), entry.key);
      }
    }
  }
}

String _relativeId(CastLine line) => switch (line.relative.name) {
  'fuMu' => 'relative.parent',
  'xiongDi' => 'relative.brother',
  'ziSun' => 'relative.child',
  'guanGui' => 'relative.officer',
  'qiCai' => 'relative.wife',
  _ => line.relative.name,
};

bool _isChong(DiZhi a, DiZhi b) => (a.index - b.index).abs() == 6;
