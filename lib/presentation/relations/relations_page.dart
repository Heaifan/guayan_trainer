import 'package:flutter/material.dart';
import '../../domain/hexagram_case.dart';
import '../../domain/relation_calculator.dart';
import '../../domain/relation_endpoint.dart';
import '../../domain/relations/relation_projection.dart';
import '../../domain/relations/relation_record.dart';
import '../../services/manual_relation_store.dart';
import '../../services/relation_annotation_store.dart';
import '../../services/relation_ledger_query.dart';
import '../review/review_case_adapter.dart';
import '../review/review_page_state.dart';
import 'relation_endpoint_presenter.dart';
import 'relations_extra_projection.dart';
import 'widgets/relation_filter_panel.dart';
import 'widgets/relation_ledger_card.dart';
import '../casting/casting_tokens.dart';

class RelationsPage extends StatefulWidget {
  const RelationsPage({
    super.key,
    this.latestCase,
    this.records,
    this.annotationStore,
    this.manualStore,
    this.showSectionTitle = true,
  });
  final HexagramCase? latestCase;
  final List<RelationRecord>? records;
  final RelationAnnotationStore? annotationStore;
  final ManualRelationStore? manualStore;
  final bool showSectionTitle;
  @override
  State<RelationsPage> createState() => _RelationsPageState();
}

class _RelationsPageState extends State<RelationsPage> {
  final _search = TextEditingController();
  late final RelationAnnotationStore _annotations =
      widget.annotationStore ?? RelationAnnotationStore();
  late final ManualRelationStore _manual =
      widget.manualStore ?? ManualRelationStore();
  RelationKind? _kind;
  int? _position;
  String? _category;
  String? _relative;
  bool _showAdvancedFilters = false;
  String get _caseId => widget.latestCase?.id ?? 'preview';
  ReviewPageState? get _state => widget.latestCase == null
      ? null
      : ReviewCaseAdapter.adapt(widget.latestCase!);
  RelationEndpointPresenter get _presenter => RelationEndpointPresenter(_state);
  List<RelationRecord> get _records => [
    ...(widget.records ??
        (widget.latestCase == null
            ? const []
            : [
                ...RelationProjection.projectRelationInstances(
                  calculateRelations(widget.latestCase!),
                ),
                ...projectExtraReviewRecords(_state),
              ])),
    ..._manual.recordsFor(_caseId),
  ];

  Set<YaoEndpoint> _endpointsForRelative(String? relative) {
    final s = _state;
    if (relative == null || s == null) return const {};
    final out = <YaoEndpoint>{};
    for (final line in s.lines) {
      if ((line.identity?.relative ?? line.sixRelative ?? '').startsWith(
        relative,
      )) {
        out.add(YaoEndpoint(LineScope.original, line.position));
      }
      if ((line.changed?.identity?.relative ?? line.changed?.sixRelative ?? '')
          .startsWith(relative)) {
        out.add(YaoEndpoint(LineScope.changed, line.position));
      }
    }
    return out;
  }

  List<RelationRecord> get _visible {
    final indexed = RelationLedgerQuery.filter(
      _records,
      kind: _kind,
      position: _position,
      category: _category,
      keyword: _search.text,
      store: _annotations,
      caseId: _caseId,
    );
    final query = _search.text.trim().toLowerCase();
    final base = query.isEmpty
        ? indexed
        : {...indexed, ...[
            for (final record in _records)
              if (_displaySearchMatch(record, query)) record,
          ]}.where((record) {
            if (_kind != null && record.kind != _kind) return false;
            if (_position != null &&
                !record.participants.any(
                  (e) => e is YaoEndpoint && e.position == _position,
                )) {
              return false;
            }
            if (_category != null && record.category != _category) return false;
            return true;
          }).toList();
    if (_relative == null) return base;
    final relEndpoints = _endpointsForRelative(_relative);
    if (relEndpoints.isEmpty) return const [];
    return base
        .where(
          (r) => r.participants.any(
            (e) => e is YaoEndpoint && relEndpoints.contains(e),
          ),
        )
        .toList();
  }

