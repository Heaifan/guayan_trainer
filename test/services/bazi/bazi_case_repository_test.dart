import 'package:flutter_test/flutter_test.dart';
import 'package:guayan_trainer/domain/bazi/bazi_models.dart';
import 'package:guayan_trainer/services/bazi/bazi_case_record.dart';
import 'package:guayan_trainer/services/bazi/bazi_case_repository.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  test('JsonBaziCaseRepository persists, searches, favorites and deletes', () async {
    SharedPreferences.setMockInitialValues({});
    final repo = await JsonBaziCaseRepository.open();

    final now = DateTime(2026, 12, 10, 10, 0);
    final r1 = BaziCaseRecord(
      id: 'bazi-1',
      input: BaziInput(
        name: '张三',
        gender: BaziGender.male,
        birthDateTime: DateTime(1995, 6, 15, 10, 30),
      ),
      pillarSummary: '乙亥 壬午 辛巳 癸巳',
      note: '测试批注',
      createdAt: now,
      updatedAt: now,
    );
    final r2 = BaziCaseRecord(
      id: 'bazi-2',
      input: BaziInput(
        name: '李四',
        gender: BaziGender.female,
        birthDateTime: DateTime(2000, 1, 1, 8, 0),
      ),
      pillarSummary: '己卯 丙子 戊午 丙辰',
      createdAt: now,
      updatedAt: now.add(const Duration(minutes: 1)),
    );

    await repo.save(r1);
    await repo.save(r2);

    final all = await repo.list();
    expect(all.length, 2);
    expect(all.first.id, 'bazi-2');

    final search = await repo.list(keyword: '张三');
    expect(search.length, 1);
    expect(search.first.note, '测试批注');

    await repo.setFavorite('bazi-1', true);
    final favs = await repo.list(favoritesOnly: true);
    expect(favs.length, 1);
    expect(favs.first.id, 'bazi-1');

    await repo.delete('bazi-2');
    expect((await repo.list()).length, 1);
    expect(await repo.read('bazi-2'), isNull);
  });
}
