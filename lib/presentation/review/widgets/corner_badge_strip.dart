import 'package:flutter/material.dart';

import '../line_corner_badges.dart';

/// 槽位左上角微胶囊角标条（最多显示 [maxVisible] 枚，超出以 `+N` 折叠）。
class CornerBadgeStrip extends StatelessWidget {
  const CornerBadgeStrip({
    super.key,
    required this.badges,
    this.maxVisible = 2,
    this.isSelected,
    this.onBadgeTap,
  });

  final List<LineCornerBadge> badges;
  final int maxVisible;
  final bool Function(LineCornerBadge badge)? isSelected;
  final ValueChanged<LineCornerBadge>? onBadgeTap;

  @override
  Widget build(BuildContext context) {
    if (badges.isEmpty) return const SizedBox.shrink();
    final visible = badges.take(maxVisible).toList(growable: false);
    final overflow = badges.length - visible.length;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var i = 0; i < visible.length; i++) ...[
          if (i > 0) const SizedBox(width: 2),
          _MiniBadgePill(
            badge: visible[i],
            selected: isSelected?.call(visible[i]) ?? false,
            onTap: onBadgeTap == null ? null : () => onBadgeTap!(visible[i]),
          ),
        ],
        if (overflow > 0) ...[
          const SizedBox(width: 2),
          Container(
            height: 10.5,
            padding: const EdgeInsets.symmetric(horizontal: 2.5),
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: const Color(0xFFF1F5F9),
              borderRadius: BorderRadius.circular(5.25),
              border: Border.all(color: const Color(0xFFCBD5E1), width: 0.6),
            ),
            child: Text(
              '+$overflow',
              style: const TextStyle(
                fontSize: 6.5,
                fontWeight: FontWeight.w700,
                color: Color(0xFF475569),
                height: 1.0,
              ),
            ),
          ),
        ],
      ],
    );
  }
}

class _MiniBadgePill extends StatelessWidget {
  const _MiniBadgePill({
    required this.badge,
    required this.selected,
    this.onTap,
  });

  final LineCornerBadge badge;
  final bool selected;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final solid = badge.solid || selected;
    final palette = _palette(badge.tone);
    final pill = Container(
      height: 10.5,
      padding: const EdgeInsets.symmetric(horizontal: 3.0),
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: solid ? palette.solidBg : palette.softBg,
        borderRadius: BorderRadius.circular(5.25),
        border: Border.all(
          color: solid ? palette.solidBg : palette.border,
          width: selected ? 1.0 : 0.65,
        ),
      ),
      child: Text(
        badge.label,
        maxLines: 1,
        style: TextStyle(
          fontSize: 6.8,
          fontWeight: FontWeight.w700,
          color: solid ? Colors.white : palette.text,
          height: 1.0,
        ),
      ),
    );
    if (onTap == null) return pill;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: pill,
    );
  }

  static ({Color softBg, Color border, Color text, Color solidBg}) _palette(
    CornerBadgeTone tone,
  ) => switch (tone) {
    CornerBadgeTone.positive => (
      softBg: const Color(0xFFECFDF5),
      border: const Color(0xFF86EFAC),
      text: const Color(0xFF15803D),
      solidBg: const Color(0xFF16A34A),
    ),
    CornerBadgeTone.negative => (
      softBg: const Color(0xFFFEF2F2),
      border: const Color(0xFFFCA5A5),
      text: const Color(0xFFDC2626),
      solidBg: const Color(0xFFDC2626),
    ),
    CornerBadgeTone.info => (
      softBg: const Color(0xFFEFF6FF),
      border: const Color(0xFF93C5FD),
      text: const Color(0xFF1D4ED8),
      solidBg: const Color(0xFF2563EB),
    ),
    CornerBadgeTone.highlight => (
      softBg: const Color(0xFFFFFBEB),
      border: const Color(0xFFFCD34D),
      text: const Color(0xFFB45309),
      solidBg: const Color(0xFFD97706),
    ),
  };
}