  bool _displaySearchMatch(RelationRecord record, String query) {
    final endpoints = [
      ...record.participants,
    ].map((endpoint) => _presenter.present(endpoint));
    final text = endpoints
        .expand(
          (endpoint) => [
            endpoint.position,
            endpoint.identity,
            endpoint.fullName,
          ],
        )
        .join(' ')
        .toLowerCase();
    return text.contains(query);
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final allRecords = _records;
    final visibleRecords = _visible;
    final categories = <String>{
      for (final r in allRecords)
        if (r.category != null) r.category!,
    };
    final categoryCounts = <String, int>{};
    for (final r in allRecords) {
      if (r.category != null) {
        categoryCounts[r.category!] = (categoryCounts[r.category!] ?? 0) + 1;
      }
    }
    final relationCount = allRecords
        .where((r) => r.kind == RelationKind.relation)
        .length;
    final stateCount = allRecords
        .where((r) => r.kind == RelationKind.state)
        .length;
    final hasAnyFilter =
        _kind != null ||
        _position != null ||
        _category != null ||
        _relative != null ||
        _search.text.trim().isNotEmpty;
    return Scaffold(
      backgroundColor: CastingTokens.page,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(14, 12, 14, 8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (widget.showSectionTitle) ...[
                Text('关系', style: Theme.of(context).textTheme.titleLarge),
                const SizedBox(height: 10),
              ],
              if (_state?.originalHexagramName != null) ...[
                _CaseContextBar(state: _state!),
                const SizedBox(height: 8),
              ],
              TextField(
                controller: _search,
                onChanged: (_) => setState(() {}),
                decoration: const InputDecoration(
                  hintText: '搜索六亲、干支、关系、规则、备注……',
                  prefixIcon: Icon(Icons.search, size: 18),
                  border: OutlineInputBorder(),
                  isDense: true,
                ),
              ),
              const SizedBox(height: 8),
              RelationFilterPanel(
                kind: _kind,
                position: _position,
                category: _category,
                categories: categories,
                categoryCounts: categoryCounts,
                relative: _relative,
                onRelative: (v) => setState(() => _relative = v),
                allCount: allRecords.length,
                relationCount: relationCount,
                stateCount: stateCount,
                showAdvanced: _showAdvancedFilters,
                onToggleAdvanced: () => setState(
                  () => _showAdvancedFilters = !_showAdvancedFilters,
                ),
                onKind: (v) => setState(() => _kind = v),
                onPosition: (v) => setState(() => _position = v),
                onCategory: (v) => setState(() => _category = v),
                onClear: () => setState(() {
                  _kind = null;
                  _position = null;
                  _category = null;
                  _relative = null;
                  _search.clear();
                }),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      visibleRecords.length == allRecords.length
                          ? '共 ${visibleRecords.length} 条关系与状态'
                          : '找到 ${visibleRecords.length} / ${allRecords.length} 条',
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: CastingTokens.textSecondary,
                      ),
                    ),
                  ),
                  InkWell(
                    key: const Key('manual_relation_button'),
                    onTap: _createManual,
                    borderRadius: BorderRadius.circular(14),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: CastingTokens.accentSurface,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: CastingTokens.accentBorder),
                      ),
                      child: const Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.add_link,
                            size: 15,
                            color: CastingTokens.accent,
                          ),
                          SizedBox(width: 4),
                          Text(
                            '手动连线',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              color: CastingTokens.accent,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Expanded(
                child: visibleRecords.isEmpty
                    ? _EmptyLedger(
                        hasFilter: hasAnyFilter && allRecords.isNotEmpty,
                        onReset: () => setState(() {
                          _kind = null;
                          _position = null;
                          _category = null;
                          _search.clear();
                        }),
                      )
                    : ListView.separated(
                        itemCount: visibleRecords.length,
                        separatorBuilder: (_, _) => const SizedBox(height: 8),
                        itemBuilder: (_, i) => RelationLedgerCard(
                          record: visibleRecords[i],
                          presenter: _presenter,
                          note: _annotations
                              .annotationFor(
                                caseId: _caseId,
                                recordId: visibleRecords[i].id,
                              )
                              ?.note,
                          onTap: () => _openDetail(visibleRecords[i]),
                        ),
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _openDetail(RelationRecord record) async {
    final note = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      builder: (_) => _RelationDetailSheet(
        record: record,
        presenter: _presenter,
        note: _annotations
            .annotationFor(caseId: _caseId, recordId: record.id)
            ?.note,
      ),
    );
    if (note != null) {
      setState(
        () => _annotations.upsert(
          caseId: _caseId,
          recordId: record.id,
          note: note,
        ),
      );
    }
  }

  Future<void> _createManual() async {
    final draft = await showDialog<_ManualDraft>(
      context: context,
      builder: (_) => const _ManualRelationDialog(),
    );
    if (draft == null) return;
    setState(
      () => _manual.create(
        caseId: _caseId,
        id: 'user:${DateTime.now().microsecondsSinceEpoch}',
        from: YaoEndpoint(LineScope.original, draft.from),
        to: YaoEndpoint(LineScope.original, draft.to),
        title: draft.title,
        note: draft.note,
      ),
    );
  }
}

class _CaseContextBar extends StatelessWidget {
  const _CaseContextBar({required this.state});
  final ReviewPageState state;

  @override
  Widget build(BuildContext context) {
    final movingCount = state.lines.where((l) => l.movementType.isMoving).length;
    final original = state.originalHexagramName ?? '';
    final changed = state.changedHexagramName;
    final hexTitle = movingCount > 0 && changed != null && changed.isNotEmpty
        ? '$original → $changed'
        : original;
    final tag = movingCount > 0 ? '$movingCount 动爻' : '静卦';
    return Container(
      key: const Key('relation_case_context'),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
      decoration: BoxDecoration(
        color: CastingTokens.surfaceActive,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: CastingTokens.border),
      ),
      child: Row(
        children: [
          const Icon(Icons.auto_awesome, size: 14, color: CastingTokens.accent),
          const SizedBox(width: 6),
          Expanded(
            child: Text(
              hexTitle,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: CastingTokens.textPrimary,
              ),
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
            decoration: BoxDecoration(
              color: CastingTokens.surface,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: CastingTokens.border),
            ),
            child: Text(
              tag,
              style: const TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.w600,
                color: CastingTokens.accent,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _EmptyLedger extends StatelessWidget {
  const _EmptyLedger({required this.hasFilter, required this.onReset});
  final bool hasFilter;
  final VoidCallback onReset;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            hasFilter ? '没有符合筛选条件的关系记录' : '当前卦暂无关系记录',
            style: const TextStyle(
              fontSize: 13,
              color: CastingTokens.textSecondary,
            ),
          ),
          if (hasFilter) ...[
            const SizedBox(height: 10),
            OutlinedButton(onPressed: onReset, child: const Text('清空筛选条件')),
          ],
        ],
      ),
    );
  }
}


class _RelationDetailSheet extends StatefulWidget {
  const _RelationDetailSheet({
    required this.record,
    required this.presenter,
    this.note,
  });
  final RelationRecord record;
  final RelationEndpointPresenter presenter;
  final String? note;
  @override
  State<_RelationDetailSheet> createState() => _RelationDetailSheetState();
}

class _RelationDetailSheetState extends State<_RelationDetailSheet> {
  late final _controller = TextEditingController(
    text: widget.note ?? widget.record.note ?? '',
  );
  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Padding(
    padding: EdgeInsets.fromLTRB(
      20,
      20,
      20,
      MediaQuery.of(context).viewInsets.bottom + 20,
    ),
    child: Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text('关系详情', style: Theme.of(context).textTheme.titleLarge),
        const SizedBox(height: 12),
        RelationLedgerCard(
          record: widget.record,
          presenter: widget.presenter,
          onTap: () {},
        ),
        const SizedBox(height: 12),
        if (widget.record.kind == RelationKind.relation) ...[
          _DetailLine(
            '关系类型',
            '${widget.presenter.categoryName(widget.record.category, widget.record.relationType)} · ${widget.record.relationType?.displayName ?? '手工'}',
          ),
          _DetailLine('来源', widget.presenter.sourceName()),
          _DetailLine(
            '规则依据',
            widget.presenter.ruleName(
              widget.record.relationType,
              widget.record.ruleId,
            ),
          ),
        ],
        const SizedBox(height: 10),
        const Text('备注', style: TextStyle(fontWeight: FontWeight.w700)),
        const SizedBox(height: 6),
        TextField(
          controller: _controller,
          maxLines: 3,
          decoration: const InputDecoration(border: OutlineInputBorder()),
        ),
        const SizedBox(height: 10),
        FilledButton(
          onPressed: () => Navigator.pop(context, _controller.text),
          child: const Text('保存备注'),
        ),
      ],
    ),
  );
}

