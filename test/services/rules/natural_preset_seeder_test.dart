import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:guayan_trainer/domain/calendar/day/ganzhi_day.dart';
import 'package:guayan_trainer/domain/calendar/day/xun_kong.dart';
import 'package:guayan_trainer/domain/casting/cast_chart.dart';
import 'package:guayan_trainer/domain/casting/casting_engine.dart';
import 'package:guayan_trainer/domain/casting/six_relative.dart';
import 'package:guayan_trainer/domain/di_zhi.dart';
import 'package:guayan_trainer/domain/line_state.dart';
import 'package:guayan_trainer/domain/rules/facts/fact_record.dart';
import 'package:guayan_trainer/domain/rules/facts/sanhe_facts.dart';
import 'package:guayan_trainer/domain/rules/facts/semantic_ref.dart';
import 'package:guayan_trainer/domain/rules/library/rule_library_service.dart';
import 'package:guayan_trainer/domain/rules/library/rule_library_store.dart';
import 'package:guayan_trainer/domain/rules/natural_rules/natural_editor_draft.dart';
import 'package:guayan_trainer/domain/rules/natural_rules/natural_rule_bundle_codec.dart';
import 'package:guayan_trainer/domain/rules/natural_rules/natural_rule_store.dart';
import 'package:guayan_trainer/domain/tian_gan.dart';
import 'package:guayan_trainer/domain/wu_xing.dart';
import 'package:guayan_trainer/services/rules/natural_preset_seeder.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  test('wenwang_fengshui.v1.json decodes, is editable, and seeds idempotently', () async {
    SharedPreferences.setMockInitialValues({});
    final raw = File('assets/rules/wenwang_fengshui.v1.json').readAsStringSync();
    final decoded = decodeNaturalRulesBundle(raw);
    expect(decoded.length, 102);

    for (final rule in decoded) {
      expect(() => NaturalEditorDraft.fromRule(rule), returnsNormally);
    }

    final mijiRaws = [
      for (final path in NaturalPresetSeeder.mijiAssetPaths)
        File(path).readAsStringSync(),
    ];
    final mijiDecoded = [
      for (final mRaw in mijiRaws) ...decodeNaturalRulesBundle(mRaw),
    ];
    expect(mijiDecoded.length, 117);
    for (final rule in mijiDecoded) {
      expect(() => NaturalEditorDraft.fromRule(rule), returnsNormally);
    }

    final healthRaws = [
      for (final path in NaturalPresetSeeder.healthAssetPaths)
        File(path).readAsStringSync(),
    ];
    final healthDecoded = [
      for (final hRaw in healthRaws) ...decodeNaturalRulesBundle(hRaw),
    ];
    expect(healthDecoded.length, 26);
    for (final rule in healthDecoded) {
      expect(() => NaturalEditorDraft.fromRule(rule), returnsNormally);
    }

    final store = NaturalRuleStore();
    await store.load();
    final library = RuleLibraryService(RuleLibraryStore());
    await library.load();

    await NaturalPresetSeeder.seedAll(
      store: store,
      library: library,
      wenwangRawJson: raw,
      mijiRawJsons: mijiRaws,
      healthRawJsons: healthRaws,
    );

    final folder = library.index.folders
        .where((f) => f.name == NaturalPresetSeeder.wenwangFolderName)
        .firstOrNull;
    final mijiFolder = library.index.folders
        .where((f) => f.name == NaturalPresetSeeder.mijiFolderName)
        .firstOrNull;
    final healthFolder = library.index.folders
        .where((f) => f.name == NaturalPresetSeeder.healthFolderName)
        .firstOrNull;
    expect(folder, isNotNull);
    expect(mijiFolder, isNotNull);
    expect(healthFolder, isNotNull);
    expect(store.rules.length, 245);
    for (final rule in decoded) {
      expect(library.index.ruleFolderIds[rule.id], folder!.folderId);
    }
    for (final rule in mijiDecoded) {
      expect(library.index.ruleFolderIds[rule.id], mijiFolder!.folderId);
    }
    for (final rule in healthDecoded) {
      expect(library.index.ruleFolderIds[rule.id], healthFolder!.folderId);
    }

    // Deleting a rule afterwards must not be undone by subsequent seedAll calls.
    await store.delete(decoded.last.id);
    await NaturalPresetSeeder.seedAll(
      store: store,
      library: library,
      wenwangRawJson: raw,
      mijiRawJsons: mijiRaws,
      healthRawJsons: healthRaws,
    );
    expect(store.rules.length, 244);
  });

  test('addSanHeFacts emits element-specific san_he and all 5 relative tomb states', () {
    final base = CastingEngine.cast(
      const [
        MovementType.shaoYin,
        MovementType.shaoYin,
        MovementType.shaoYin,
        MovementType.shaoYin,
        MovementType.shaoYin,
        MovementType.shaoYin,
      ],
      dayGan: TianGan.jia,
    );
    // 构造无冲的亥卯未三合木局，同时覆盖五六亲（初爻未=木库, 2爻辰=水土库, 3爻卯=官鬼, 4爻亥=父母, 5爻丑=金库, 6爻戌=火库）
    final chart = CastChart(
      original: base.original,
      changed: null,
      movingPositions: const [1, 3, 4],
      dayGan: TianGan.jia,
      lines: [
        const CastLine(
          position: 1,
          isYang: false,
          isMoving: true,
          gan: TianGan.yi,
          branch: DiZhi.wei,
          relative: SixRelative.fuMu,
          isShi: false,
          isYing: false,
        ),
        const CastLine(
          position: 2,
          isYang: true,
          isMoving: false,
          gan: TianGan.jia,
          branch: DiZhi.chen,
          relative: SixRelative.xiongDi,
          isShi: false,
          isYing: false,
        ),
        const CastLine(
          position: 3,
          isYang: false,
          isMoving: true,
          gan: TianGan.yi,
          branch: DiZhi.mao,
          relative: SixRelative.guanGui,
          isShi: true,
          isYing: false,
        ),
        const CastLine(
          position: 4,
          isYang: true,
          isMoving: true,
          gan: TianGan.ding,
          branch: DiZhi.hai,
          relative: SixRelative.ziSun,
          isShi: false,
          isYing: false,
        ),
        const CastLine(
          position: 5,
          isYang: false,
          isMoving: false,
          gan: TianGan.bing,
          branch: DiZhi.wu,
          relative: SixRelative.qiCai,
          isShi: false,
          isYing: false,
        ),
        const CastLine(
          position: 6,
          isYang: true,
          isMoving: false,
          gan: TianGan.ren,
          branch: DiZhi.xu,
          relative: SixRelative.fuMu,
          isShi: false,
          isYing: true,
        ),
      ],
    );
    final facts = <FactRecord>[];
    addSanHeFacts(
      facts,
      chart,
      const <int>{},
      const <int>{},
      xunKongOf(GanZhiDay.fromCycleIndex(50)), // 甲寅旬空子丑
      DiZhi.yin,
      DiZhi.zi,
      const {
        WuXing.mu: DiZhi.wei,
        WuXing.jin: DiZhi.chou,
        WuXing.shui: DiZhi.chen,
        WuXing.tu: DiZhi.chen,
        WuXing.huo: DiZhi.xu,
      },
    );

    expect(
      facts.any(
        (f) =>
            f.subject == SemanticRef.line(1) &&
            f.predicateId == 'state' &&
            f.value.value == 'san_he_mu',
      ),
      isTrue,
    );
    // 3爻官鬼卯木 -> 1爻未为gui_ku；4爻子孙亥水 -> 2爻辰为zi_ku；
    // 5爻妻财午火 -> 6爻戌为cai_ku；2爻兄弟辰土 -> 2爻辰为xiong_ku；1爻父母未土 -> 2爻辰为fu_ku
    for (final expected in const [
      (1, 'gui_ku'),
      (2, 'zi_ku'),
      (6, 'cai_ku'),
      (2, 'xiong_ku'),
      (2, 'fu_ku'),
    ]) {
      expect(
        facts.any(
          (f) =>
              f.subject == SemanticRef.line(expected.$1) &&
              f.predicateId == 'state' &&
              f.value.value == expected.$2,
        ),
        isTrue,
        reason: 'Missing ${expected.$2} on line ${expected.$1}',
      );
    }
    // 2爻丑土为子孙库/妻财库取决于六亲，至少应产出对应的六亲库状态
    final relativeTombStates = facts
        .where(
          (f) =>
              f.predicateId == 'state' &&
              const {'fu_ku', 'xiong_ku', 'zi_ku', 'cai_ku', 'gui_ku'}
                  .contains(f.value.value),
        )
        .map((f) => f.value.value)
        .toSet();
    expect(relativeTombStates, isNotEmpty);
  });
}
