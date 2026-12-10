/// 八字神煞 JSON 资产解析与逐柱匹配引擎（纯 Dart，零 Flutter 依赖）。
library;

import 'dart:convert';

import 'bazi_models.dart';

class BaziShenShaEngine {
  BaziShenShaEngine.fromJson(String source) {
    final decoded = jsonDecode(source) as Map<String, dynamic>;
    ruleSetId = decoded['ruleSetId'] as String;
    ruleVersion = decoded['ruleVersion'] as int;
    _rules = (decoded['rules'] as List).cast<Map<String, dynamic>>();
  }

  late final String ruleSetId;
  late final int ruleVersion;
  late final List<Map<String, dynamic>> _rules;

  int get ruleCount => _rules.length;

  List<BaziPillar> attachToPillars(List<BaziPillar> pillars) {
    if (pillars.length < 4) return pillars;
    final year = pillars[0];
    final month = pillars[1];
    final day = pillars[2];

    final hitsPerPillar = List.generate(pillars.length, (_) => <BaziShenShaHit>[]);

    for (final rule in _rules) {
      final id = rule['id'] as String;
      final name = rule['name'] as String;
      final category = rule['category'] as String;
      final basisDesc = rule['basisDesc'] as String;
      final source = rule['source'] as String;

      if (source == 'dayPillar') {
        final allowed = (rule['pillars'] as List).cast<String>();
        if (allowed.contains(day.label)) {
          hitsPerPillar[2].add(
            BaziShenShaHit(id: id, name: name, category: category, basisDesc: basisDesc),
          );
        }
        continue;
      }

      final mapping = rule['mapping'] as Map<String, dynamic>;
      for (var i = 0; i < pillars.length; i++) {
        final p = pillars[i];
        final matched = _matchesPillar(
          source: source,
          mapping: mapping,
          pillar: p,
          pillarIndex: i,
          year: year,
          month: month,
          day: day,
        );
        if (matched) {
          hitsPerPillar[i].add(
            BaziShenShaHit(id: id, name: name, category: category, basisDesc: basisDesc),
          );
        }
      }
    }

    return [
      for (var i = 0; i < pillars.length; i++)
        pillars[i].copyWith(shenSha: List.unmodifiable(hitsPerPillar[i])),
    ];
  }

  bool _matchesPillar({
    required String source,
    required Map<String, dynamic> mapping,
    required BaziPillar pillar,
    required int pillarIndex,
    required BaziPillar year,
    required BaziPillar month,
    required BaziPillar day,
  }) {
    bool inMap(String key, String target) {
      final list = mapping[key];
      return list is List && list.contains(target);
    }

    return switch (source) {
      'dayGan' => inMap(day.gan.label, pillar.zhi.label),
      'yearGan' => inMap(year.gan.label, pillar.zhi.label),
      'yearOrDayGan' =>
        inMap(year.gan.label, pillar.zhi.label) ||
        inMap(day.gan.label, pillar.zhi.label),
      'yearBranch' =>
        pillarIndex != 0 && inMap(year.zhi.label, pillar.zhi.label),
      'yearOrDayBranch' =>
        (pillarIndex != 0 && inMap(year.zhi.label, pillar.zhi.label)) ||
        (pillarIndex != 2 && inMap(day.zhi.label, pillar.zhi.label)),
      'monthBranch' => inMap(month.zhi.label, pillar.zhi.label),
      'monthBranchGan' => inMap(month.zhi.label, pillar.gan.label),
      'monthBranchGanOrZhi' =>
        inMap(month.zhi.label, pillar.gan.label) ||
        inMap(month.zhi.label, pillar.zhi.label),
      _ => false,
    };
  }
}