String _positionName(int position) =>
    const ['初爻', '二爻', '三爻', '四爻', '五爻', '上爻'][position - 1];

class _DetailLine extends StatelessWidget {
  const _DetailLine(this.label, this.value);
  final String label;
  final String value;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 4),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 62,
          child: Text(
            label,
            style: const TextStyle(color: CastingTokens.textSecondary),
          ),
        ),
        Expanded(child: Text(value)),
      ],
    ),
  );
}

class _ManualDraft {
  const _ManualDraft(this.from, this.to, this.title, this.note);
  final int from;
  final int to;
  final String title;
  final String note;
}

class _ManualRelationDialog extends StatefulWidget {
  const _ManualRelationDialog();
  @override
  State<_ManualRelationDialog> createState() => _ManualRelationDialogState();
}

class _ManualRelationDialogState extends State<_ManualRelationDialog> {
  int _from = 1;
  int _to = 5;
  final _title = TextEditingController();
  final _note = TextEditingController();
  @override
  void dispose() {
    _title.dispose();
    _note.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: const Text('新增手工关系'),
    content: SingleChildScrollView(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              const Text('起点'),
              const SizedBox(width: 12),
              DropdownButton<int>(
                value: _from,
                items: _items,
                onChanged: (v) => setState(() => _from = v!),
              ),
            ],
          ),
          Row(
            children: [
              const Text('终点'),
              const SizedBox(width: 12),
              DropdownButton<int>(
                value: _to,
                items: _items,
                onChanged: (v) => setState(() => _to = v!),
              ),
            ],
          ),
          TextField(
            controller: _title,
            decoration: const InputDecoration(labelText: '关系类型'),
          ),
          TextField(
            controller: _note,
            decoration: const InputDecoration(labelText: '备注'),
          ),
        ],
      ),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: const Text('取消'),
      ),
      FilledButton(onPressed: _save, child: const Text('保存')),
    ],
  );
  List<DropdownMenuItem<int>> get _items => [
    for (var i = 1; i <= 6; i++)
      DropdownMenuItem(value: i, child: Text(_positionName(i))),
  ];
  void _save() {
    if (_from == _to || _title.text.trim().isEmpty) return;
    Navigator.pop(
      context,
      _ManualDraft(_from, _to, _title.text.trim(), _note.text.trim()),
    );
  }
}
