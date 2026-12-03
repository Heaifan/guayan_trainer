import 'package:flutter/material.dart';

import '../../../domain/wu_xing.dart';
import '../fuyin_fanyin_relations.dart';
import '../hua_jue_relations.dart';
import '../jin_tui_shen.dart';
import '../line_corner_badges.dart';
import '../review_page_state.dart';
import '../sanhe_relations.dart';
import 'review_hexagram_line_row.dart';
import 'board_column_layout.dart';

/// 完整卦盘组件（审卦一屏版总 SVG）。
///
/// 内嵌【主卦】/【变卦】标题 + 六行排盘（上爻在上、初爻在下）+
/// 表尾提示。六亲地支与纳音拆两行，无省略号。
/// 点击某一行回调 [onLineTap]（高亮 + 打开关系焦点弹层）。
class ReviewHexagramResultTable extends StatelessWidget {
  const ReviewHexagramResultTable({
    super.key,
    required this.state,
    this.selectedPosition,
    this.onLineTap,
    this.returnAnchorKeys = const {},
    this.rowKeys = const {},
    this.cornerBadgesByPosition = const {},
    this.showHiddenBadges = false,
    this.isBadgeSelected,
    this.onBadgeTap,
    this.jinTuiLinksByPosition = const {},
    this.selectedJinTuiPosition,
    this.onJinTuiTap,
    this.huaJueLinksByPosition = const {},
    this.selectedHuaJuePosition,
    this.onHuaJueTap,
    this.sanHeLinks = const [],
    this.selectedSanHeElement,
    this.onSanHeTap,
    this.fuFanYinLinks = const [],
    this.selectedFuFanYin,
    this.onFuFanYinTap,
  });

  final ReviewPageState state;
  final int? selectedPosition;
  final ValueChanged<int>? onLineTap;
  final Map<String, GlobalKey> returnAnchorKeys;
  final Map<int, GlobalKey> rowKeys;
  final Map<int, LineRowCornerBadges> cornerBadgesByPosition;
  final bool showHiddenBadges;
  final bool Function(LineCornerBadge badge)? isBadgeSelected;
  final ValueChanged<LineCornerBadge>? onBadgeTap;
  final Map<int, JinTuiLink> jinTuiLinksByPosition;
  final int? selectedJinTuiPosition;
  final ValueChanged<JinTuiLink>? onJinTuiTap;
  final Map<int, HuaJueLink> huaJueLinksByPosition;
  final int? selectedHuaJuePosition;
  final ValueChanged<HuaJueLink>? onHuaJueTap;
  final List<SanHeLink> sanHeLinks;
  final WuXing? selectedSanHeElement;
  final ValueChanged<SanHeLink>? onSanHeTap;
  final List<FuFanYinLink> fuFanYinLinks;
  final FuFanYinLink? selectedFuFanYin;
  final ValueChanged<FuFanYinLink>? onFuFanYinTap;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: const Color(0xFFFFFFFF),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFDCE5E1)),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _HeaderZone(state: state),
          if (sanHeLinks.isNotEmpty || fuFanYinLinks.isNotEmpty)
            _SanHeStrip(
              sanHeLinks: sanHeLinks,
              selectedSanHeElement: selectedSanHeElement,
              onSanHeTap: onSanHeTap,
              fuFanYinLinks: fuFanYinLinks,
              selectedFuFanYin: selectedFuFanYin,
              onFuFanYinTap: onFuFanYinTap,
            ),
          const _ColumnHeaderZone(),
          for (var i = 0; i < state.displayLines.length; i++) ...[
            ReviewHexagramLineRow(
              line: state.displayLines[i],
              selected: selectedPosition == state.displayLines[i].position,
              onTap: onLineTap == null
                  ? null
                  : () => onLineTap!(state.displayLines[i].position),
              mainYaoAnchorKey:
                  returnAnchorKeys['yao:original:${state.displayLines[i].position}'],
              changedYaoAnchorKey:
                  returnAnchorKeys['yao:changed:${state.displayLines[i].position}'],
              rowKey: rowKeys[state.displayLines[i].position],
              cornerBadges:
                  cornerBadgesByPosition[state.displayLines[i].position] ??
                  const LineRowCornerBadges(),
              showHiddenBadges: showHiddenBadges,
              isBadgeSelected: isBadgeSelected,
              onBadgeTap: onBadgeTap,
              jinTuiLink: jinTuiLinksByPosition[state.displayLines[i].position],
              jinTuiSelected:
                  selectedJinTuiPosition == state.displayLines[i].position,
              onJinTuiTap: onJinTuiTap,
              huaJueLink: huaJueLinksByPosition[state.displayLines[i].position],
              huaJueSelected:
                  selectedHuaJuePosition == state.displayLines[i].position,
              onHuaJueTap: onHuaJueTap,
            ),
            if (i < state.displayLines.length - 1)
              Container(
                height: 1,
                margin: const EdgeInsets.symmetric(horizontal: 10),
                color: const Color(0xFFE5ECE8),
              ),
          ],
          const SizedBox(height: 4), // Bottom padding
        ],
      ),
    );
  }
}

