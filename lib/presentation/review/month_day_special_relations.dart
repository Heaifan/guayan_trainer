import '../../domain/di_zhi.dart';
import '../../domain/relation_endpoint.dart';
import 'review_page_state.dart';

class MonthDaySpecialLink {
  const MonthDaySpecialLink({
    required this.isMonth,
    required this.isChong,
    required this.targetScope,
    required this.targetPosition,
    required this.label,
  });

  final bool isMonth;
  final bool isChong;
  final LineScope targetScope;
  final int targetPosition;
  final String label;
}

class MonthDaySpecialResult {
  const MonthDaySpecialResult({
    required this.links,
    required this.darkMovingPositions,
  });

  final List<MonthDaySpecialLink> links;
  final Set<int> darkMovingPositions;
}

MonthDaySpecialResult computeMonthDaySpecials(ReviewPageState state) {
  final monthZhi = _pillarZhi(state.monthPillar);
  final dayZhi = _pillarZhi(state.dayPillar);
  if (monthZhi == null && dayZhi == null) {
    return const MonthDaySpecialResult(links: [], darkMovingPositions: {});
  }

  final links = <MonthDaySpecialLink>[];
  final darkMoving = <int>{};

  for (final line in state.lines) {
    final moving = line.movementType.isMoving;
    final origZhi = line.branch == null ? null : DiZhi.tryFromLabel(line.branch!);
    final origIsVoid =
        line.isVoid ||
        (origZhi != null && (state.xunKong?.contains(origZhi.label) ?? false));
    if (origZhi != null) {
      _collectForEndpoint(
        links: links,
        darkMoving: darkMoving,
        monthZhi: monthZhi,
        dayZhi: dayZhi,
        targetZhi: origZhi,
        scope: LineScope.original,
        position: line.position,
        isMoving: moving,
        isVoid: origIsVoid,
        isVoidForHe: origIsVoid,
      );
    }

    final changed = line.changed;
    final chgBranch = changed?.earthlyBranch;
    final chgZhi = chgBranch == null ? null : DiZhi.tryFromLabel(chgBranch);
    if (chgZhi != null) {
      final chgSelfVoid =
          changed!.isVoid || (state.xunKong?.contains(chgZhi.label) ?? false);
      _collectForEndpoint(
        links: links,
        darkMoving: darkMoving,
        monthZhi: monthZhi,
        dayZhi: dayZhi,
        targetZhi: chgZhi,
        scope: LineScope.changed,
        position: line.position,
        isMoving: moving,
        isVoid: chgSelfVoid,
        // 空爻化出来的变爻同样不能合
        isVoidForHe: chgSelfVoid || (moving && origIsVoid),
      );
    }
  }

  return MonthDaySpecialResult(links: links, darkMovingPositions: darkMoving);
}

void _collectForEndpoint({
  required List<MonthDaySpecialLink> links,
  required Set<int> darkMoving,
  required DiZhi? monthZhi,
  required DiZhi? dayZhi,
  required DiZhi targetZhi,
  required LineScope scope,
  required int position,
  required bool isMoving,
  required bool isVoid,
  required bool isVoidForHe,
}) {
  if (monthZhi != null) {
    if (monthZhi.chong == targetZhi) {
      links.add(
        MonthDaySpecialLink(
          isMonth: true,
          isChong: true,
          targetScope: scope,
          targetPosition: position,
          label: '月破',
        ),
      );
    } else if (!isVoidForHe && monthZhi.he == targetZhi) {
      links.add(
        MonthDaySpecialLink(
          isMonth: true,
          isChong: false,
          targetScope: scope,
          targetPosition: position,
          label: isMoving ? '月合·合绊' : '月合',
        ),
      );
    }
  }

  if (dayZhi != null) {
    if (dayZhi.chong == targetZhi) {
      final String label;
      if (isVoid) {
        label = '日破·冲实';
      } else if (isMoving) {
        label = '日破·冲脱';
      } else {
        label = '日冲·暗动';
        if (scope == LineScope.original) {
          darkMoving.add(position);
        }
      }
      links.add(
        MonthDaySpecialLink(
          isMonth: false,
          isChong: true,
          targetScope: scope,
          targetPosition: position,
          label: label,
        ),
      );
    } else if (!isVoidForHe && dayZhi.he == targetZhi) {
      links.add(
        MonthDaySpecialLink(
          isMonth: false,
          isChong: false,
          targetScope: scope,
          targetPosition: position,
          label: isMoving ? '日合·合绊' : '日合',
        ),
      );
    }
  }
}

DiZhi? _pillarZhi(String? pillar) {
  if (pillar == null || pillar.isEmpty) return null;
  for (final zhi in DiZhi.values) {
    if (pillar.contains(zhi.label)) return zhi;
  }
  return null;
}
