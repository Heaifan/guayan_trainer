import 'package:flutter_test/flutter_test.dart';
import 'package:guayan_trainer/domain/casting/bagua.dart';
import 'package:guayan_trainer/domain/casting/double_fucang.dart';
import 'package:guayan_trainer/domain/casting/six_relative.dart';
import 'package:guayan_trainer/domain/di_zhi.dart';
import 'package:guayan_trainer/domain/line_state.dart';
import 'package:guayan_trainer/domain/tian_gan.dart';
import 'package:guayan_trainer/domain/wu_xing.dart';
import 'package:guayan_trainer/presentation/review/hidden_deity_badges.dart';
import 'package:guayan_trainer/presentation/review/line_corner_badges.dart';
import 'package:guayan_trainer/presentation/review/month_day_special_relations.dart';
import 'package:guayan_trainer/presentation/review/review_page_state.dart';
import 'package:guayan_trainer/presentation/review/tomb_relations.dart';

HiddenPalaceLine _hidden({
  required int lineIndex,
  required DiZhi branch,
  required WuXing element,
}) => HiddenPalaceLine(
  lineIndex: lineIndex,
  role: HiddenPalaceRole.primary,
  palace: Bagua.kan,
  sourceHexagramId: 'kan',
  relative: SixRelative.guanGui,
  stem: TianGan.wu,
  branch: branch,
  element: element,
);

void main() {
  test('computes 飞生/飞克/伏生/伏克 and emergence solid flag', () {
    // 飞水生伏木，未出伏 -> 浅底 飞生
    final feiSheng = computeHiddenSlotBadge(
      position: 1,
      isPrimary: true,
      hidden: _hidden(lineIndex: 1, branch: DiZhi.yin, element: WuXing.mu),
      flyingZhi: DiZhi.zi,
      flyingVoid: false,
      monthZhi: DiZhi.chen,
      dayZhi: DiZhi.si,
    );
    expect(feiSheng.emerged, isFalse);
    expect(feiSheng.badge?.label, '飞生');
    expect(feiSheng.badge?.solid, isFalse);
    expect(feiSheng.badge?.hiddenLink?.isSheng, isTrue);
    expect(feiSheng.badge?.hiddenLink?.fromHiddenToFlying, isFalse);

    // 伏水克飞火，值月亥水出伏 -> 实心 伏克（方向：伏 -> 飞）
    final fuKeEmerged = computeHiddenSlotBadge(
      position: 3,
      isPrimary: false,
      hidden: _hidden(lineIndex: 3, branch: DiZhi.hai, element: WuXing.shui),
      flyingZhi: DiZhi.wu,
      flyingVoid: false,
      monthZhi: DiZhi.hai,
      dayZhi: DiZhi.xu,
    );
    expect(fuKeEmerged.emerged, isTrue);
    expect(fuKeEmerged.badge?.label, '伏克');
    expect(fuKeEmerged.badge?.solid, isTrue);
    expect(fuKeEmerged.badge?.hiddenLink?.isKe, isTrue);
    expect(fuKeEmerged.badge?.hiddenLink?.fromHiddenToFlying, isTrue);
    expect(fuKeEmerged.badge?.hiddenLink?.triggerIsMonth, isTrue);

    // 飞伏比和 + 飞神旬空 -> 实心 出伏
    final sameEmerged = computeHiddenSlotBadge(
      position: 1,
      isPrimary: true,
      hidden: _hidden(lineIndex: 1, branch: DiZhi.yin, element: WuXing.mu),
      flyingZhi: DiZhi.yin,
      flyingVoid: true,
      monthZhi: DiZhi.hai,
      dayZhi: DiZhi.xu,
    );
    expect(sameEmerged.emerged, isTrue);
    expect(sameEmerged.badge?.label, '出伏');
    expect(sameEmerged.badge?.solid, isTrue);

    // 负例：飞伏比和且未出伏 -> 无角标
    final sameHidden = computeHiddenSlotBadge(
      position: 4,
      isPrimary: true,
      hidden: _hidden(lineIndex: 4, branch: DiZhi.shen, element: WuXing.jin),
      flyingZhi: DiZhi.shen,
      flyingVoid: false,
      monthZhi: DiZhi.hai,
      dayZhi: DiZhi.xu,
    );
    expect(sameHidden.emerged, isFalse);
    expect(sameHidden.badge, isNull);
  });

  test('aggregates month/day and tomb badges onto main and changed slots', () {
    final state = ReviewPageState(
      question: '测试',
      monthPillar: '己亥',
      dayPillar: '庚戌',
      focusedRelations: const [],
      allRelations: const [],
      lines: [
        ReviewLineView(
          position: 1,
          movementType: MovementType.shaoYang,
          branch: '寅',
          isVoid: true,
          primaryHidden: _hidden(
            lineIndex: 1,
            branch: DiZhi.yin,
            element: WuXing.mu,
          ),
        ),
        ReviewLineView(
          position: 2,
          movementType: MovementType.laoYang,
          branch: '辰',
          changed: const ReviewChangedLine(
            earthlyBranch: '巳',
            movementType: MovementType.shaoYin,
          ),
        ),
        const ReviewLineView(
          position: 6,
          movementType: MovementType.shaoYin,
          branch: '子',
        ),
      ],
    );

    final specials = computeMonthDaySpecials(state);
    final tombs = computeTombLinks(state);
    final badges = computeBoardCornerBadges(
      state: state,
      monthDayLinks: specials.links,
      tombLinks: tombs,
    );

    // 二爻主卦辰土：庚戌日冲动爻 -> 日破
    expect(badges[2]!.mainBadges.map((b) => b.label), contains('日破'));
    // 二爻变卦巳火：己亥月冲 -> 月破
    expect(badges[2]!.changedBadges.map((b) => b.label), contains('月破'));
    // 上爻静爻子水入动爻辰库，库逢日冲 -> 出库
    expect(badges[6]!.mainBadges.map((b) => b.label), contains('出库'));
    // 初爻飞空 -> 主伏出伏
    expect(badges[1]!.primaryHidden.emerged, isTrue);
    expect(badges[1]!.primaryHidden.badge?.label, '出伏');
  });
}
