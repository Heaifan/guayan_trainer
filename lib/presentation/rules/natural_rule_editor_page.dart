import 'package:flutter/material.dart';
import 'package:uuid/uuid.dart';

import '../../domain/hexagram_case.dart';
import '../../domain/rules/engine/trace_labels.dart';
import '../../domain/rules/facts/canonical_fact_snapshot_builder.dart';
import '../../domain/rules/facts/fact_snapshot.dart';
import '../../domain/rules/natural_rules/natural_editor_draft.dart';
import '../../domain/rules/natural_rules/natural_editor_options.dart';
import '../../domain/rules/natural_rules/natural_query.dart';
import '../../domain/rules/natural_rules/natural_reference_validation.dart';
import '../../domain/rules/natural_rules/natural_rule.dart';
import '../../domain/rules/natural_rules/natural_rule_preview.dart';
import '../../domain/rules/natural_rules/natural_rule_store.dart';
import '../casting/casting_tokens.dart';
import 'widgets/natural_rule_palette.dart';

class _RuleGroupState {
  _RuleGroupState({required this.draft, required this.output});
  final NaturalEditorDraft draft;
  final TextEditingController output;
}

/// 可视化积木规则编辑器：支持胶囊积木块、右上角删除及多组并列若则。
class NaturalRuleEditorPage extends StatefulWidget {
  const NaturalRuleEditorPage({
    super.key,
    required this.store,
    this.initialRule,
    this.testCase,
  });
  final NaturalRuleStore store;
  final NaturalRule? initialRule;
  final HexagramCase? testCase;

  @override
  State<NaturalRuleEditorPage> createState() => _NaturalRuleEditorPageState();
}

class _NaturalRuleEditorPageState extends State<NaturalRuleEditorPage> {
  late final List<_RuleGroupState> groups;
  late final TextEditingController title;
  int activeGroupIndex = 0;
  String? pendingAction;
  bool pendingPassive = false;
  bool nextAlternative = false;
  bool nextConjunction = false;
  bool editingTarget = false;
  int editingRelationIndex = 0;
  int editingTargetIndex = 0;
  String paletteCategory = '对象';
  bool pendingNegation = false;
  int? selectedIndex;
  FactSnapshot? _cachedSnapshot;
  final List<(List<(NaturalRule?, String, String, String?)>, int)> _history = [];
  int _historyIndex = -1;

  NaturalEditorDraft get draft => groups[activeGroupIndex].draft;
  TextEditingController get output => groups[activeGroupIndex].output;

  String label(NaturalQuery query) {
    if (query is OrderedTrigram) return query.side == 'inner' ? '内卦' : '外卦';
    if (query is ReferencedObjects) {
      for (final g in groups) {
        if (g.draft.id == query.ruleId && g.draft.outputId == query.outputId) {
          final name = g.output.text.trim();
          if (name.isNotEmpty) return '引用 $name';
        }
      }
      final source = widget.store.rules
          .where((rule) => rule.id == query.ruleId)
          .firstOrNull;
      final out = source?.outputs
          .where((item) => item.id == query.outputId)
          .firstOrNull;
      return out == null ? '引用已失效' : '引用 ${out.name}';
    }
    if (query is FindObjects) {
      return naturalObjectLabel(
        FindObjects(field: query.field, value: query.value, scope: query.scope),
      );
    }
    return naturalObjectLabel(query);
  }

  void _dismissKeyboard() {
    FocusManager.instance.primaryFocus?.unfocus();
  }

  List<NaturalRule> _paletteRules() {
    final draftIds = {for (final g in groups) g.draft.id};
    final combined = <NaturalRule>[
      for (final r in widget.store.rules)
        if (!draftIds.contains(r.id)) r,
    ];
    for (var i = 0; i < groups.length; i++) {
      if (i == activeGroupIndex) continue;
      final g = groups[i];
      final outName = g.output.text.trim();
      if (outName.isEmpty) continue;
      final outId = g.draft.outputId ??= const Uuid().v4();
      combined.add(
        NaturalRule(
          id: g.draft.id,
          title: title.text.trim().isEmpty ? outName : title.text.trim(),
          condition: const FindObjects(field: 'position', value: '1'),
          outputs: [NaturalOutput(id: outId, name: outName)],
        ),
      );
    }
    return combined;
  }

