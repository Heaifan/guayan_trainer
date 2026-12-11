import 'package:flutter/material.dart';

import '../../../domain/rules/engine/rule_trace.dart';
import '../review_page_state.dart';

class ReviewRuleRunsCard extends StatelessWidget {
  const ReviewRuleRunsCard({super.key, required this.state, this.onOpen});

  final ReviewPageState state;
  final ValueChanged<RuleTrace>? onOpen;

  @override
  Widget build(BuildContext context) {
    final entries = <(String ruleId, RuleTrace trace)>[
      for (final run in state.ruleRuns)
        for (final trace in run.traces)
          if (trace.kind == RuleTraceKind.rule)
            (run.ruleContext.refs.firstOrNull?.ruleId ?? run.id, trace),
    ]..sort((a, b) {
        final am = a.$2.status == RuleTraceStatus.matched ? 0 : 1;
        final bm = b.$2.status == RuleTraceStatus.matched ? 0 : 1;
        return am.compareTo(bm);
      });
    final matched =
        entries.where((e) => e.$2.status == RuleTraceStatus.matched).length;
    final grouped = <String, List<RuleTrace>>{};
    for (final (ruleId, trace) in entries) {
      grouped.putIfAbsent(_groupName(ruleId, trace.label), () => []).add(trace);
    }

    return Card(
      key: const Key('review_rule_runs_card'),
      child: ExpansionTile(
        title: Text('规则运行    $matched / ${entries.length}'),
        children: [
          if (entries.isEmpty)
            const ListTile(title: Text('暂无规则运行记录'))
          else if (grouped.length == 1)
            for (final trace in entries.map((e) => e.$2)) _traceTile(trace)
          else
            for (final entry in grouped.entries) _groupTile(entry.key, entry.value),
        ],
      ),
    );
  }

  Widget _groupTile(String title, List<RuleTrace> traces) {
    final hitCount =
        traces.where((t) => t.status == RuleTraceStatus.matched).length;
    return ExpansionTile(
      dense: true,
      initiallyExpanded: hitCount > 0,
      title: Text(
        '$title  ($hitCount / ${traces.length})',
        style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
      ),
      children: [for (final trace in traces) _traceTile(trace)],
    );
  }

  Widget _traceTile(RuleTrace trace) => ListTile(
    dense: true,
    leading: Text(_icon(trace.status)),
    title: Text(trace.label),
    subtitle: Text(
      trace.reason == null || trace.reason!.isEmpty
          ? _status(trace.status)
          : '${_status(trace.status)} · ${trace.reason}',
    ),
    onTap: onOpen == null ? null : () => onOpen!(trace),
  );

  static String _groupName(String ruleId, String label) {
    if (ruleId.startsWith('fsmj_')) return '文王卦风水技法秘籍';
    if (ruleId.startsWith('jkmj_')) return '文王卦健康秘籍';
    if (ruleId.startsWith('wwfs_') ||
        const [
          '桥梁取象',
          '河流取象',
          '道路取象',
        ].any((prefix) => label.startsWith(prefix))) {
      return '文王卦风水秘法';
    }
    if (ruleId.startsWith('common.') || ruleId.startsWith('system.')) {
      return '系统基础规则';
    }
    return '自定义与导入规则';
  }

  String _icon(RuleTraceStatus status) => switch (status) {
        RuleTraceStatus.matched || RuleTraceStatus.success => '✓',
        RuleTraceStatus.notMatched => '○',
        RuleTraceStatus.skipped => '—',
        RuleTraceStatus.error || RuleTraceStatus.failed => '!',
      };

  String _status(RuleTraceStatus status) => switch (status) {
        RuleTraceStatus.matched => '已命中',
        RuleTraceStatus.notMatched => '未命中',
        RuleTraceStatus.skipped => '未参与',
        RuleTraceStatus.error => '执行错误',
        RuleTraceStatus.success => '成功',
        RuleTraceStatus.failed => '失败',
      };
}