class _HeaderZone extends StatelessWidget {
  const _HeaderZone({required this.state});

  final ReviewPageState state;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 54,
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: Color(0xFFE5ECE8))),
      ),
      child: Row(
        children: [
          Expanded(
            child: _HexTitle(
              label: '【主卦】',
              name: state.originalHexagramLabel ?? '—',
            ),
          ),
          Expanded(
            child: state.lines.any((l) => l.movementType.isMoving)
                ? _HexTitle(
                    label: '【变卦】',
                    name: state.changedHexagramLabel ?? '—',
                  )
                : const SizedBox.shrink(),
          ),
        ],
      ),
    );
  }
}

class _HexTitle extends StatelessWidget {
  const _HexTitle({required this.label, required this.name});

  final String label;
  final String name;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w700,
            color: Color(0xFF243744),
            height: 1.2,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          name,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w700,
            color: Color(0xFF9A7B45),
            height: 1.2,
          ),
        ),
      ],
    );
  }
}

class _SanHeStrip extends StatelessWidget {
  const _SanHeStrip({
    required this.sanHeLinks,
    this.selectedSanHeElement,
    this.onSanHeTap,
    this.fuFanYinLinks = const [],
    this.selectedFuFanYin,
    this.onFuFanYinTap,
  });

  final List<SanHeLink> sanHeLinks;
  final WuXing? selectedSanHeElement;
  final ValueChanged<SanHeLink>? onSanHeTap;
  final List<FuFanYinLink> fuFanYinLinks;
  final FuFanYinLink? selectedFuFanYin;
  final ValueChanged<FuFanYinLink>? onFuFanYinTap;