  @override
  void initState() {
    super.initState();
    final rule = widget.initialRule;
    final firstDraft = rule == null
        ? NaturalEditorDraft(id: const Uuid().v4(), title: '')
        : NaturalEditorDraft.fromRule(rule);
    firstDraft.outputId ??= const Uuid().v4();
    final firstOutput = TextEditingController(text: firstDraft.outputName ?? '');
    firstOutput.addListener(() {
      if (mounted) setState(() {});
    });
    groups = [_RuleGroupState(draft: firstDraft, output: firstOutput)];
    if (rule != null && !rule.id.contains('__branch_')) {
      final prefix = '${rule.id}__branch_';
      final siblings = widget.store.rules
          .where((r) => r.id.startsWith(prefix))
          .toList()
        ..sort((a, b) {
          final na = int.tryParse(a.id.substring(prefix.length)) ?? 0;
          final nb = int.tryParse(b.id.substring(prefix.length)) ?? 0;
          return na.compareTo(nb);
        });
      for (final s in siblings) {
        try {
          final d = NaturalEditorDraft.fromRule(s);
          d.outputId ??= const Uuid().v4();
          final ctrl = TextEditingController(text: d.outputName ?? '')
            ..addListener(() {
              if (mounted) setState(() {});
            });
          groups.add(_RuleGroupState(draft: d, output: ctrl));
        } catch (_) {}
      }
    }
    title = TextEditingController(text: firstDraft.title);
    if (widget.testCase != null) {
      try {
        _cachedSnapshot = CanonicalFactSnapshotBuilder.build(widget.testCase!);
      } catch (_) {}
    }
    _recordHistory();
  }

  void _recordHistory() {
    final snap = <(NaturalRule?, String, String, String?)>[];
    for (final g in groups) {
      NaturalRule? built;
      if (g.draft.alternatives.isNotEmpty) {
        try {
          final prevTitle = g.draft.title;
          g.draft.title = title.text.trim().isEmpty ? '预览' : title.text.trim();
          g.draft.setOutput(
            id: g.draft.outputId ?? const Uuid().v4(),
            name: g.output.text.trim().isEmpty ? '预览' : g.output.text.trim(),
          );
          built = g.draft.toRule();
          g.draft.title = prevTitle;
        } catch (_) {}
      }
      snap.add((built, g.draft.id, g.output.text, g.draft.outputId));
    }
    if (_historyIndex >= 0 && _historyIndex < _history.length - 1) {
      _history.removeRange(_historyIndex + 1, _history.length);
    }
    _history.add((snap, activeGroupIndex));
    _historyIndex = _history.length - 1;
  }

  void _restoreHistory(int targetIndex) {
    final (snap, groupIdx) = _history[targetIndex];
    for (final g in groups) {
      g.output.dispose();
    }
    groups
      ..clear()
      ..addAll([
        for (final item in snap)
          () {
            final d = item.$1 != null
                ? NaturalEditorDraft.fromRule(item.$1!)
                : (NaturalEditorDraft(id: item.$2, title: title.text.trim())
                    ..outputId = item.$4 ?? const Uuid().v4());
            d.outputName = item.$3;
            final ctrl = TextEditingController(text: item.$3)
              ..addListener(() {
                if (mounted) setState(() {});
              });
            return _RuleGroupState(draft: d, output: ctrl);
          }(),
      ]);
    setState(() {
      _historyIndex = targetIndex;
      activeGroupIndex = groupIdx.clamp(0, groups.length - 1);
      selectedIndex = null;
      editingTarget = false;
      pendingAction = null;
      pendingPassive = false;
      nextAlternative = false;
      nextConjunction = false;
      pendingNegation = false;
    });
  }

  void _undo() {
    if (_historyIndex > 0) _restoreHistory(_historyIndex - 1);
  }

  void _redo() {
    if (_historyIndex < _history.length - 1) _restoreHistory(_historyIndex + 1);
  }

