import 'package:flutter_test/flutter_test.dart';
import 'package:guayan_trainer/domain/di_zhi.dart';
import 'package:guayan_trainer/domain/line_state.dart';
import 'package:guayan_trainer/presentation/review/jin_tui_shen.dart';
import 'package:guayan_trainer/presentation/review/review_page_state.dart';

void main() {
  test('classifies all 6 pairs of 化进神 and 化退神 plus negative cases', () {
    const pairs = [
      (DiZhi.hai, DiZhi.zi),
      (DiZhi.yin, DiZhi.mao),
      (DiZhi.si, DiZhi.wu),
      (DiZhi.shen, DiZhi.you),
      (DiZhi.chou, DiZhi.chen),
      (DiZhi.wei, DiZhi.xu),
    ];
    for (final (a, b) in pairs) {
      expect(classifyJinTui(a, b), JinTuiKind.jin);
      expect(classifyJinTui(b, a), JinTuiKind.tui);
    }
    // 负例：非进退神组合（如 辰→未、戌→亥、子→午）
    expect(classifyJinTui(DiZhi.chen, DiZhi.wei), isNull);
    expect(classifyJinTui(DiZhi.xu, DiZhi.hai), isNull);
    expect(classifyJinTui(DiZhi.zi, DiZhi.wu), isNull);
  });

  test('computeJinTuiLinks only applies to moving lines', () {
    final state = ReviewPageState(
      question: '进退测试',
      focusedRelations: const [],
      allRelations: const [],
      lines: const [
        ReviewLineView(
          position: 1,
          movementType: MovementType.laoYang,
          branch: '寅',
          changed: ReviewChangedLine(
            earthlyBranch: '卯',
            movementType: MovementType.shaoYin,
          ),
        ),
        ReviewLineView(
          position: 2,
          movementType: MovementType.laoYin,
          branch: '酉',
          changed: ReviewChangedLine(
            earthlyBranch: '申',
            movementType: MovementType.shaoYang,
          ),
        ),
        // 负例：静爻即使有变卦地支也不判进退神
        ReviewLineView(
          position: 3,
          movementType: MovementType.shaoYang,
          branch: '亥',
          changed: ReviewChangedLine(
            earthlyBranch: '子',
            movementType: MovementType.shaoYang,
          ),
        ),
      ],
    );

    final links = computeJinTuiLinks(state);
    expect(links.keys, {1, 2});
    expect(links[1]!.kind, JinTuiKind.jin);
    expect(links[1]!.pillLabel, '进→');
    expect(links[2]!.kind, JinTuiKind.tui);
    expect(links[2]!.pillLabel, '←退');
  });
}
