import 'package:flutter/material.dart';

import '../../casting/casting_tokens.dart';

/// 规则库统一顶部栏（对齐审卦页 ReviewAppBar：54dp 白底 + 底分割线 + 居中主副标题）。
class RuleAppBar extends StatelessWidget implements PreferredSizeWidget {
  const RuleAppBar({
    super.key,
    required this.title,
    this.subtitle,
    this.actions,
    this.showBack = true,
  });

  final String title;
  final String? subtitle;
  final List<Widget>? actions;
  final bool showBack;

  @override
  Size get preferredSize => const Size.fromHeight(54);

  @override
  Widget build(BuildContext context) {
    return AppBar(
      toolbarHeight: 54,
      backgroundColor: CastingTokens.surface,
      foregroundColor: CastingTokens.textPrimary,
      elevation: 0,
      scrolledUnderElevation: 0,
      surfaceTintColor: Colors.transparent,
      centerTitle: true,
      automaticallyImplyLeading: false,
      shape: const Border(bottom: BorderSide(color: CastingTokens.divider)),
      leading: showBack ? const _RuleBackButton() : null,
      title: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            title,
            style: const TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w700,
              color: CastingTokens.textPrimary,
              height: 1.15,
            ),
          ),
          if (subtitle != null && subtitle!.isNotEmpty) ...[
            const SizedBox(height: 1),
            Text(
              subtitle!,
              style: const TextStyle(
                fontSize: 9.5,
                fontWeight: FontWeight.w400,
                color: CastingTokens.textMuted,
                height: 1.2,
              ),
            ),
          ],
        ],
      ),
      actions: actions,
    );
  }
}

class _RuleBackButton extends StatelessWidget {
  const _RuleBackButton();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Tooltip(
        message: MaterialLocalizations.of(context).backButtonTooltip,
        child: SizedBox(
          width: 36,
          height: 36,
          child: InkWell(
            borderRadius: BorderRadius.circular(18),
            onTap: () {
              if (Navigator.of(context).canPop()) Navigator.of(context).pop();
            },
            child: const CustomPaint(
              size: Size(20, 20),
              painter: _RuleBackChevronPainter(),
            ),
          ),
        ),
      ),
    );
  }
}

class _RuleBackChevronPainter extends CustomPainter {
  const _RuleBackChevronPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = CastingTokens.textBody
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.2
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    final path = Path()
      ..moveTo(size.width * 0.68, size.height * 0.25)
      ..lineTo(size.width * 0.34, size.height * 0.5)
      ..lineTo(size.width * 0.68, size.height * 0.75);
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(_RuleBackChevronPainter oldDelegate) => false;
}