  void _applyPreset(NaturalQuery query) {
    _dismissKeyboard();
    setState(() {
      final presetRule = NaturalRule(
        id: draft.id,
        title: title.text.trim(),
        condition: query,
        outputs: [
          NaturalOutput(
            id: draft.outputId ?? const Uuid().v4(),
            name: output.text.trim().isEmpty ? '预览' : output.text.trim(),
          ),
        ],
      );
      final nextDraft = NaturalEditorDraft.fromRule(presetRule)
        ..outputName = output.text;
      groups[activeGroupIndex] = _RuleGroupState(
        draft: nextDraft,
        output: output,
      );
      selectedIndex = nextDraft.alternatives.isEmpty
          ? null
          : nextDraft.alternatives.length - 1;
      editingTarget = false;
      pendingAction = null;
      pendingPassive = false;
      nextAlternative = false;
      nextConjunction = false;
      pendingNegation = false;
    });
    _recordHistory();
  }

  String? _liveMatchSummary() {
    final snapshot = _cachedSnapshot;
    if (snapshot == null || draft.alternatives.isEmpty) return null;
    try {
      final prevTitle = draft.title;
      draft.title = title.text.trim().isEmpty ? '预览' : title.text.trim();
      draft.setOutput(
        id: draft.outputId ?? 'live_preview',
        name: output.text.trim().isEmpty ? '预览' : output.text.trim(),
      );
      final currentRule = draft.toRule();
      draft.title = prevTitle;
      final matches = previewNaturalRule(
        currentRule,
        [...widget.store.rules, currentRule],
        snapshot,
      );
      return matches.isEmpty
          ? '当前测试卦：未命中'
          : '当前测试卦：命中 ${matches.map(semanticRefLabel).join('、')}';
    } catch (_) {
      return null;
    }
  }

  @override
  void dispose() {
    title.dispose();
    for (final g in groups) {
      g.output.dispose();
    }
    super.dispose();
  }

  void _addParallelGroup() {
    _dismissKeyboard();
    setState(() {
      final newDraft = NaturalEditorDraft(
        id: '${groups.first.draft.id}__branch_${groups.length}',
        title: title.text.trim(),
      )..outputId = const Uuid().v4();
      final ctrl = TextEditingController()
        ..addListener(() {
          if (mounted) setState(() {});
        });
      groups.add(_RuleGroupState(draft: newDraft, output: ctrl));
      activeGroupIndex = groups.length - 1;
      selectedIndex = null;
      editingTarget = false;
      pendingAction = null;
      pendingPassive = false;
      nextAlternative = false;
      nextConjunction = false;
      pendingNegation = false;
    });
  }

  void _switchGroup(int index) {
    if (activeGroupIndex == index) return;
    setState(() {
      activeGroupIndex = index;
      selectedIndex = null;
      editingTarget = false;
    });
  }

  void selectObject(String field, String value) {
    _dismissKeyboard();
    selectQuery(
      field == 'trigram_side'
          ? OrderedTrigram(side: value, branches: const [])
          : FindObjects(field: field, value: value),
    );
  }

