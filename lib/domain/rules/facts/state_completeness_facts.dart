import '../../casting/cast_chart.dart';
import '../../casting/fushen_engine.dart';
import '../../casting/twelve_stages.dart';
import '../../calendar_snapshot.dart';
import '../../di_zhi.dart';
import 'fact_record.dart';
import 'rule_value.dart';
import 'semantic_ref.dart';

/// 标识旬空已经针对本爻和实际变爻计算过。
List<FactRecord> stateCompletenessFacts(
  CastChart chart, [
  CalendarSnapshot? calendar,
]) {
  final monthKnown =
      calendar != null && DiZhi.tryFromLabel(calendar.monthBranch) != null;
  final dayKnown =
      calendar != null &&
      calendar.dayGanZhi.length >= 2 &&
      DiZhi.tryFromLabel(calendar.dayBranch) != null;
  List<FactRecord> calendarMarkers(SemanticRef ref) => [
    if (monthKnown) ...[
      _known(ref, 'yue_po'),
      _known(ref, 'yue_he'),
      _known(ref, 'lin_yue'),
      for (final s in const ['wang', 'xiang', 'xiu', 'qiu', 'si'])
        _known(ref, s),
    ],
    if (dayKnown) ...[
      _known(ref, 'ri_po'),
      _known(ref, 'ri_he'),
      _known(ref, 'lin_ri'),
      for (final stage in TwelveStage.values) _known(ref, stage.stateKey),
    ],
    if (monthKnown && dayKnown) ...[
      _known(ref, 'in_tomb'),
      _known(ref, 'chu_ku'),
    ],
  ];
  return [
    for (final line in chart.lines) ...[
      _known(SemanticRef.line(line.position)),
      _known(SemanticRef.line(line.position), 'fei_fu'),
      _known(SemanticRef.line(line.position), 'fu_yin'),
      _known(SemanticRef.line(line.position), 'fan_yin'),
      _known(SemanticRef.line(line.position), 'in_san_xing'),
      for (final s in const ['fu_ku', 'xiong_ku', 'zi_ku', 'cai_ku', 'gui_ku'])
        _known(SemanticRef.line(line.position), s),
      if (dayKnown) _known(SemanticRef.line(line.position), 'an_dong'),
      if (monthKnown && dayKnown) ...[
        _known(SemanticRef.line(line.position), 'in_san_he'),
        for (final s in const ['san_he_mu', 'san_he_shui', 'san_he_huo', 'san_he_jin'])
          _known(SemanticRef.line(line.position), s),
        _known(SemanticRef.line(line.position), 'he_ban'),
      ],
      ...calendarMarkers(SemanticRef.line(line.position)),
      if (line.isMoving &&
          line.changedBranch != null &&
          line.changedRelative != null) ...[
        _known(SemanticRef.changedLine(line.position)),
        ...calendarMarkers(SemanticRef.changedLine(line.position)),
        for (final state in [
          'hua_jin',
          'hua_tui',
          'hua_jue',
          'hui_tou_sheng',
          'hui_tou_ke',
          'hui_tou_chong',
          'hui_tou_he',
          'in_san_xing',
        ])
          _known(SemanticRef.changedLine(line.position), state),
        if (monthKnown && dayKnown)
          _known(SemanticRef.changedLine(line.position), 'he_ban'),
      ],
    ],
    for (final hidden in FushenEngine.calculate(chart)) ...[
      _known(SemanticRef.hiddenSpirit(hidden.lineIndex)),
      if (monthKnown && dayKnown)
        _known(SemanticRef.hiddenSpirit(hidden.lineIndex), 'chu_fu'),
      ...calendarMarkers(SemanticRef.hiddenSpirit(hidden.lineIndex)),
    ],
  ];
}

FactRecord _known(SemanticRef ref, [String state = 'xun_kong']) => FactRecord(
  factId: 'state_known-$state-${ref.kind}-${ref.key}',
  subject: ref,
  predicateId: 'state_known',
  value: RuleValue.string(state),
  origin: FactOrigin.original,
);
