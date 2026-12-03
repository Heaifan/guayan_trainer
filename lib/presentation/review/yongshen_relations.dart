import '../../domain/di_zhi.dart';
import '../../domain/relation_endpoint.dart';
import '../../domain/relation_type.dart';
import '../../domain/wu_xing.dart';
import 'month_day_special_relations.dart';
import 'review_page_state.dart';

class YongShenAnalysis {
  const YongShenAnalysis({
    required this.yongShen,
    required this.yuanShen,
    required this.jiShen,
    required this.yongShenPositions,
    required this.yuanShenPositions,
    required this.jiShenPositions,
    required this.relationIds,
    required this.monthDayLinks,
  });

  final String yongShen;
  final String? yuanShen;
  final String? jiShen;
  final Set<int> yongShenPositions;
  final Set<int> yuanShenPositions;
  final Set<int> jiShenPositions;
  final Set<String> relationIds;
  final List<MonthDaySpecialLink> monthDayLinks;
}

YongShenAnalysis analyzeYongShen(
  ReviewPageState state,
  String yongShenRelative,
  List<MonthDaySpecialLink> allMonthDayLinks,
) {
  final yongLines = [
    for (final line in state.lines)
      if (line.sixRelative == yongShenRelative) line,
  ];
  final yongPos = {for (final l in yongLines) l.position};
  final yongBranch = yongLines.isEmpty ? null : yongLines.first.branch;
  final yongWx = yongBranch == null
      ? null
      : DiZhi.tryFromLabel(yongBranch)?.wuXing;

  String? yuanRel;
  String? jiRel;
  final yuanPos = <int>{};
  final jiPos = <int>{};

  if (yongWx != null) {
    for (final line in state.lines) {
      final b = line.branch;
      final wx = b == null ? null : DiZhi.tryFromLabel(b)?.wuXing;
      if (wx == null) continue;
      if (_generates(wx, yongWx)) {
        yuanRel ??= line.sixRelative;
        yuanPos.add(line.position);
      } else if (_controls(wx, yongWx)) {
        jiRel ??= line.sixRelative;
        jiPos.add(line.position);
      }
    }
  }

  final yongEndpoints = {
    for (final pos in yongPos) YaoEndpoint(LineScope.original, pos),
  };
  final relationIds = <String>{};
  for (final r in state.relationRecords) {
    final isShengKe = r.relationType == RelationType.sheng ||
        r.relationType == RelationType.ke ||
        r.relationType == RelationType.huiTouSheng ||
        r.relationType == RelationType.huiTouKe;
    if (!isShengKe) continue;
    final to = r.toRef;
    final from = r.fromRef;
    if (to is YaoEndpoint && yongEndpoints.contains(to)) {
      relationIds.add(r.id);
    } else if (from is YaoEndpoint && yongEndpoints.contains(from)) {
      relationIds.add(r.id);
    }
  }

  final mdLinks = <MonthDaySpecialLink>[
    for (final link in allMonthDayLinks)
      if (link.targetScope == LineScope.original &&
          yongPos.contains(link.targetPosition))
        link,
  ];

  return YongShenAnalysis(
    yongShen: yongShenRelative,
    yuanShen: yuanRel,
    jiShen: jiRel,
    yongShenPositions: yongPos,
    yuanShenPositions: yuanPos,
    jiShenPositions: jiPos,
    relationIds: relationIds,
    monthDayLinks: mdLinks,
  );
}

bool _generates(WuXing a, WuXing b) => switch (a) {
  WuXing.mu => b == WuXing.huo,
  WuXing.huo => b == WuXing.tu,
  WuXing.tu => b == WuXing.jin,
  WuXing.jin => b == WuXing.shui,
  WuXing.shui => b == WuXing.mu,
};

bool _controls(WuXing a, WuXing b) => switch (a) {
  WuXing.mu => b == WuXing.tu,
  WuXing.tu => b == WuXing.shui,
  WuXing.shui => b == WuXing.huo,
  WuXing.huo => b == WuXing.jin,
  WuXing.jin => b == WuXing.mu,
};