  void selectQuery(NaturalQuery query) {
    _dismissKeyboard();
    try {
      setState(() {
        if (pendingNegation &&
            (pendingAction != null ||
                nextConjunction ||
                draft.alternatives.isEmpty ||
                nextAlternative ||
                query is! FindObjects)) {
          throw StateError('非需要接在已选对象后并限定该对象的属性');
        }
        if (pendingAction != null) {
          final target = pendingAction == '动' && query is FindObjects
              ? FindObjects(
                  field: query.field,
                  value: query.value,
                  scope: 'changed',
                  filters: query.filters,
                )
              : query;
          if (draft.relations.isNotEmpty && (nextAlternative || nextConjunction)) {
            draft.addRelation(
              pendingAction!,
              target,
              conjunction: nextConjunction,
            );
            editingRelationIndex = draft.relations.length - 1;
          } else {
            draft.setRelation(pendingAction!, target);
            editingRelationIndex = 0;
          }
          editingTargetIndex = 0;
          pendingAction = null;
      pendingPassive = false;
          nextAlternative = false;
          nextConjunction = false;
          editingTarget = true;
        } else if (draft.alternatives.isEmpty ||
            nextAlternative ||
            nextConjunction) {
          if (nextConjunction) {
            draft.addConjunction(query);
          } else {
            draft.addAlternative(query);
          }
          selectedIndex = draft.alternatives.length - 1;
          nextAlternative = false;
          nextConjunction = false;
          editingTarget = false;
        } else if (editingTarget) {
          if (paletteCategory == '对象') {
            draft.addTargetAlternative(editingRelationIndex, query);
            editingTargetIndex =
                draft.relations[editingRelationIndex].targets.length - 1;
          } else {
            if (query is! FindObjects) throw StateError('请先选择“或”再添加引用');
            draft.addTargetFilter(
              ObjectFilter(
                field: query.field,
                value: query.value,
                negated: pendingNegation,
              ),
              index: editingRelationIndex,
              targetIndex: editingTargetIndex,
            );
          }
        } else {
          if (query is! FindObjects) throw StateError('请先选择“或”再添加引用');
          draft.addObjectFilter(
            selectedIndex ?? draft.alternatives.length - 1,
            ObjectFilter(
              field: query.field,
              value: query.value,
              negated: pendingNegation,
            ),
          );
        }
        pendingNegation = false;
      });
      _recordHistory();
    } catch (error) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('$error')));
    }
  }

  void selectScope(String scope) {
    _dismissKeyboard();
    try {
      setState(() {
        if (editingTarget) {
          draft.setTargetScope(
            scope,
            index: editingRelationIndex,
            targetIndex: editingTargetIndex,
          );
        } else {
          if (draft.alternatives.isEmpty) throw StateError('请先选择对象');
          draft.setObjectScope(
            selectedIndex ?? draft.alternatives.length - 1,
            scope,
          );
        }
      });
      _recordHistory();
    } catch (error) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('$error')));
    }
  }

  void selectChange(String state) {
    _dismissKeyboard();
    if (!editingTarget ||
        editingRelationIndex < 0 ||
        editingRelationIndex >= draft.relations.length ||
        draft.relations[editingRelationIndex].action != '动') {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('请先在“动”后选择化出的爻')));
      return;
    }
    setState(
      () => draft.addTargetFilter(
        ObjectFilter(field: 'state', value: state),
        index: editingRelationIndex,
        targetIndex: editingTargetIndex,
      ),
    );
  }

  List<NaturalRule> _buildRules() {
    final baseTitle = title.text.trim();
    final built = <NaturalRule>[];
    for (var i = 0; i < groups.length; i++) {
      final g = groups[i];
      g.draft.title = i == 0
          ? baseTitle
          : (baseTitle.isEmpty ? '分支${i + 1}' : '$baseTitle（分支${i + 1}）');
      g.draft.setOutput(
        id: g.draft.outputId ?? const Uuid().v4(),
        name: g.output.text.trim(),
      );
      built.add(g.draft.toRule());
    }
    return built;
  }

  Future<void> save() async {
    try {
      if (pendingAction != null) throw StateError('请选择动作的目标对象');
      if (pendingPassive) throw StateError('请选择“被”后面的动作');
      if (nextAlternative) throw StateError('请选择“或”后面的对象');
      if (nextConjunction) throw StateError('请选择“且”后面的条件');
      if (pendingNegation) throw StateError('请选择“非”后面的属性');
      final rules = _buildRules();
      final builtIds = {for (final r in rules) r.id};
      final basePrefix = '${groups.first.draft.id}__branch_';
      final removedBranchIds = widget.store.rules
          .where((r) => r.id.startsWith(basePrefix) && !builtIds.contains(r.id))
          .map((r) => r.id)
          .toList();
      validateNaturalReferences([
        ...widget.store.rules.where(
          (item) => !builtIds.contains(item.id) && !removedBranchIds.contains(item.id),
        ),
        ...rules,
      ]);
      for (final id in removedBranchIds) {
        await widget.store.delete(id);
      }
      for (final rule in rules) {
        await widget.store.upsert(rule);
      }
      if (mounted && Navigator.of(context).canPop()) {
        Navigator.of(context).pop(groups.first.draft.id);
      }
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('$error')));
      }
    }
  }

  Future<void> preview() async {
    try {
      final testCase = widget.testCase;
      if (testCase == null) throw StateError('请先排卦，再测试规则');
      if (pendingAction != null ||
          pendingPassive ||
          nextAlternative ||
          nextConjunction ||
          pendingNegation) {
        throw StateError('请先补全条件');
      }
      final rules = _buildRules();
      final currentRule = rules[activeGroupIndex];
      final matches = previewNaturalRule(
        currentRule,
        [...widget.store.rules, ...rules],
        CanonicalFactSnapshotBuilder.build(testCase),
      );
      if (!mounted) return;
      await showDialog<void>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('规则测试'),
          content: Text(
            matches.isEmpty
                ? '未命中'
                : '命中 ${matches.length} 个对象：${matches.map(semanticRefLabel).join('、')}',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('确定'),
            ),
          ],
        ),
      );
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('测试失败：$error')));
      }
    }
  }

  /// 旧版小积木胶囊：带彩色圆角边框 + 右上角红色圆圈 × 删除。
  Widget _pill({
    required String text,
    required Color bg,
    required Color border,
    Color textColor = CastingTokens.textPrimary,
    bool selected = false,
    VoidCallback? onTap,
    VoidCallback? onRemove,
  }) => Stack(
    clipBehavior: Clip.none,
    children: [
      Padding(
        padding: const EdgeInsets.only(top: 6, right: 6),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(10),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
              color: bg,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(
                color: selected ? CastingTokens.accent : border,
                width: selected ? 1.8 : 1.1,
              ),
            ),
            child: Text(
              text,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: textColor,
              ),
            ),
          ),
        ),
      ),
      if (onRemove != null)
        Positioned(
          top: 0,
          right: 0,
          child: InkWell(
            onTap: onRemove,
            borderRadius: BorderRadius.circular(9),
            child: Container(
              width: 17,
              height: 17,
              decoration: BoxDecoration(
                color: Colors.white,
                shape: BoxShape.circle,
                border: Border.all(color: const Color(0xFFD96B6B), width: 1),
              ),
              child: const Icon(
                Icons.close,
                size: 11,
                color: Color(0xFFD96B6B),
              ),
            ),
          ),
        ),
    ],
  );

  Widget _numberedRow(int lineNum, Widget child, {double indent = 0}) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 3),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        SizedBox(
          width: 22,
          child: Text(
            '$lineNum',
            style: const TextStyle(
              fontSize: 11,
              color: CastingTokens.textMuted,
            ),
          ),
        ),
        SizedBox(width: indent),
        Expanded(child: child),
      ],
    ),
  );

  List<Widget> _buildCodeLines() {
    final rows = <Widget>[];
    var lineNum = 1;
    for (var gIdx = 0; gIdx < groups.length; gIdx++) {
      final group = groups[gIdx];
      final gDraft = group.draft;
      final isActiveGroup = gIdx == activeGroupIndex;

      rows.add(
        _numberedRow(
          lineNum++,
          InkWell(
            onTap: () => _switchGroup(gIdx),
            child: Row(
              children: [
                Text(
                  '若',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 14,
                    color: isActiveGroup
                        ? CastingTokens.accent
                        : CastingTokens.textPrimary,
                  ),
                ),
                if (groups.length > 1) ...[
                  const SizedBox(width: 8),
                  Text(
                    isActiveGroup ? '当前编辑中' : '点此切换编辑',
                    style: TextStyle(
                      fontSize: 11,
                      color: isActiveGroup
                          ? CastingTokens.accent
                          : CastingTokens.textMuted,
                    ),
                  ),
                ],
                const Spacer(),
                if (gIdx > 0)
                  InkWell(
                    onTap: () => setState(() {
                      groups.removeAt(gIdx).output.dispose();
                      if (activeGroupIndex >= groups.length) {
                        activeGroupIndex = groups.length - 1;
                      }
                    }),
                    child: const Text(
                      '删除组',
                      style: TextStyle(fontSize: 11, color: Color(0xFFD96B6B)),
                    ),
                  ),
              ],
            ),
          ),
        ),
      );

      if (gDraft.alternatives.isEmpty) {
        rows.add(
          _numberedRow(
            lineNum++,
            _pill(
              text: '点击下方选择对象',
              bg: const Color(0xFFF4F7F5),
              border: const Color(0xFFCBD9D2),
              textColor: CastingTokens.textMuted,
              selected: isActiveGroup,
              onTap: () => _switchGroup(gIdx),
            ),
            indent: 16,
          ),
        );
      } else {
        for (var i = 0; i < gDraft.alternatives.length; i++) {
          final item = gDraft.alternatives[i];
          final isSel =
              isActiveGroup &&
              !editingTarget &&
              (selectedIndex == i ||
                  (selectedIndex == null &&
                      i == gDraft.alternatives.length - 1));
          rows.add(
            _numberedRow(
              lineNum++,
              Wrap(
                spacing: 2,
                runSpacing: 2,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  if (i > 0)
                    _pill(
                      text: gDraft.isConjunctionStart(i) ? '且' : '或',
                      bg: gDraft.isConjunctionStart(i)
                          ? const Color(0xFFE3EEF8)
                          : const Color(0xFFF6EFE2),
                      border: gDraft.isConjunctionStart(i)
                          ? const Color(0xFF9BBBE0)
                          : const Color(0xFFD9C39A),
                    ),
                  _pill(
                    text: label(item),
                    bg: const Color(0xFFEBF2F6),
                    border: const Color(0xFFA9C1D1),
                    selected: isSel,
                    onTap: () {
                      setState(() {
                        activeGroupIndex = gIdx;
                        selectedIndex = i;
                        editingTarget = false;
                      });
                    },
                    onRemove: () {
                      setState(() {
                        activeGroupIndex = gIdx;
                        gDraft.removeAlternative(i);
                        selectedIndex = null;
                      });
                    },
                  ),
                  if (item case FindObjects(:final filters))
                    for (var j = 0; j < filters.length; j++)
                      _pill(
                        text: naturalFilterLabel(filters[j]),
                        bg: const Color(0xFFFDF8EE),
                        border: const Color(0xFFD9C39A),
                        onTap: () => setState(() {
                          activeGroupIndex = gIdx;
                          selectedIndex = i;
                          editingTarget = false;
                        }),
                        onRemove: () => setState(() {
                          activeGroupIndex = gIdx;
                          gDraft.removeObjectFilter(i, j);
                        }),
                      ),
                  if (item case OrderedTrigram(:final branches))
                    for (var j = 0; j < branches.length; j++)
                      _pill(
                        text: naturalFilterLabel(
                          ObjectFilter(field: 'branch', value: branches[j]),
                        ),
                        bg: const Color(0xFFFDF8EE),
                        border: const Color(0xFFD9C39A),
                        onRemove: () => setState(() {
                          activeGroupIndex = gIdx;
                          gDraft.removeTrigramBranch(i, j);
                        }),
                      ),
                ],
              ),
              indent: 16,
            ),
          );
        }
      }

      for (var rIdx = 0; rIdx < gDraft.relations.length; rIdx++) {
        final rel = gDraft.relations[rIdx];
        rows.add(
          _numberedRow(
            lineNum++,
            Wrap(
              spacing: 4,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                if (rIdx > 0)
                  _pill(
                    text: rel.conjunction ? '且' : '或',
                    bg: rel.conjunction
                        ? const Color(0xFFE3EEF8)
                        : const Color(0xFFF6EFE2),
                    border: rel.conjunction
                        ? const Color(0xFF9BBBE0)
                        : const Color(0xFFD9C39A),
                  ),
                _pill(
                  text: rel.action,
                  bg: const Color(0xFFE6F0EB),
                  border: CastingTokens.accent,
                  textColor: CastingTokens.accent,
                  onRemove: () => setState(() {
                    activeGroupIndex = gIdx;
                    gDraft.removeRelationAt(rIdx);
                    editingTarget = false;
                    editingRelationIndex = 0;
                  }),
                ),
              ],
            ),
            indent: 16,
          ),
        );
        rows.add(
          _numberedRow(
            lineNum++,
            Wrap(
              spacing: 4,
              runSpacing: 2,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                for (var tIdx = 0; tIdx < rel.targets.length; tIdx++) ...[
                  if (tIdx > 0)
                    const Text(
                      '或',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF9C7A3C),
                      ),
                    ),
                  _pill(
                    text: label(rel.targets[tIdx]),
                    bg: const Color(0xFFEBF2F6),
                    border: const Color(0xFFA9C1D1),
                    selected:
                        isActiveGroup &&
                        editingTarget &&
                        editingRelationIndex == rIdx &&
                        editingTargetIndex == tIdx,
                    onTap: () => setState(() {
                      activeGroupIndex = gIdx;
                      editingTarget = true;
                      editingRelationIndex = rIdx;
                      editingTargetIndex = tIdx;
                    }),
                    onRemove: () => setState(() {
                      activeGroupIndex = gIdx;
                      gDraft.removeTargetAt(rIdx, tIdx);
                      editingTarget = false;
                      editingRelationIndex = 0;
                      editingTargetIndex = 0;
                    }),
                  ),
                  if (rel.targets[tIdx] case FindObjects(:final filters))
                    for (var j = 0; j < filters.length; j++)
                      _pill(
                        text: naturalFilterLabel(filters[j]),
                        bg: const Color(0xFFFDF8EE),
                        border: const Color(0xFFD9C39A),
                        onRemove: () => setState(() {
                          activeGroupIndex = gIdx;
                          gDraft.removeTargetFilter(
                            j,
                            index: rIdx,
                            targetIndex: tIdx,
                          );
                        }),
                      ),
                ],
              ],
            ),
            indent: 16,
          ),
        );
      }
      if (isActiveGroup && pendingAction != null) {
        rows.add(
          _numberedRow(
            lineNum++,
            Wrap(
              spacing: 4,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                if (gDraft.relations.isNotEmpty &&
                    (nextConjunction || nextAlternative))
                  _pill(
                    text: nextConjunction ? '且' : '或',
                    bg: nextConjunction
                        ? const Color(0xFFE3EEF8)
                        : const Color(0xFFF6EFE2),
                    border: nextConjunction
                        ? const Color(0xFF9BBBE0)
                        : const Color(0xFFD9C39A),
                  ),
                _pill(
                  text: pendingAction!,
                  bg: const Color(0xFFE6F0EB),
                  border: CastingTokens.accent,
                  textColor: CastingTokens.accent,
                  onRemove: () => setState(() => pendingAction = null),
                ),
              ],
            ),
            indent: 16,
          ),
        );
        rows.add(
          _numberedRow(
            lineNum++,
            _pill(
              text: '点击下方选择目标对象',
              bg: const Color(0xFFF4F7F5),
              border: CastingTokens.accent,
              textColor: CastingTokens.accent,
              selected: true,
            ),
            indent: 16,
          ),
        );
      }

      rows.add(
        _numberedRow(
          lineNum++,
          const Text(
            '则',
            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
          ),
        ),
      );
      rows.add(
        _numberedRow(
          lineNum++,
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 2),
            decoration: BoxDecoration(
              color: const Color(0xFFE6F0EB),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(
                color: isActiveGroup
                    ? CastingTokens.accent
                    : const Color(0xFF9EC2B0),
              ),
            ),
            child: TextField(
              key: gIdx == 0
                  ? const Key('natural-output')
                  : Key('natural-output-$gIdx'),
              controller: group.output,
              onTap: () => _switchGroup(gIdx),
              decoration: const InputDecoration(
                hintText: '填写取象结果',
                isDense: true,
                border: InputBorder.none,
              ),
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: CastingTokens.accent,
              ),
            ),
          ),
          indent: 16,
        ),
      );
      if (gIdx < groups.length - 1) {
        rows.add(const Divider(height: 14, color: Color(0xFFE2EAE5)));
      }
    }
    return rows;
  }

  @override
  Widget build(BuildContext context) {
    final codeLines = _buildCodeLines();
    final liveSummary = _liveMatchSummary();
    return Scaffold(
      backgroundColor: CastingTokens.page,
      appBar: AppBar(
        title: const Text('规则编辑器'),
        actions: [
          IconButton(
            key: const Key('natural-undo'),
            tooltip: '撤销',
            onPressed: _historyIndex > 0 ? _undo : null,
            icon: const Icon(Icons.undo),
          ),
          IconButton(
            key: const Key('natural-redo'),
            tooltip: '重做',
            onPressed: _historyIndex < _history.length - 1 ? _redo : null,
            icon: const Icon(Icons.redo),
          ),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: GestureDetector(
              behavior: HitTestBehavior.translucent,
              onTap: _dismissKeyboard,
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  TextField(
                    key: const Key('natural-title'),
                    controller: title,
                    decoration: const InputDecoration(
                      labelText: '规则名称',
                      isDense: true,
                      filled: true,
                      fillColor: Colors.white,
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 8),
                  if (liveSummary != null) ...[
                    Container(
                      key: const Key('natural-live-summary'),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: liveSummary.contains('命中 ')
                            ? const Color(0xFFEAF4EE)
                            : CastingTokens.surfaceSoft,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(
                          color: liveSummary.contains('命中 ')
                              ? CastingTokens.accent
                              : CastingTokens.border,
                        ),
                      ),
                      child: Text(
                        liveSummary,
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: liveSummary.contains('命中 ')
                              ? CastingTokens.accent
                              : CastingTokens.textMuted,
                        ),
                      ),
                    ),
                    const SizedBox(height: 6),
                  ],
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: const Color(0xFFD6E0DA)),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                '行号与缩进自动生成 · 共 ${codeLines.length} 行',
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 11,
                                  color: CastingTokens.textMuted,
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            const Text(
                              '点胶囊选中 · ×删除',
                              style: TextStyle(
                                fontSize: 11,
                                color: CastingTokens.textMuted,
                              ),
                            ),
                          ],
                        ),
                        const Divider(height: 12, color: Color(0xFFE6ECE8)),
                        ...codeLines,
                      ],
                    ),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 4,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      OutlinedButton.icon(
                        key: const Key('natural-or'),
                        style: OutlinedButton.styleFrom(
                          visualDensity: VisualDensity.compact,
                        ),
                        onPressed: () {
                          _dismissKeyboard();
                          setState(() {
                            nextAlternative = true;
                            nextConjunction = false;
                            editingTarget = false;
                          });
                        },
                        icon: const Icon(Icons.add, size: 14),
                        label: const Text('或'),
                      ),
                      OutlinedButton.icon(
                        key: const Key('natural-and'),
                        style: OutlinedButton.styleFrom(
                          visualDensity: VisualDensity.compact,
                        ),
                        onPressed: () {
                          _dismissKeyboard();
                          setState(() {
                            nextConjunction = true;
                            nextAlternative = false;
                            editingTarget = false;
                          });
                        },
                        icon: const Icon(Icons.add, size: 14),
                        label: const Text('且'),
                      ),
                      OutlinedButton.icon(
                        key: const Key('natural-add-group'),
                        style: OutlinedButton.styleFrom(
                          visualDensity: VisualDensity.compact,
                        ),
                        onPressed: _addParallelGroup,
                        icon: const Icon(Icons.view_agenda_outlined, size: 14),
                        label: const Text('并列若则'),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            ),
          ),
          NaturalRulePalette(
            rules: _paletteRules(),
            currentId: draft.id,
            onCategoryChanged: (cat) => paletteCategory = cat,
            pendingHint: pendingNegation
                ? '“非”已选中：请点击下方【属性 / 状态】'
                : pendingPassive
                ? '“被”已选中：请再点击一个动作（如 克、生、冲、合、出伏）'
                : pendingAction != null
                ? '动作“$pendingAction”已选中：请点击下方【对象】或【引用】选择目标'
                : nextAlternative
                ? '“或”已选中：请点击下方选择候选对象'
                : nextConjunction
                ? '“且”已选中：请点击下方选择新增条件'
                : null,
            onObject: selectObject,
            onReference: selectQuery,
            onPreset: _applyPreset,
            onScope: selectScope,
            onChange: selectChange,
            onNegation: () {
              _dismissKeyboard();
              setState(() => pendingNegation = true);
            },
            onAction: (action) {
              _dismissKeyboard();
              if (action == '被') {
                setState(() => pendingPassive = !pendingPassive);
                return;
              }
              if (pendingPassive && action == '动') {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('“动”不支持“被”修饰，请选其他动作')),
                );
                return;
              }
              setState(() {
                pendingAction = pendingPassive ? '被$action' : action;
                pendingPassive = false;
              });
            },
          ),
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Container(
          padding: const EdgeInsets.fromLTRB(12, 8, 12, 10),
          decoration: const BoxDecoration(
            color: Colors.white,
            border: Border(top: BorderSide(color: Color(0xffdbe4df))),
          ),
          child: Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  key: const Key('natural-preview'),
                  onPressed: preview,
                  child: const Text('测试规则'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                flex: 2,
                child: FilledButton(
                  key: const Key('natural-save'),
                  onPressed: save,
                  child: const Text('保存'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
