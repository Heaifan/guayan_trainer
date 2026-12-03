import 'package:flutter_test/flutter_test.dart';
import 'package:guayan_trainer/domain/di_zhi.dart';
import 'package:guayan_trainer/domain/line_state.dart';
import 'package:guayan_trainer/presentation/review/fuyin_fanyin_relations.dart';
import 'package:guayan_trainer/presentation/review/hua_jue_relations.dart';
import 'package:guayan_trainer/presentation/review/review_page_state.dart';
import 'package:guayan_trainer/presentation/review/xing_hai_relations.dart';

void main() {
  test('computeHuaJueLinks supports 水土同宫 (土绝于巳) and ignores static lines', () {
    const state = ReviewPageState(
      question: '化绝测试',
      focusedRelations: [],
      allRelations: [],
      lines: [
        ReviewLineView(
          position: 1,
          movementType: MovementType.laoYang,
          branch: '辰', // 土绝于巳
          changed: ReviewChangedLine(
            earthlyBranch: '巳',
            movementType: MovementType.shaoYin,
          ),
        ),
        ReviewLineView(
          position: 2,
          movementType: MovementType.laoYin,
          branch: '午', // 火绝于亥
          changed: ReviewChangedLine(
            earthlyBranch: '亥',
            movementType: MovementType.shaoYang,
          ),
        ),
        // 负例：静爻不判化绝
        ReviewLineView(
          position: 3,
          movementType: MovementType.shaoYang,
          branch: '卯',
          changed: ReviewChangedLine(
            earthlyBranch: '申',
            movementType: MovementType.shaoYang,
          ),
        ),
      ],
    );
    final links = computeHuaJueLinks(state);
    expect(links.keys, {1, 2});
    expect(links[1]!.detailLabel, '化绝 · 土绝于巳');
    expect(links[2]!.detailLabel, '化绝 · 火绝于亥');
  });

  test('computeFuFanYinLinks detects inner FuYin and inner FanYin', () {
    const fuYinState = ReviewPageState(
      question: '内伏吟',
      focusedRelations: [],
      allRelations: [],
      lines: [
        ReviewLineView(position: 1, movementType: MovementType.laoYang, branch: '子', changed: ReviewChangedLine(earthlyBranch: '子')),
        ReviewLineView(position: 2, movementType: MovementType.shaoYang, branch: '寅', changed: ReviewChangedLine(earthlyBranch: '寅')),
        ReviewLineView(position: 3, movementType: MovementType.shaoYang, branch: '辰', changed: ReviewChangedLine(earthlyBranch: '辰')),
        ReviewLineView(position: 4, movementType: MovementType.shaoYang, branch: '午', changed: ReviewChangedLine(earthlyBranch: '未')),
        ReviewLineView(position: 5, movementType: MovementType.shaoYang, branch: '申', changed: ReviewChangedLine(earthlyBranch: '酉')),
        ReviewLineView(position: 6, movementType: MovementType.shaoYang, branch: '戌', changed: ReviewChangedLine(earthlyBranch: '亥')),
      ],
    );
    final fu = computeFuFanYinLinks(fuYinState);
    expect(fu, hasLength(1));
    expect(fu.first.label, '内卦伏吟');

    const fanYinState = ReviewPageState(
      question: '内反吟',
      focusedRelations: [],
      allRelations: [],
      lines: [
        ReviewLineView(position: 1, movementType: MovementType.laoYin, branch: '未', changed: ReviewChangedLine(earthlyBranch: '丑')),
        ReviewLineView(position: 2, movementType: MovementType.shaoYin, branch: '巳', changed: ReviewChangedLine(earthlyBranch: '亥')),
        ReviewLineView(position: 3, movementType: MovementType.shaoYin, branch: '卯', changed: ReviewChangedLine(earthlyBranch: '酉')),
        ReviewLineView(position: 4, movementType: MovementType.shaoYin, branch: '丑', changed: ReviewChangedLine(earthlyBranch: '丑')),
        ReviewLineView(position: 5, movementType: MovementType.shaoYin, branch: '亥', changed: ReviewChangedLine(earthlyBranch: '亥')),
        ReviewLineView(position: 6, movementType: MovementType.shaoYin, branch: '酉', changed: ReviewChangedLine(earthlyBranch: '酉')),
      ],
    );
    final fan = computeFuFanYinLinks(fanYinState);
    expect(fan, hasLength(1));
    expect(fan.first.label, '内卦反吟');
  });

  test('isXingPair and isHaiPair classify pairs accurately', () {
    expect(isXingPair(DiZhi.zi, DiZhi.mao), isTrue);
    expect(isXingPair(DiZhi.yin, DiZhi.si), isTrue);
    expect(isXingPair(DiZhi.chen, DiZhi.chen), isTrue);
    expect(isXingPair(DiZhi.zi, DiZhi.zi), isFalse);

    expect(isHaiPair(DiZhi.zi, DiZhi.wei), isTrue);
    expect(isHaiPair(DiZhi.mao, DiZhi.chen), isTrue);
    expect(isHaiPair(DiZhi.zi, DiZhi.chou), isFalse);
  });
}
