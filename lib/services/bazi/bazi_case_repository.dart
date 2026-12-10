/// 八字命例仓库接口与本地 SharedPreferences JSON 实现。
library;

import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import 'bazi_case_record.dart';

abstract interface class BaziCaseRepository {
  Future<void> save(BaziCaseRecord record);
  Future<List<BaziCaseRecord>> list({String keyword = '', bool favoritesOnly = false, String? tag});
  Future<BaziCaseRecord?> read(String id);
  Future<void> delete(String id);
  Future<void> setFavorite(String id, bool value);
}

class JsonBaziCaseRepository implements BaziCaseRepository {
  JsonBaziCaseRepository._(this._prefs);

  static const _idsKey = 'guayan.bazi.cases.v1.ids';
  static const _itemPrefix = 'guayan.bazi.cases.v1.item.';
  final SharedPreferences _prefs;

  static Future<JsonBaziCaseRepository> open() async =>
      JsonBaziCaseRepository._(await SharedPreferences.getInstance());

  List<String> _ids() => List<String>.from(_prefs.getStringList(_idsKey) ?? const []);

  @override
  Future<void> save(BaziCaseRecord record) async {
    final ids = _ids();
    if (!ids.contains(record.id)) {
      ids.insert(0, record.id);
      await _prefs.setStringList(_idsKey, ids);
    }
    await _prefs.setString('$_itemPrefix${record.id}', jsonEncode(record.toJson()));
  }

  @override
  Future<BaziCaseRecord?> read(String id) async {
    final raw = _prefs.getString('$_itemPrefix$id');
    if (raw == null) return null;
    return BaziCaseRecord.fromJson(
      Map<String, Object?>.from(jsonDecode(raw) as Map),
    );
  }

  @override
  Future<List<BaziCaseRecord>> list({
    String keyword = '',
    bool favoritesOnly = false,
    String? tag,
  }) async {
    final q = keyword.trim().toLowerCase();
    final items = <BaziCaseRecord>[];
    for (final id in _ids()) {
      final rec = await read(id);
      if (rec == null) continue;
      if (favoritesOnly && !rec.isFavorite) continue;
      if (tag != null && tag.isNotEmpty && !rec.tags.contains(tag)) continue;
      if (q.isNotEmpty) {
        final hay = '${rec.input.name} ${rec.pillarSummary} ${rec.note} ${rec.tags.join(' ')}'.toLowerCase();
        if (!hay.contains(q)) continue;
      }
      items.add(rec);
    }
    items.sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
    return items;
  }

  @override
  Future<void> delete(String id) async {
    final ids = _ids()..remove(id);
    await _prefs.setStringList(_idsKey, ids);
    await _prefs.remove('$_itemPrefix$id');
  }

  @override
  Future<void> setFavorite(String id, bool value) async {
    final rec = await read(id);
    if (rec == null) return;
    await save(rec.copyWith(isFavorite: value, updatedAt: DateTime.now()));
  }
}
