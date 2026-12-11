import '../../casting/cast_chart.dart';
import '../../casting/palace.dart';
import '../../di_zhi.dart';
import '../../wu_xing.dart';
import 'derived_state_fact.dart';
import 'fact_record.dart';
import 'rule_value.dart';
import 'semantic_ref.dart';

void addStrengthAndHexagramFacts(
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
    if (monthBranch != null) {
      addDerivedState(
        facts,
        SemanticRef.line(line.position),
        _monthStrengthState(monthBranch.wuXing, line.branch.wuXing),
      );
      if (line.isMoving && line.changedBranch != null) {
        addDerivedState(
          facts,
          SemanticRef.changedLine(line.position),
          _monthStrengthState(monthBranch.wuXing, line.changedBranch!.wuXing),
        );
      }
    }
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
  final guaShen =
      DiZhi.values[(startIdx + chart.original.shiPosition - 1) % 12];
  final palaceName = chart.original.palace.name;
  facts.add(
    FactRecord(
      factId: 'palace-base',
      subject: SemanticRef.hexagramBase,
      predicateId: 'palace',
      value: RuleValue.string(chart.original.palace.label),
      origin: FactOrigin.original,
    ),
  );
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
  void addHexType(String typeKey) => facts.add(
    FactRecord(
      factId: 'hexagram_type-$typeKey',
      subject: SemanticRef.hexagramBase,
      predicateId: 'hexagram_type',
      value: RuleValue.string(typeKey),
      origin: FactOrigin.derived,
    ),
  );
  if (chart.original.rank == PalaceRank.benGong) addHexType('ba_chun');
  if (chart.original.rank == PalaceRank.youHun) {
    addHexType('you_hun');
    if (chart.changed?.rank == PalaceRank.guiHun) {
      addHexType('you_hun_to_gui_hun');
    }
  }
  if (chart.original.rank == PalaceRank.guiHun) addHexType('gui_hun');
  if (chart.isStatic) addHexType('quiet');
  final l = chart.lines;
  bool hePair(int a, int b) => (l[a].branch.index + l[b].branch.index) % 12 == 1;
  if (l.length == 6 && hePair(0, 3) && hePair(1, 4) && hePair(2, 5)) {
    addHexType('liu_he');
  }
}

bool _helps(WuXing source, WuXing target) {
  if (source == target) return true;
  return switch (source) {
    WuXing.mu => target == WuXing.huo,
    WuXing.huo => target == WuXing.tu,
    WuXing.tu => target == WuXing.jin,
    WuXing.jin => target == WuXing.shui,
    WuXing.shui => target == WuXing.mu,
  };
}

String _monthStrengthState(WuXing month, WuXing target) {
  if (month == target) return 'wang';
  if (month.generates == target) return 'xiang';
  if (target.generates == month) return 'xiu';
  if (target.controls == month) return 'qiu';
  return 'si';
}
