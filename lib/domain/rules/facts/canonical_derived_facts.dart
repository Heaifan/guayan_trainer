import '../../calendar/day/ganzhi_day.dart';
import '../../calendar/day/xun_kong.dart';
import '../../casting/cast_chart.dart';
import '../../casting/fushen_engine.dart';
import '../../di_zhi.dart';
import '../../hexagram_case.dart';
import '../../tian_gan.dart';
import '../../wu_xing.dart';
import 'fact_record.dart';
import 'rule_value.dart';
import 'semantic_ref.dart';

/// Computes derived review facts (void, clash, tomb, sanhe, huajue, feifu)
/// for the rule engine snapshot without depending on presentation layer.
class CanonicalDerivedFacts {
  CanonicalDerivedFacts._();

  static const _sanHeGroups = <(List<String>, String)>[
    (['申', '子', '辰'], '水'),
    (['亥', '卯', '未'], '木'),
    (['寅', '午', '戌'], '火'),
    (['巳', '酉', '丑'], '金'),
  ];

  static const _jueBranch = <WuXing, DiZhi>{
    WuXing.mu: DiZhi.shen,
    WuXing.huo: DiZhi.hai,
    WuXing.jin: DiZhi.yin,
    WuXing.shui: DiZhi.si,
    WuXing.tu: DiZhi.si,
  };

  static const _tombBranch = <WuXing, DiZhi>{
    WuXing.mu: DiZhi.wei,
    WuXing.jin: DiZhi.chou,
    WuXing.shui: DiZhi.chen,
    WuXing.tu: DiZhi.chen,
    WuXing.huo: DiZhi.xu,
  };

  static List<FactRecord> build(
    HexagramCase hexagramCase,
    CastChart chart,
    TianGan dayGan,
  ) {
    final facts = <FactRecord>[];
    final cal = hexagramCase.calendar;
    final dayBranch = cal != null && cal.dayGanZhi.length >= 2
        ? DiZhi.fromLabel(cal.dayGanZhi.substring(1, 2))
        : null;
    final monthBranch = cal != null && cal.monthBranch.isNotEmpty
        ? DiZhi.fromLabel(cal.monthBranch)
        : null;
    final gzDay = dayBranch != null
        ? _ganZhiDay(dayGan, dayBranch)
        : ganzhiDayOfDate(
            hexagramCase.createdAt.year,
            hexagramCase.createdAt.month,
            hexagramCase.createdAt.day,
          );
    final xk = xunKongOf(gzDay);

    final voidPos = <int>{};
    final brokenPos = <int>{};
    for (final line in chart.lines) {
      final ref = SemanticRef.line(line.position);
      if (xk.contains(line.branch)) {
        voidPos.add(line.position);
        _state(facts, ref, 'xun_kong');
      }
      if (monthBranch != null && _isChong(monthBranch, line.branch)) {
        brokenPos.add(line.position);
        _state(facts, ref, 'yue_po');
      }
      if (dayBranch != null && _isChong(dayBranch, line.branch)) {
        brokenPos.add(line.position);
        _state(facts, ref, 'ri_po');
      }
      if (line.isMoving &&
          line.changedBranch != null &&
          _jueBranch[line.branch.wuXing] == line.changedBranch) {
        _state(facts, ref, 'hua_jue');
      }
      final tomb = _tombBranch[line.branch.wuXing];
      final inTombByCal =
          tomb != null && (tomb == monthBranch || tomb == dayBranch);
      if (inTombByCal) {
        _state(facts, ref, 'in_tomb');
        if (dayBranch != null && _isChong(dayBranch, tomb)) {
          _state(facts, ref, 'chu_ku');
        }
      }
    }

    for (final fs in FushenEngine.calculate(chart)) {
      _state(facts, SemanticRef.line(fs.lineIndex), 'fei_fu');
    }

    _addStrengthAndHexagramFacts(facts, chart, monthBranch, dayBranch, brokenPos);
    _addSanHeFacts(facts, chart, voidPos, brokenPos, xk, monthBranch, dayBranch);
    return facts;
  }

