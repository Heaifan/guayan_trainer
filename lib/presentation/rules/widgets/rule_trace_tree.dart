import 'package:flutter/material.dart';

import '../../../domain/rules/engine/rule_trace.dart';
import '../../casting/casting_tokens.dart';
import 'rule_ui_components.dart';

class RuleTraceTree extends StatelessWidget {
  const RuleTraceTree({super.key, required this.trace, this.depth = 0});
  final RuleTrace trace;
  final int depth;

  Color get _color => switch (trace.status) {
        RuleTraceStatus.matched ||
        RuleTraceStatus.success => CastingTokens.accent,
        RuleTraceStatus.skipped => CastingTokens.textMuted,
        RuleTraceStatus.error ||
        RuleTraceStatus.failed => CastingTokens.relationRed,
        RuleTraceStatus.notMatched => CastingTokens.guaNameGold,
      };

  Color get _bgColor => switch (trace.status) {
        RuleTraceStatus.matched ||
        RuleTraceStatus.success => CastingTokens.completeSurface,
        RuleTraceStatus.skipped => CastingTokens.lockedSurface,
        RuleTraceStatus.error ||
        RuleTraceStatus.failed => CastingTokens.relationRedSurface,
        RuleTraceStatus.notMatched => const Color(0xFFFDF8EE),
      };

  @override
  Widget build(BuildContext context) {
    final isOk = trace.status == RuleTraceStatus.matched ||
        trace.status == RuleTraceStatus.success;
    return Padding(
      padding: EdgeInsets.only(left: depth * 16.0, top: 5, bottom: 5),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                width: 18,
                height: 18,
                decoration: BoxDecoration(
                  color: _bgColor,
                  shape: BoxShape.circle,
                  border: Border.all(color: _color.withValues(alpha: 0.45)),
                ),
                child: Icon(
                  isOk
                      ? Icons.check_rounded
                      : (trace.status == RuleTraceStatus.error ||
                              trace.status == RuleTraceStatus.failed
                          ? Icons.close_rounded
                          : Icons.circle),
                  size: isOk ? 12 : 7,
                  color: _color,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  trace.label,
                  style: TextStyle(
                    fontSize: depth == 0 ? 13.5 : 12.5,
                    fontWeight: depth == 0 ? FontWeight.w700 : FontWeight.w600,
                    color: CastingTokens.textPrimary,
                  ),
                ),
              ),
              RuleSemanticPill(
                label: _statusLabel(trace.status),
                textColor: _color,
                backgroundColor: _bgColor,
                fontSize: 10,
              ),
            ],
          ),
          if (trace.expected != null)
            Container(
              margin: const EdgeInsets.only(left: 26, top: 5),
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: CastingTokens.surfaceSoft,
                borderRadius: BorderRadius.circular(6),
                border: Border.all(color: CastingTokens.divider),
              ),
              child: Text(
                '期望：${trace.expected}    实际：${trace.actual ?? '未知'}',
                style: const TextStyle(
                  fontSize: 11,
                  color: CastingTokens.textSecondary,
                ),
              ),
            ),
          if (trace.reason != null)
            Container(
              margin: const EdgeInsets.only(left: 26, top: 5),
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: _bgColor,
                borderRadius: BorderRadius.circular(6),
              ),
              child: Text(
                _reasonLabel(trace.reason!),
                style: TextStyle(fontSize: 11, color: _color),
              ),
            ),
          for (final child in trace.children)
            RuleTraceTree(trace: child, depth: depth + 1),
        ],
      ),
    );
  }

  String _statusLabel(RuleTraceStatus status) => switch (status) {
        RuleTraceStatus.matched => '已命中',
        RuleTraceStatus.notMatched => '未命中',
        RuleTraceStatus.skipped => '跳过',
        RuleTraceStatus.error => '错误',
        RuleTraceStatus.success => '成功',
        RuleTraceStatus.failed => '失败',
      };

  String _reasonLabel(String reason) => switch (reason) {
        'NO_MATCH' => '未找到对象',
        _ => reason,
      };
}