  static ({Color softBg, Color border, Color text, Color solidBg}) _palette(
    WuXing element,
  ) => switch (element) {
    WuXing.mu => (
      softBg: const Color(0xFFECFDF5),
      border: const Color(0xFF16A34A),
      text: const Color(0xFF15803D),
      solidBg: const Color(0xFF16A34A),
    ),
    WuXing.shui => (
      softBg: const Color(0xFFE0F2FE),
      border: const Color(0xFF0284C7),
      text: const Color(0xFF0369A1),
      solidBg: const Color(0xFF0284C7),
    ),
    WuXing.huo => (
      softBg: const Color(0xFFFEF2F2),
      border: const Color(0xFFDC2626),
      text: const Color(0xFFDC2626),
      solidBg: const Color(0xFFDC2626),
    ),
    WuXing.jin => (
      softBg: const Color(0xFFFFFBEB),
      border: const Color(0xFFD97706),
      text: const Color(0xFFB45309),
      solidBg: const Color(0xFFD97706),
    ),
    WuXing.tu => (
      softBg: const Color(0xFFFFFBEB),
      border: const Color(0xFFB45309),
      text: const Color(0xFF92400E),
      solidBg: const Color(0xFFB45309),
    ),
  };

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(10, 4, 10, 1),
      alignment: Alignment.centerLeft,
      child: Wrap(
        spacing: 6,
        runSpacing: 4,
        children: [
          for (final link in sanHeLinks)
            Builder(
              builder: (_) {
                final p = _palette(link.element);
                final selected = selectedSanHeElement == link.element;
                return GestureDetector(
                  key: Key('sanhe_pill_${link.element.name}'),
                  behavior: HitTestBehavior.opaque,
                  onTap: onSanHeTap == null ? null : () => onSanHeTap!(link),
                  child: Container(
                    height: 17,
                    padding: const EdgeInsets.symmetric(horizontal: 7),
                    decoration: BoxDecoration(
                      color: selected ? p.solidBg : p.softBg,
                      borderRadius: BorderRadius.circular(8.5),
                      border: Border.all(
                        color: p.border,
                        width: selected ? 1.2 : 0.85,
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          link.detailLabel,
                          maxLines: 1,
                          style: TextStyle(
                            fontSize: 9,
                            fontWeight: FontWeight.w700,
                            color: selected ? Colors.white : p.text,
                            height: 1.0,
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          for (final yin in fuFanYinLinks)
            Builder(
              builder: (_) {
                final selected =
                    selectedFuFanYin?.kind == yin.kind &&
                    selectedFuFanYin?.scope == yin.scope;
                final color = yin.isFuYin
                    ? const Color(0xFF0F766E)
                    : const Color(0xFF9333EA);
                final softBg = yin.isFuYin
                    ? const Color(0xFFF0FDFA)
                    : const Color(0xFFFAF5FF);
                return GestureDetector(
                  key: Key('fufanyin_pill_${yin.kind.name}_${yin.scope.name}'),
                  behavior: HitTestBehavior.opaque,
                  onTap: onFuFanYinTap == null
                      ? null
                      : () => onFuFanYinTap!(yin),
                  child: Container(
                    height: 17,
                    padding: const EdgeInsets.symmetric(horizontal: 7),
                    decoration: BoxDecoration(
                      color: selected ? color : softBg,
                      borderRadius: BorderRadius.circular(8.5),
                      border: Border.all(
                        color: color,
                        width: selected ? 1.2 : 0.85,
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          yin.label,
                          maxLines: 1,
                          style: TextStyle(
                            fontSize: 9,
                            fontWeight: FontWeight.w700,
                            color: selected ? Colors.white : color,
                            height: 1.0,
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
        ],
      ),
    );
  }
}

class _ColumnHeaderZone extends StatelessWidget {
  const _ColumnHeaderZone();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      height: 24,
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: FittedBox(
        fit: BoxFit.contain,
        alignment: Alignment.centerLeft,
        child: SizedBox(
          width: BoardColumnLayout.width,
          height: 18,
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              const _HeaderSlot(
                key: ValueKey('header_six_spirit'),
                left: BoardColumnLayout.sixSpiritLeft,
                width: BoardColumnLayout.sixSpiritWidth,
                label: '六神',
              ),
              const _HeaderSlot(
                key: ValueKey('header_primary_hidden'),
                left: BoardColumnLayout.primaryHiddenLeft,
                width: BoardColumnLayout.primaryHiddenWidth,
                label: '主伏',
              ),
              const _HeaderSlot(
                key: ValueKey('header_opposite_hidden'),
                left: BoardColumnLayout.oppositeHiddenLeft,
                width: BoardColumnLayout.oppositeHiddenWidth,
                label: '旁伏',
              ),
              const _HeaderSlot(
                key: ValueKey('header_main_text'),
                left: BoardColumnLayout.mainTextLeft,
                width: BoardColumnLayout.mainTextWidth,
                label: '主卦',
              ),
              const _HeaderSlot(
                key: ValueKey('header_yao_band'),
                left: BoardColumnLayout.centralHeaderLeft,
                width: BoardColumnLayout.centralHeaderWidth,
                label: '爻',
              ),
              const _HeaderSlot(
                key: ValueKey('header_changed_text'),
                left: BoardColumnLayout.changedTextLeft,
                width: BoardColumnLayout.changedTextWidth,
                label: '变卦',
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ColText extends StatelessWidget {
  const _ColText(this.text);
  final String text;

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: const TextStyle(
        fontSize: 9,
        color: Color(0xFF7C8D94),
        height: 1.0,
      ),
    );
  }
}

class _HeaderSlot extends StatelessWidget {
  const _HeaderSlot({
    super.key,
    required this.left,
    required this.width,
    required this.label,
  });

  final double left;
  final double width;
  final String label;

  @override
  Widget build(BuildContext context) => Positioned(
    left: left,
    width: width,
    top: 0,
    bottom: 0,
    child: Center(child: _ColText(label)),
  );
}
