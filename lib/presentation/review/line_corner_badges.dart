import '../../domain/di_zhi.dart';
import '../../domain/relation_endpoint.dart';
import 'hidden_deity_badges.dart';
import 'month_day_special_relations.dart';
import 'review_page_state.dart';
import 'tomb_relations.dart';

enum CornerBadgeTone { positive, negative, info, highlight }

class LineCornerBadge {
  const LineCornerBadge({
    required this.label,
    required this.tone,
    this.solid = false,
    this.priority = 50,
    this.monthDayLink,
    this.tombLink,
    this.hiddenLink,
  });

  final String label;
  final CornerBadgeTone tone;
  final bool solid;
  final int priority;
  final MonthDaySpecialLink? monthDayLink;
  final TombLink? tombLink;
  final HiddenRelationLink? hiddenLink;
}

class HiddenSlotBadge {
  const HiddenSlotBadge({required this.emerged, this.badge});

  final bool emerged;
  final LineCornerBadge? badge;
}

class LineRowCornerBadges {
  const LineRowCornerBadges({
    this.primaryHidden = const HiddenSlotBadge(emerged: false),
    this.oppositeHidden = const HiddenSlotBadge(emerged: false),
    this.mainBadges = const [],
    this.changedBadges = const [],
  });

  final HiddenSlotBadge primaryHidden;
  final HiddenSlotBadge oppositeHidden;
  final List<LineCornerBadge> mainBadges;
  final List<LineCornerBadge> changedBadges;
}

Map<int, LineRowCornerBadges> computeBoardCornerBadges({
  required ReviewPageState state,
  required List<MonthDaySpecialLink> monthDayLinks,
  required List<TombLink> tombLinks,
}) {
  final monthZhi = _pillarZhi(state.monthPillar);
  final dayZhi = _pillarZhi(state.dayPillar);
  final result = <int, LineRowCornerBadges>{};

  for (final line in state.lines) {
    final pos = line.position;
    final flyingZhi =
        line.branch == null ? null : DiZhi.tryFromLabel(line.branch!);
    result[pos] = LineRowCornerBadges(
      primaryHidden: computeHiddenSlotBadge(
        position: pos,
        isPrimary: true,
        hidden: line.primaryHidden,
        flyingZhi: flyingZhi,
        flyingVoid: line.isVoid,
        monthZhi: monthZhi,
        dayZhi: dayZhi,
      ),
      oppositeHidden: computeHiddenSlotBadge(
        position: pos,
        isPrimary: false,
        hidden: line.oppositeHidden,
        flyingZhi: flyingZhi,
        flyingVoid: line.isVoid,
        monthZhi: monthZhi,
        dayZhi: dayZhi,
      ),
      mainBadges: _collectYaoBadges(
        LineScope.original,
        pos,
        monthDayLinks,
        tombLinks,
      ),
      changedBadges: _collectYaoBadges(
        LineScope.changed,
        pos,
        monthDayLinks,
        tombLinks,
      ),
    );
  }
  return result;
}

List<LineCornerBadge> _collectYaoBadges(
  LineScope scope,
  int position,
  List<MonthDaySpecialLink> monthDayLinks,
  List<TombLink> tombLinks,
) {
  final list = <LineCornerBadge>[];
  final seen = <String>{};
  for (final link in monthDayLinks) {
    if (link.targetScope != scope || link.targetPosition != position) continue;
    final badge = _monthDayToBadge(link);
    if (seen.add(badge.label)) list.add(badge);
  }
  for (final link in tombLinks) {
    if (link.sourceScope != scope || link.sourcePosition != position) continue;
    final label = link.isOut ? '出库' : '入库';
    if (!seen.add(label)) continue;
    list.add(
      LineCornerBadge(
        label: label,
        tone: link.isOut ? CornerBadgeTone.positive : CornerBadgeTone.info,
        priority: 40,
        tombLink: link,
      ),
    );
  }
  list.sort((a, b) => a.priority.compareTo(b.priority));
  return list;
}

LineCornerBadge _monthDayToBadge(MonthDaySpecialLink link) {
  if (link.label == '月破') {
    return LineCornerBadge(
      label: '月破',
      tone: CornerBadgeTone.negative,
      priority: 10,
      monthDayLink: link,
    );
  }
  if (link.label.startsWith('日破')) {
    final isShi = link.label.contains('冲实');
    return LineCornerBadge(
      label: isShi ? '冲实' : '日破',
      tone: isShi ? CornerBadgeTone.highlight : CornerBadgeTone.negative,
      priority: 12,
      monthDayLink: link,
    );
  }
  if (link.label.contains('暗动')) {
    return LineCornerBadge(
      label: '暗动',
      tone: CornerBadgeTone.highlight,
      priority: 18,
      monthDayLink: link,
    );
  }
  return LineCornerBadge(
    label: link.isMonth ? '月合' : '日合',
    tone: CornerBadgeTone.info,
    priority: 30,
    monthDayLink: link,
  );
}

DiZhi? _pillarZhi(String? pillar) {
  if (pillar == null || pillar.isEmpty) return null;
  for (final zhi in DiZhi.values) {
    if (pillar.contains(zhi.label)) return zhi;
  }
  return null;
}