  static void _addStrengthAndHexagramFacts(
    List<FactRecord> facts,
    CastChart chart,
    DiZhi? monthBranch,
    DiZhi? dayBranch,
    Set<int> brokenPos,
  ) {
    final presentWuXing = <WuXing>{};
    for (final line in chart.lines) {
      presentWuXing.add(line.branch.wuXing);
      final isBroken = brokenPos.contains(line.position);
      final helpedByMonth =
          monthBranch != null && _helps(monthBranch.wuXing, line.branch.wuXing);
      final helpedByDay =
          dayBranch != null && _helps(dayBranch.wuXing, line.branch.wuXing);
      final strong = !isBroken && (helpedByMonth || helpedByDay);
      facts.add(
        FactRecord(
          factId: 'strength-${line.position}',
          subject: SemanticRef.line(line.position),
          predicateId: 'strength',
          value: RuleValue.string(strong ? '旺相' : '休囚'),
          origin: FactOrigin.derived,
        ),
      );
    }
    for (final wx in WuXing.values) {
      if (!presentWuXing.contains(wx)) {
        facts.add(
          FactRecord(
            factId: 'missing_element-${wx.name}',
            subject: SemanticRef.hexagramBase,
            predicateId: 'missing_element',
            value: RuleValue.string(wx.label),
            origin: FactOrigin.derived,
          ),
        );
      }
    }
    final shiLine = chart.lineAt(chart.original.shiPosition);
    final startIdx = shiLine.isYang ? 0 : 6;
    final guaShen = DiZhi.values[(startIdx + chart.original.shiPosition - 1) % 12];
    final palaceName = chart.original.palace.name;
    facts.add(
      FactRecord(
        factId: 'guashen_palace-base',
        subject: SemanticRef.hexagramBase,
        predicateId: 'guashen_palace',
        value: RuleValue.string(palaceName),
        origin: FactOrigin.derived,
      ),
    );
    for (final line in chart.lines) {
      if (line.branch == guaShen) {
        final tri = line.position <= 3
            ? chart.original.lower.name
            : chart.original.upper.name;
        if (tri != palaceName) {
          facts.add(
            FactRecord(
              factId: 'guashen_palace-tri-${line.position}',
              subject: SemanticRef.hexagramBase,
              predicateId: 'guashen_palace',
              value: RuleValue.string(tri),
              origin: FactOrigin.derived,
            ),
          );
        }
      }
    }
  }

  static bool _helps(WuXing source, WuXing target) {
    if (source == target) return true;
    return switch (source) {
      WuXing.mu => target == WuXing.huo,
      WuXing.huo => target == WuXing.tu,
      WuXing.tu => target == WuXing.jin,
      WuXing.jin => target == WuXing.shui,
      WuXing.shui => target == WuXing.mu,
    };
  }

  static void _addSanHeFacts(
    List<FactRecord> facts,
    CastChart chart,
    Set<int> voidPos,
    Set<int> brokenPos,
    XunKong xk,
    DiZhi? monthBranch,
    DiZhi? dayBranch,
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
    for (final (branches, _) in _sanHeGroups) {
      if (branches.every((b) => (branchToLines[b] ?? const {}).isNotEmpty)) {
        final members = {for (final b in branches) ...branchToLines[b]!};
        for (final pos in members) {
          _state(facts, SemanticRef.line(pos), 'in_san_he');
        }
        for (final line in chart.lines) {
          final tomb = _tombBranch[line.branch.wuXing]?.label;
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
  }

  static String _relativeId(CastLine line) => switch (line.relative.name) {
    'fuMu' => 'relative.parent',
    'xiongDi' => 'relative.brother',
    'ziSun' => 'relative.child',
    'guanGui' => 'relative.officer',
    'qiCai' => 'relative.wife',
    _ => line.relative.name,
  };

  static bool _isChong(DiZhi a, DiZhi b) => (a.index - b.index).abs() == 6;

  static GanZhiDay _ganZhiDay(TianGan gan, DiZhi zhi) {
    for (var i = 0; i < 60; i++) {
      final d = GanZhiDay.fromCycleIndex(i);
      if (d.gan == gan && d.zhi == zhi) return d;
    }
    return GanZhiDay.fromCycleIndex(0);
  }

  static void _state(List<FactRecord> facts, SemanticRef ref, String state) {
    facts.add(
      FactRecord(
        factId: 'state-$state-${ref.key}',
        subject: ref,
        predicateId: 'state',
        value: RuleValue.string(state),
        origin: FactOrigin.derived,
      ),
    );
  }
}
