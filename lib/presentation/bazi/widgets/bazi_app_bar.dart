import 'package:flutter/material.dart';

import '../../casting/casting_tokens.dart';

/// 八字工作台顶栏（复用 XYUI 54dp 白底顶栏）。
class BaziAppBar extends StatelessWidget {
  const BaziAppBar({
    super.key,
    required this.subtitle,
    this.modeSwitch,
  });

  final String subtitle;
  final Widget? modeSwitch;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 54,
      padding: const EdgeInsets.symmetric(horizontal: 18),
      decoration: const BoxDecoration(
        color: CastingTokens.surface,
        border: Border(bottom: BorderSide(color: CastingTokens.divider)),
      ),
      child: Row(
        children: [
          const Text(
            '卦眼',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w700,
              color: CastingTokens.textPrimary,
              height: 1.2,
            ),
          ),
          const SizedBox(width: 8),
          Text(
            subtitle,
            style: const TextStyle(
              fontSize: 11,
              color: CastingTokens.textSecondary,
              height: 1.4,
            ),
          ),
          const Spacer(),
          ?modeSwitch,
        ],
      ),
    );
  }
}
