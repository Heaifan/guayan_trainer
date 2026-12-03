import 'package:flutter_test/flutter_test.dart';
import 'package:guayan_trainer/domain/di_zhi.dart';
import 'package:guayan_trainer/domain/line_state.dart';
import 'package:guayan_trainer/domain/relation_endpoint.dart';
import 'package:guayan_trainer/domain/relation_instance.dart';
import 'package:guayan_trainer/domain/relation_type.dart';
import 'package:guayan_trainer/presentation/review/review_page_state.dart';
import 'package:guayan_trainer/presentation/review/tomb_relations.dart';

void main() {
  test('丑土不生申酉金，辰土不克亥子水', () {
    final branches = <RelationEndpoint, DiZhi>{
      YaoEndpoint(LineScope.original, 1): DiZhi.chou,
      YaoEndpoint(LineScope.original, 2): DiZhi.shen,
      YaoEndpoint(LineScope.original, 3): DiZhi.you,
      YaoEndpoint(LineScope.original, 4): DiZhi.chen,
      YaoEndpoint(LineScope.original, 5): DiZhi.hai,
      YaoEndpoint(LineScope.original, 6): DiZhi.zi,
    };

    RelationInstance rel(RelationType type, int from, int to) =>
        RelationInstance.from(
          type: type,
          ruleId: 'test',
          source: YaoEndpoint(LineScope.original, from),
          target: YaoEndpoint(LineScope.original, to),
        );

    expect(
      isMingyiExcludedShengKe(rel(RelationType.sheng, 1, 2), (e) => branches[e]),
      isTrue,
    );
    expect(
      isMingyiExcludedShengKe(rel(RelationType.sheng, 1, 3), (e) => branches[e]),
      isTrue,
    );
    expect(
      isMingyiExcludedShengKe(rel(RelationType.ke, 4, 5), (e) => branches[e]),
      isTrue,
    );
    expect(
      isMingyiExcludedShengKe(rel(RelationType.ke, 4, 6), (e) => branches[e]),
      isTrue,
    );
    expect(
      isMingyiExcludedShengKe(rel(RelationType.sheng, 4, 2), (e) => branches[e]),
      isFalse,
    );
  });

  test('入库与出库遵循明易五条入库与三条出库秘籍，且土不入库', () {
    final state = ReviewPageState(
      question: '入库测试',
      monthPillar: '己巳月',
      dayPillar: '甲午日',
      lines: [
        // 1: 静爻 子水 -> 入 2 爻 辰库（库被 3 爻 戌 冲 -> 出库）
        const ReviewLineView(
          position: 1,
          movementType: MovementType.shaoYang,
          branch: '子',
        ),
        // 2: 动爻 辰土（非空，土不入库）
        const ReviewLineView(
          position: 2,
          movementType: MovementType.laoYang,
          branch: '辰',
          changed: ReviewChangedLine(
            movementType: MovementType.laoYang,
            earthlyBranch: '戌',
          ),
        ),
        // 3: 静爻 午火 -> 入 2 爻变爻 戌库（且 午 临日 -> 出库）
        const ReviewLineView(
          position: 3,
          movementType: MovementType.shaoYin,
          branch: '午',
        ),
        // 4: 动爻 申金 -> 只入同位变爻 丑库（未冲、未临日 -> 入库）
        const ReviewLineView(
          position: 4,
          movementType: MovementType.laoYin,
          branch: '申',
          changed: ReviewChangedLine(
            movementType: MovementType.laoYin,
            earthlyBranch: '丑',
          ),
        ),
        // 5: 动爻 亥水，变爻 辰土 旬空（空库不收）
        const ReviewLineView(
          position: 5,
          movementType: MovementType.laoYang,
          branch: '亥',
          changed: ReviewChangedLine(
            movementType: MovementType.laoYang,
            earthlyBranch: '辰',
            isVoid: true,
          ),
        ),
        // 6: 静爻 酉金 -> 入 4 爻变爻 丑库（入库）；同时变卦静爻 巳火 -> 入 2 爻变爻 戌库（2变爻戌与2动爻辰相冲 -> 出库）
        const ReviewLineView(
          position: 6,
          movementType: MovementType.shaoYang,
          branch: '酉',
          changed: ReviewChangedLine(
            movementType: MovementType.shaoYang,
            earthlyBranch: '巳',
          ),
        ),
      ],
      focusedRelations: const [],
      allRelations: const [],
    );

    final links = computeTombLinks(state);

    // 4 爻 申 -> 同位变爻 丑（入库）
    expect(
      links.any(
        (l) =>
            l.sourcePosition == 4 &&
            l.sourceScope == LineScope.original &&
            l.targetPosition == 4 &&
            l.targetScope == LineScope.changed &&
            !l.isOut,
      ),
      isTrue,
    );
    // 6 爻 酉 -> 4 爻变爻 丑（入库）
    expect(
      links.any(
        (l) =>
            l.sourcePosition == 6 &&
            l.sourceScope == LineScope.original &&
            l.targetPosition == 4 &&
            l.targetScope == LineScope.changed &&
            !l.isOut,
      ),
      isTrue,
    );
    // 5 爻变爻 辰 旬空，不能收 1 爻 子水
    expect(
      links.any(
        (l) =>
            l.sourcePosition == 1 &&
            l.targetPosition == 5 &&
            l.targetScope == LineScope.changed,
      ),
      isFalse,
    );
    // 3 爻 午（临日）-> 2 爻变爻 戌（出库）
    expect(
      links.any(
        (l) =>
            l.sourcePosition == 3 &&
            l.targetPosition == 2 &&
            l.targetScope == LineScope.changed &&
            l.isOut,
      ),
      isTrue,
    );
    // 6 爻变卦静爻 巳 -> 2 爻变爻 戌（出库）
    expect(
      links.any(
        (l) =>
            l.sourcePosition == 6 &&
            l.sourceScope == LineScope.changed &&
            l.targetPosition == 2 &&
            l.targetScope == LineScope.changed &&
            l.isOut,
      ),
      isTrue,
    );
  });
}
