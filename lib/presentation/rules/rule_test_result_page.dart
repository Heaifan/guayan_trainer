import 'package:flutter/material.dart';

import '../../domain/casting/casting_engine.dart';
import '../../domain/hexagram_case.dart';
import '../../domain/rules/core/rule_definition.dart';
import '../../domain/rules/engine/rule_test_runner.dart';
import '../../domain/rules/engine/rule_trace.dart';
import '../../domain/rules/facts/fact_snapshot.dart';
import '../casting/casting_tokens.dart';
import 'widgets/rule_app_bar.dart';
import 'widgets/rule_trace_tree.dart';
import 'widgets/rule_ui_components.dart';

class RuleTestResultPage extends StatelessWidget {
  const RuleTestResultPage({
    super.key,
    required this.rule,
    required this.snapshot,
    required this.testCase,
  });

  final RuleDefinition rule;
  final FactSnapshot snapshot;
  final HexagramCase testCase;

  @override
  Widget build(BuildContext context) {
    final run = const RuleTestRunner().run(rule, snapshot);
    final hexName = _hexagramName(testCase);
    final caseTitle = testCase.question.isEmpty ? '当前卦例' : testCase.question;
    final caseTime = testCase.createdAt.toLocal().toString().split('.').first;
    final anyMatched = run.traces.any(
      (t) =>
          t.status == RuleTraceStatus.matched ||
          t.status == RuleTraceStatus.success,
    );

    return Scaffold(
      backgroundColor: CastingTokens.page,
      appBar: RuleAppBar(
        title: '测试：${rule.title}',
        subtitle: '${rule.title} · 沙盒验证',
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(14, 12, 14, 24),
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
            decoration: BoxDecoration(
              color: CastingTokens.surfaceActive,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: const Color(0xFFCBE0D5)),
            ),
            child: Row(
              children: [
                Container(
                  width: 7,
                  height: 7,
                  decoration: const BoxDecoration(
                    color: CastingTokens.pillarTeal,
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: 8),
                const Expanded(
                  child: Text(
                    '测试规则（不会修改正式卦例或 RuleRun）',
                    style: TextStyle(
                      fontSize: 11.5,
                      color: CastingTokens.textBody,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          RuleLedgerCardShell(
            stripeColor: anyMatched
                ? CastingTokens.accent
                : CastingTokens.guaNameGold,
            borderColor: anyMatched
                ? CastingTokens.completeBorder
                : CastingTokens.border,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(12, 11, 12, 11),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      RuleSemanticPill(
                        label: run.traces.isEmpty
                            ? '未参与'
                            : (anyMatched ? '✓ 规则已命中' : '未命中'),
                        textColor: anyMatched
                            ? CastingTokens.accent
                            : CastingTokens.guaNameGold,
                        backgroundColor: anyMatched
                            ? CastingTokens.accentSurface
                            : const Color(0xFFFDF8EE),
                        borderColor: anyMatched
                            ? CastingTokens.accentBorder
                            : const Color(0xFFD9C196),
                        fontSize: 11,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          rule.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 14.5,
                            fontWeight: FontWeight.w700,
                            color: CastingTokens.textPrimary,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    '测试卦例：$caseTitle · $hexName · $caseTime',
                    style: const TextStyle(
                      fontSize: 11.5,
                      color: CastingTokens.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 6),
          RuleSectionHeader(
            title: '执行追踪树（RuleTrace）',
            trailing: '${run.traces.length} 个根节点',
          ),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: CastingTokens.surface,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: CastingTokens.border),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (run.traces.isEmpty)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 16),
                    child: Center(
                      child: Text(
                        '规则未参与执行',
                        style: TextStyle(color: CastingTokens.textSecondary),
                      ),
                    ),
                  )
                else
                  for (final trace in run.traces) RuleTraceTree(trace: trace),
                const SizedBox(height: 8),
                const Divider(height: 1, color: CastingTokens.divider),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 14,
                  runSpacing: 6,
                  children: const [
                    _LegendDot(color: CastingTokens.accent, label: '已命中/成功'),
                    _LegendDot(
                      color: CastingTokens.guaNameGold,
                      label: '未命中',
                    ),
                    _LegendDot(color: CastingTokens.textMuted, label: '跳过'),
                    _LegendDot(
                      color: CastingTokens.relationRed,
                      label: '错误/失败',
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
      bottomNavigationBar: RuleBottomActionBar(
        primaryLabel: '返回修改规则',
        onPrimary: () => Navigator.of(context).pop(),
      ),
    );
  }

  String _hexagramName(HexagramCase value) => CastingEngine.cast([
        for (final line in value.lines) line.movementType,
      ]).original.name;
}

class _LegendDot extends StatelessWidget {
  const _LegendDot({required this.color, required this.label});

  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 6,
          height: 6,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 4),
        Text(
          label,
          style: const TextStyle(
            fontSize: 10,
            color: CastingTokens.textSecondary,
          ),
        ),
      ],
    );
  }
}
