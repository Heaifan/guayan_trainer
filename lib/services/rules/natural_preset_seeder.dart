import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../domain/rules/library/rule_library_service.dart';
import '../../domain/rules/natural_rules/natural_rule_bundle_codec.dart';
import '../../domain/rules/natural_rules/natural_rule_store.dart';

/// 内置自然规则包预置器：首次运行时创建对应文件夹并导入预置规则。
class NaturalPresetSeeder {
  NaturalPresetSeeder._();

  static const _wenwangSeedKey = 'guayan_builtin_pack_wenwang_fengshui_v4';
  static const wenwangFolderName = '文王卦风水秘法';
  static const wenwangAssetPath = 'assets/rules/wenwang_fengshui.v1.json';

  static const _mijiSeedKey = 'guayan_builtin_pack_fengshui_miji_v1';
  static const mijiFolderName = '文王卦风水技法秘籍';
  static const mijiAssetPaths = [
    'assets/rules/fengshui_miji_01_shiying.v1.json',
    'assets/rules/fengshui_miji_02_guashen.v1.json',
    'assets/rules/fengshui_miji_03_liuqin.v1.json',
    'assets/rules/fengshui_miji_04_liushen.v1.json',
    'assets/rules/fengshui_miji_05_yaowei.v1.json',
  ];

  static const _healthSeedKey = 'guayan_builtin_pack_health_miji_v2';
  static const healthFolderName = '文王卦健康秘籍';
  static const healthAssetPaths = [
    'assets/rules/health_miji_01_rules.v1.json',
    'assets/rules/health_miji_02_organs.v1.json',
  ];

  static Future<void> seedAll({
    required NaturalRuleStore store,
    required RuleLibraryService library,
    SharedPreferences? preferences,
    String? wenwangRawJson,
    List<String>? mijiRawJsons,
    List<String>? healthRawJsons,
  }) async {
    await _seedPack(
      seedKey: _wenwangSeedKey,
      folderName: wenwangFolderName,
      assetPaths: const [wenwangAssetPath],
      store: store,
      library: library,
      preferences: preferences,
      rawJsonOverrides: wenwangRawJson == null ? null : [wenwangRawJson],
    );
    await _seedPack(
      seedKey: _mijiSeedKey,
      folderName: mijiFolderName,
      assetPaths: mijiAssetPaths,
      store: store,
      library: library,
      preferences: preferences,
      rawJsonOverrides: mijiRawJsons,
    );
    await _seedPack(
      seedKey: _healthSeedKey,
      folderName: healthFolderName,
      assetPaths: healthAssetPaths,
      store: store,
      library: library,
      preferences: preferences,
      rawJsonOverrides: healthRawJsons,
    );
  }

  static Future<void> _seedPack({
    required String seedKey,
    required String folderName,
    required List<String> assetPaths,
    required NaturalRuleStore store,
    required RuleLibraryService library,
    SharedPreferences? preferences,
    List<String>? rawJsonOverrides,
  }) async {
    final prefs = preferences ?? await SharedPreferences.getInstance();
    if (prefs.getBool(seedKey) == true) return;

    final raws = rawJsonOverrides ??
        [for (final path in assetPaths) await rootBundle.loadString(path)];
    final existingIds = {for (final r in store.rules) r.id};
    final existingFolder = library.index.folders
        .where((f) => f.name == folderName)
        .firstOrNull;
    final folder = existingFolder ?? await library.createFolder(folderName);

    for (final raw in raws) {
      final rules = decodeNaturalRulesBundle(raw, existingRules: store.rules);
      for (final rule in rules) {
        if (!existingIds.contains(rule.id)) {
          await store.upsert(rule);
          existingIds.add(rule.id);
        }
        if (!library.index.ruleFolderIds.containsKey(rule.id)) {
          await library.moveRule(rule.id, folder.folderId);
        }
      }
    }
    await prefs.setBool(seedKey, true);
  }
}
