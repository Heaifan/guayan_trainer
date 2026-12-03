import '../../domain/casting/double_fucang.dart';
import '../../domain/di_zhi.dart';
import '../../domain/wu_xing.dart';
import 'line_corner_badges.dart';

enum HiddenLinkKind { feiSheng, feiKe, fuSheng, fuKe, emergedOnly }

class HiddenRelationLink {
  const HiddenRelationLink({
    required this.position,
    required this.isPrimary,
    required this.kind,
    required this.relationLabel,
    required this.emerged,
    this.triggerIsMonth = false,
    this.triggerIsDay = false,
    this.triggerToFlying = false,
    this.triggerLabel,
  });

  final int position;
  final bool isPrimary;
  final HiddenLinkKind kind;
  final String relationLabel;
  final bool emerged;
  final bool triggerIsMonth;
  final bool triggerIsDay;
  final bool triggerToFlying;
  final String? triggerLabel;

  bool get isSheng =>
      kind == HiddenLinkKind.feiSheng || kind == HiddenLinkKind.fuSheng;
  bool get isKe =>
      kind == HiddenLinkKind.feiKe || kind == HiddenLinkKind.fuKe;
  bool get fromHiddenToFlying =>
      kind == HiddenLinkKind.fuSheng || kind == HiddenLinkKind.fuKe;
}

HiddenSlotBadge computeHiddenSlotBadge({
  required int position,
  required bool isPrimary,
  required HiddenPalaceLine? hidden,
  required DiZhi? flyingZhi,
  required bool flyingVoid,
  required DiZhi? monthZhi,
  required DiZhi? dayZhi,
}) {
  if (hidden == null || flyingZhi == null) {
    return const HiddenSlotBadge(emerged: false);
  }
  final trigger = _emergenceTrigger(
    hiddenZhi: hidden.branch,
    flyingZhi: flyingZhi,
    flyingVoid: flyingVoid,
    monthZhi: monthZhi,
    dayZhi: dayZhi,
  );
  final emerged = trigger != null;
  final rel = hidden.element.relationTo(flyingZhi.wuXing);

  HiddenRelationLink buildLink(HiddenLinkKind kind, String relLabel) =>
      HiddenRelationLink(
        position: position,
        isPrimary: isPrimary,
        kind: kind,
        relationLabel: relLabel,
        emerged: emerged,
        triggerIsMonth: trigger?.isMonth ?? false,
        triggerIsDay: trigger?.isDay ?? false,
        triggerToFlying: trigger?.toFlying ?? false,
        triggerLabel: trigger?.label,
      );

  final badge = switch (rel) {
    WuXingRelation.iGenerate => LineCornerBadge(
      label: '飞生',
      tone: CornerBadgeTone.positive,
      solid: emerged,
      hiddenLink: buildLink(HiddenLinkKind.feiSheng, '飞生伏'),
    ),
    WuXingRelation.iControl => LineCornerBadge(
      label: '飞克',
      tone: CornerBadgeTone.negative,
      solid: emerged,
      hiddenLink: buildLink(HiddenLinkKind.feiKe, '飞克伏'),
    ),
    WuXingRelation.generatesMe => LineCornerBadge(
      label: '伏生',
      tone: CornerBadgeTone.positive,
      solid: emerged,
      hiddenLink: buildLink(HiddenLinkKind.fuSheng, '伏生飞'),
    ),
    WuXingRelation.controlsMe => LineCornerBadge(
      label: '伏克',
      tone: CornerBadgeTone.negative,
      solid: emerged,
      hiddenLink: buildLink(HiddenLinkKind.fuKe, '伏克飞'),
    ),
    WuXingRelation.same =>
      emerged
          ? LineCornerBadge(
              label: '出伏',
              tone: CornerBadgeTone.highlight,
              solid: true,
              hiddenLink: buildLink(
                HiddenLinkKind.emergedOnly,
                trigger.label,
              ),
            )
          : null,
  };
  return HiddenSlotBadge(emerged: emerged, badge: badge);
}

({bool isMonth, bool isDay, bool toFlying, String label})? _emergenceTrigger({
  required DiZhi hiddenZhi,
  required DiZhi flyingZhi,
  required bool flyingVoid,
  required DiZhi? monthZhi,
  required DiZhi? dayZhi,
}) {
  if (dayZhi != null) {
    if (hiddenZhi == dayZhi) {
      return (isMonth: false, isDay: true, toFlying: false, label: '临日出伏');
    }
    if (hiddenZhi == dayZhi.chong) {
      return (isMonth: false, isDay: true, toFlying: false, label: '日冲出伏');
    }
    if (flyingZhi == dayZhi.chong) {
      return (isMonth: false, isDay: true, toFlying: true, label: '日冲飞神出伏');
    }
  }
  if (monthZhi != null) {
    if (hiddenZhi == monthZhi) {
      return (isMonth: true, isDay: false, toFlying: false, label: '值月出伏');
    }
    if (hiddenZhi == monthZhi.chong) {
      return (isMonth: true, isDay: false, toFlying: false, label: '月冲出伏');
    }
    if (flyingZhi == monthZhi.chong) {
      return (isMonth: true, isDay: false, toFlying: true, label: '月破飞神出伏');
    }
  }
  if (flyingVoid) {
    return (isMonth: false, isDay: false, toFlying: true, label: '飞空出伏');
  }
  return null;
}
