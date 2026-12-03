import 'package:flutter_test/flutter_test.dart';
import 'package:guayan_trainer/domain/line_state.dart';
import 'package:guayan_trainer/domain/relation_endpoint.dart';
import 'package:guayan_trainer/domain/wu_xing.dart';
import 'package:guayan_trainer/presentation/review/review_page_state.dart';
import 'package:guayan_trainer/presentation/review/sanhe_relations.dart';

void main() {
  test('detects two-moving-one-changed SanHe and relation to Shi-Yao', () {
    const state = ReviewPageState(
      question: '两动一变三合测试',
      focusedRelations: [],
      allRelations: [],
      lines: [
        ReviewLineView(
          position: 1,
          movementType: MovementType.laoYin,
          branch: '未',
          changed: ReviewChangedLine(
            earthlyBranch: '卯',
            movementType: MovementType.shaoYang,
          ),
        ),
        ReviewLineView(
          position: 3,
          movementType: MovementType.laoYin,
          branch: '卯',
          changed: ReviewChangedLine(
            earthlyBranch: '亥',
            movementType: MovementType.shaoYang,
          ),
        ),
        ReviewLineView(
          position: 6,
          movementType: MovementType.shaoYin,
          branch: '申',
          shiYing: '世',
        ),
      ],
    );

    final links = computeSanHeLinks(state);
    expect(links, hasLength(1));
    expect(links.first.formation, SanHeFormation.twoMovingOneChanged);
    expect(links.first.shiRelationLabel, '世克局');
  });

  test('detects one-moving-two-changed SanHe', () {
    const state = ReviewPageState(
      question: '两变一动三合测试',
      focusedRelations: [],
      allRelations: [],
      lines: [
        ReviewLineView(
          position: 1,
          movementType: MovementType.laoYang,
          branch: '寅',
          changed: ReviewChangedLine(
            earthlyBranch: '午',
            movementType: MovementType.shaoYin,
          ),
        ),
        ReviewLineView(
          position: 4,
          movementType: MovementType.laoYin,
          branch: '酉',
          changed: ReviewChangedLine(
            earthlyBranch: '戌',
            movementType: MovementType.shaoYang,
          ),
        ),
      ],
    );

    final links = computeSanHeLinks(state);
    expect(links, hasLength(1));
    expect(links.first.element, WuXing.huo);
    expect(links.first.formation, SanHeFormation.oneMovingTwoChanged);
    expect(
      links.first.members.where((m) => m.scope == LineScope.changed),
      hasLength(2),
    );
  });

  test('rejects SanHe if any participating line is void or clashed by month/day', () {
    // 成员卯木旬空 -> 不成局
    const voidState = ReviewPageState(
      question: '空亡不成三合',
      focusedRelations: [],
      allRelations: [],
      lines: [
        ReviewLineView(
          position: 1,
          movementType: MovementType.laoYin,
          branch: '未',
        ),
        ReviewLineView(
          position: 3,
          movementType: MovementType.laoYin,
          branch: '卯',
          isVoid: true,
          changed: ReviewChangedLine(
            earthlyBranch: '亥',
            movementType: MovementType.shaoYang,
          ),
        ),
      ],
    );
    expect(computeSanHeLinks(voidState), isEmpty);

    // 成员亥水逢巳日冲破 -> 不成局
    const clashedState = ReviewPageState(
      question: '日冲不成三合',
      dayPillar: '乙巳',
      focusedRelations: [],
      allRelations: [],
      lines: [
        ReviewLineView(
          position: 1,
          movementType: MovementType.laoYin,
          branch: '未',
        ),
        ReviewLineView(
          position: 3,
          movementType: MovementType.laoYin,
          branch: '卯',
          changed: ReviewChangedLine(
            earthlyBranch: '亥',
            movementType: MovementType.shaoYang,
          ),
        ),
      ],
    );
    expect(computeSanHeLinks(clashedState), isEmpty);

    // 成员卯木被卦中静爻酉金冲破 -> 不成局
    const lineClashedState = ReviewPageState(
      question: '卦中他爻相冲不成三合',
      focusedRelations: [],
      allRelations: [],
      lines: [
        ReviewLineView(
          position: 1,
          movementType: MovementType.laoYin,
          branch: '未',
        ),
        ReviewLineView(
          position: 3,
          movementType: MovementType.laoYin,
          branch: '卯',
          changed: ReviewChangedLine(
            earthlyBranch: '亥',
            movementType: MovementType.shaoYang,
          ),
        ),
        ReviewLineView(
          position: 6,
          movementType: MovementType.shaoYin,
          branch: '酉',
        ),
      ],
    );
    expect(computeSanHeLinks(lineClashedState), isEmpty);
  });
}
