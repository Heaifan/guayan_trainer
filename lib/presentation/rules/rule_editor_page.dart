import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:uuid/uuid.dart';
import '../../domain/rules/ast/binding_selector.dart';
import '../../domain/rules/ast/rule_action.dart';
import '../../domain/rules/ast/rule_binding.dart';
import '../../domain/rules/ast/rule_expr.dart';
import '../../domain/rules/ast/rule_operand.dart';
import '../../domain/rules/core/rule_definition.dart';
import '../../domain/rules/core/rule_id.dart';
import '../../domain/rules/core/rule_origin.dart';
import '../../domain/rules/core/rule_stage.dart';
import '../../domain/rules/core/rule_version.dart';
import '../../domain/rules/corpus/common_rule_corpus.dart';
import '../../domain/rules/editor/custom_rule_service.dart';
import '../../domain/rules/editor/condition_catalog.dart';
import '../../domain/rules/editor/portable_rule_codec.dart';
import '../../domain/rules/editor/rule_editor_draft.dart';
import '../../domain/rules/editor/rule_expr_editor_ops.dart';
import '../../domain/rules/editor/rule_visual_renderer.dart';
import '../../domain/rules/editor/rule_mapping_table.dart';
import '../../domain/rules/editor/custom_shen_sha_definition.dart';
import '../../domain/rules/editor/custom_shen_sha_store.dart';
import '../../domain/rules/editor/pickers/picker_request.dart';
import '../../domain/rules/editor/pickers/picker_router.dart';
import '../../domain/rules/editor/pickers/picker_result.dart';
import '../../domain/rules/templates/rule_slot_definition.dart';
import '../../domain/rules/templates/template_catalog.dart';
import '../../domain/rules/templates/template_compiler_registry.dart';
import '../../domain/rules/templates/template_invocation.dart';
import '../../domain/rules/facts/rule_value.dart';
import '../../domain/rules/topics/exam/exam_rule_corpus.dart';
import '../../domain/rules/facts/fact_snapshot.dart';
import '../../domain/hexagram_case.dart';
import '../../domain/casting/casting_engine.dart';
import '../../domain/rules/facts/canonical_fact_snapshot_builder.dart';
import '../../domain/cases/case_record.dart';
import '../../services/cases/case_query.dart';
import '../../services/cases/case_repository.dart';
import '../../services/cases/json_case_repository.dart';
import 'rule_test_result_page.dart';
import 'widgets/rule_editor_dialogs.dart';
import '../casting/casting_tokens.dart';

class RuleEditorPage extends StatefulWidget {
  const RuleEditorPage({
    super.key,
    required this.service,
    this.initialRule,
    this.isCopy = false,
    this.testCase,
    this.caseRepository,
    this.targetFolderId,
    this.onSavedRule,
  });
  final CustomRuleService service;
  final RuleDefinition? initialRule;
  final bool isCopy;
  final HexagramCase? testCase;
  final CaseRepository? caseRepository;
  final String? targetFolderId;
  final ValueChanged<RuleDefinition>? onSavedRule;
  @override
  State<RuleEditorPage> createState() => _RuleEditorPageState();
}

class _RuleEditorPageState extends State<RuleEditorPage> {
  final List<RuleEditorDraft> _branches = [];
  int _activeBranchIndex = 0;
  RuleEditorDraft get _draft => _branches[_activeBranchIndex];

  final _renderer = const RuleVisualRenderer();
  final _history = <List<RuleDefinition>>[];
  int _historyIndex = -1;
  final _customShenShaStore = CustomShenShaStore();
  late final TextEditingController _titleController;
  final _titleFocusNode = FocusNode();
  final Set<String> _initialBranchIds = {};
  HexagramCase? _testCase;
  String _cursorSection = 'condition';

  @override
  void initState() {
    super.initState();
    final initial = widget.initialRule ?? _newRule();
    final siblings = widget.initialRule == null || widget.isCopy
        ? const <RuleDefinition>[]
        : widget.service.store
            .getAll()
            .where((r) => r.provenance == 'branch_of:${initial.ruleId.id}')
            .toList();
    for (final s in siblings) {
      _initialBranchIds.add(s.ruleId.id);
    }
    _branches.add(RuleEditorDraft.fromDefinition(initial));
    for (final s in siblings) {
      _branches.add(RuleEditorDraft.fromDefinition(s));
    }
    _testCase = widget.testCase;
    _customShenShaStore.load();
    if (widget.isCopy) {
      _branches[0].ruleId = RuleId('custom_${const Uuid().v4().substring(0, 8)}');
      _branches[0].origin = RuleOrigin.CUSTOM;
      _branches[0].overrideTarget = null;
    }
    _titleController = TextEditingController(text: _branches[0].title);
    _remember();
  }

  @override
  void dispose() {
    _titleController.dispose();
    _titleFocusNode.dispose();
    super.dispose();
  }

  void _unfocus() {
    if (_titleFocusNode.hasFocus) {
      _titleFocusNode.unfocus();
    }
    FocusManager.instance.primaryFocus?.unfocus();
  }

  RuleDefinition _newRule({String title = '新规则'}) => RuleDefinition(
    ruleId: RuleId('custom_${const Uuid().v4().substring(0, 8)}'),
    version: RuleVersion('1.0.0'),
    origin: RuleOrigin.CUSTOM,
    namespace: 'common',
    categoryId: 'common',
    stage: RuleStage.tag,
    title: title,
    description: '',
    provenance: 'user',
    bindings: const [
      RuleBinding(
        name: 'A',
        selector: DynamicBindingSelector(selectorId: 'dynamic.line.shi'),
      ),
    ],
    condition: const AllExpr([]),
    actions: const [],
  );

  RuleDefinition get _definition => _draft.toDefinition();

  void _remember() {
    if (_historyIndex < _history.length - 1) {
      _history.removeRange(_historyIndex + 1, _history.length);
    }
    _history.add(
      _branches
          .map(
            (b) => PortableRuleCodec.fromJson(
              PortableRuleCodec.encode(b.toDefinition()),
            ),
          )
          .toList(),
    );
    if (_history.length > 30) _history.removeAt(0);
    _historyIndex = _history.length - 1;
  }

  void _restore(RuleDefinition value) => setState(() {
    _branches
      ..clear()
      ..add(RuleEditorDraft.fromDefinition(value));
    _activeBranchIndex = 0;
    _titleController.text = value.title;
    _remember();
  });

  void _undo() {
    _unfocus();
    if (_historyIndex <= 0) return;
    setState(() {
      _historyIndex--;
      _branches
        ..clear()
        ..addAll(_history[_historyIndex].map(RuleEditorDraft.fromDefinition));
      if (_activeBranchIndex >= _branches.length) {
        _activeBranchIndex = _branches.length - 1;
      }
      _titleController.text = _branches[0].title;
    });
  }

  void _redo() {
    _unfocus();
    if (_historyIndex >= _history.length - 1) return;
    setState(() {
      _historyIndex++;
      _branches
        ..clear()
        ..addAll(_history[_historyIndex].map(RuleEditorDraft.fromDefinition));
      if (_activeBranchIndex >= _branches.length) {
        _activeBranchIndex = _branches.length - 1;
      }
      _titleController.text = _branches[0].title;
    });
  }

  PredicateExpr? _firstPredicate(RuleExpr? expr) {
    if (expr is PredicateExpr) return expr;
    if (expr is NotExpr) return _firstPredicate(expr.node);
    if (expr is QuantifiedExpr) return _firstPredicate(expr.node);
    if (expr is AllExpr && expr.nodes.isNotEmpty) {
      return _firstPredicate(expr.nodes.first);
    }
    if (expr is AnyExpr && expr.nodes.isNotEmpty) {
      return _firstPredicate(expr.nodes.first);
    }
    return null;
  }

  void _replaceFirst(PredicateExpr replacement, PredicateExpr target) {
    _draft.condition = RuleExprEditorOps.replacePredicate(
      _draft.condition!,
      target,
      replacement,
    );
    setState(_remember);
  }

  Future<String?> _pick(String title, List<String> items) {
    _unfocus();
    return showRulePickerSheet(context, title: title, items: items);
  }

  Future<PickerResult?> _pickFromRouter(
    String title,
    PickerRequest request,
  ) async {
    final options = PickerRouter.optionsFor(request);
    final display = await _pick(
      title,
      options.map((e) => e.displayText).toList(),
    );
    if (display == null) return null;
    return PickerRouter.resultFor(
      options.firstWhere((option) => option.displayText == display),
    );
  }

  String _nextBindingName() {
    final used = {for (final b in _draft.bindings) b.name};
    for (final candidate in const ['B', 'C', 'D', 'E', 'F']) {
      if (!used.contains(candidate)) return candidate;
    }
    var i = 1;
    while (used.contains('obj_$i')) {
      i++;
    }
    return 'obj_$i';
  }

  void _upsertBinding(String name, BindingSelector selector) {
    final existingIdx = _draft.bindings.indexWhere((b) => b.name == name);
    if (existingIdx >= 0) {
      final updated = [..._draft.bindings];
      updated[existingIdx] = RuleBinding(name: name, selector: selector);
      _draft.bindings = updated;
    } else {
      _draft.bindings = [
        ..._draft.bindings,
        RuleBinding(name: name, selector: selector),
      ];
    }
  }

  int _countBindingRefs(RuleExpr? node, String name) {
    if (node == null) return 0;
    if (node is PredicateExpr) {
      return node.operands
          .whereType<BindingRefOperand>()
          .where((op) => op.bindingName == name)
          .length;
    }
    if (node is AllExpr) {
      return node.nodes.fold(0, (s, n) => s + _countBindingRefs(n, name));
    }
    if (node is AnyExpr) {
      return node.nodes.fold(0, (s, n) => s + _countBindingRefs(n, name));
    }
    if (node is NotExpr) return _countBindingRefs(node.node, name);
    if (node is QuantifiedExpr) return _countBindingRefs(node.node, name);
    return 0;
  }

  void _bindTargetOperand(
    PredicateExpr target,
    int operandIndex,
    String bindingName,
  ) {
    final nextOps = [...target.operands];
    if (operandIndex < nextOps.length) {
      nextOps[operandIndex] = BindingRefOperand(bindingName);
    } else if (operandIndex == 0) {
      nextOps.insert(0, BindingRefOperand(bindingName));
    }
    _draft.condition = RuleExprEditorOps.replacePredicate(
      _draft.condition!,
      target,
      PredicateExpr(operatorId: target.operatorId, operands: nextOps),
    );
  }

  Future<void> _chooseObject({
    String bindingName = 'A',
    PredicateExpr? target,
    RuleExpr? expr,
    int operandIndex = 0,
  }) async {
    final result = await _pickFromRouter(
      bindingName == 'B' ? '选择关联对象' : '选择对象',
      const PickerRequest(
        slotId: 'object',
        slotType: RuleSlotType.object,
        catalogId: 'object_choices',
      ),
    );
    if (result == null) return;
    final targetRef =
        target != null &&
            operandIndex < target.operands.length &&
            target.operands[operandIndex] is BindingRefOperand
        ? (target.operands[operandIndex] as BindingRefOperand).bindingName
        : null;
    BindingSelector selector;
    if (result.value.startsWith('dynamic.')) {
      if (bindingName == 'A' &&
          (result.value == 'dynamic.line.all' ||
              result.value == 'dynamic.line.moving')) {
        final qSelector = DynamicBindingSelector(selectorId: result.value);
        final current = _draft.condition!;
        if (current is QuantifiedExpr) {
          _draft.condition = QuantifiedExpr(
            bindingName: current.bindingName,
            selector: qSelector,
            kind: current.kind,
            count: current.count,
            node: current.node,
          );
          if (target != null && targetRef == '__unset__') {
            _bindTargetOperand(target, operandIndex, current.bindingName);
          }
        } else {
          _draft.condition = QuantifiedExpr(
            bindingName: 'A',
            selector: qSelector,
            kind: QuantifierKind.any,
            node: current,
          );
          if (target != null && targetRef == '__unset__') {
            _bindTargetOperand(target, operandIndex, 'A');
          }
        }
        setState(_remember);
        return;
      }
      if (result.value == 'dynamic.line.by_branch_relation') {
        if (mounted) {
          ScaffoldMessenger.of(
            context,
          ).showSnackBar(const SnackBar(content: Text('该对象需要配合范围条件使用。')));
        }
        return;
      }
      var parameters = const <String, String>{};
      if (result.value == 'dynamic.line.by_spirit') {
        final spirit = await _pickFromRouter(
          '选择六神',
          PickerRequest(
            slotId: 'spirit',
            slotType: RuleSlotType.value,
            catalogId: result.value,
          ),
        );
        if (spirit == null) return;
        parameters = {'spirit': spirit.value};
      }
      selector = DynamicBindingSelector(
        selectorId: result.value,
        parameters: parameters,
      );
    } else {
      selector = DirectSelector(result.value);
    }
    final root = _draft.condition;
    if (expr is QuantifiedExpr && target == null) {
      _draft.condition = expr.node;
      _upsertBinding(expr.bindingName, selector);
      setState(_remember);
      return;
    }
    if (target != null &&
        (targetRef == '__unset__' ||
            (root is QuantifiedExpr && targetRef == root.bindingName) ||
            (targetRef != null &&
                _countBindingRefs(root, targetRef) > 1))) {
      final effectiveName =
          (root is QuantifiedExpr && targetRef == root.bindingName) ||
              (targetRef != null && _countBindingRefs(root, targetRef) > 1)
          ? _nextBindingName()
          : (targetRef == '__unset__' ? _nextBindingName() : targetRef!);
      _upsertBinding(effectiveName, selector);
      _bindTargetOperand(target, operandIndex, effectiveName);
      setState(_remember);
      return;
    }
    final nameToUpdate = targetRef ?? bindingName;
    if (nameToUpdate == 'A' && _draft.condition is QuantifiedExpr) {
      _draft.condition = (_draft.condition as QuantifiedExpr).node;
    }
    _upsertBinding(nameToUpdate, selector);
    setState(_remember);
  }

  Future<void> _chooseProperty({PredicateExpr? target}) async {
    final result = await _pickFromRouter(
      '选择属性或状态',
      const PickerRequest(
        slotId: 'condition-kind',
        slotType: RuleSlotType.property,
        catalogId: 'condition_kinds',
      ),
    );
    if (result == null) return;
    final value = result.displayText;
    final ids = {
      '六神': 'spirit',
      '六亲': 'relative',
      '纳音': 'nayin_is',
      '天干': 'stem_is',
      '地支': 'branch_is',
      '五行': 'element_is',
      '爻位': 'position_is',
      '动静': 'moving_is',
      '卦象': 'trigram_is',
      '含地支': 'has_branch',
      '库逢三合': 'tomb_san_he',
      '卦位': 'rank_is',
      '缺五行': 'missing_element',
      '卦身临宫': 'guashen_palace',
      '旺衰': 'strength_is',
      '直接成立': 'always',
      '恒成立': 'always',
      '旬空': 'xun_kong',
      '月破': 'yue_po',
      '日破': 'ri_po',
      '在库': 'in_tomb',
      '已出库': 'chu_ku',
      '逢三合': 'in_san_he',
      '化绝': 'hua_jue',
      '有伏神': 'fei_fu',
      '入库于': 'ru_mu',
      '冲库': 'chong_mu',
      '出库': 'chu_mu',
      '生': 'generate',
      '克': 'wuxing_overcomes',
      '冲': 'branch_clashes',
      '合': 'branch_combines',
      '刑': 'branch_punishes',
      '害': 'branch_harms',
      '破': 'branch_breaks',
    };
    final op = ids[value];
    final old = target ?? _firstPredicate(_draft.condition);
    if (op == null || old == null) return;
    final subject = old.operands.isNotEmpty
        ? old.operands.first
        : const BindingRefOperand('A');
    const relationOps = {
      'generate',
      'wuxing_overcomes',
      'branch_clashes',
      'branch_combines',
      'branch_punishes',
      'branch_harms',
      'branch_breaks',
      'ru_mu',
      'chong_mu',
      'chu_mu',
    };
    if (relationOps.contains(op) &&
        !_draft.bindings.any((b) => b.name == 'B')) {
      _draft.bindings = [
        ..._draft.bindings,
        const RuleBinding(name: 'B', selector: DirectSelector('line/6')),
      ];
    }
    final operands = switch (op) {
      'spirit' => [subject, LiteralOperand(RuleValue.string('spirit.bai_hu'))],
      'relative' || 'tomb_san_he' => [
        subject,
        LiteralOperand(RuleValue.string('relative.parent')),
      ],
      'nayin_is' => [
        subject,
        LiteralOperand(RuleValue.string('nayin.hai_zhong_jin')),
      ],
      'position_is' => [subject, LiteralOperand(RuleValue.string('5'))],
      'moving_is' => [subject, LiteralOperand(RuleValue.string('moving'))],
      'trigram_is' => [subject, LiteralOperand(RuleValue.string('艮'))],
      'rank_is' => [subject, LiteralOperand(RuleValue.string('游魂'))],
      'missing_element' => [subject, LiteralOperand(RuleValue.string('木'))],
      'guashen_palace' => [subject, LiteralOperand(RuleValue.string('乾'))],
      'strength_is' => [subject, LiteralOperand(RuleValue.string('旺相'))],
      'stem_is' || 'branch_is' || 'element_is' || 'has_branch' => [
        subject,
        LiteralOperand(RuleValue.string('')),
      ],
      _ when relationOps.contains(op) => [
        subject,
        const BindingRefOperand('B'),
      ],
      _ => [subject],
    };
    _replaceFirst(PredicateExpr(operatorId: op, operands: operands), old);
  }

  Future<void> _chooseValue({PredicateExpr? target}) async {
    final p = target ?? _firstPredicate(_draft.condition);
    if (p == null) return;
    if (p.operands.length > 1 && p.operands[1] is BindingRefOperand) {
      final refName = (p.operands[1] as BindingRefOperand).bindingName;
      await _chooseObject(
        bindingName: refName,
        target: p,
        operandIndex: 1,
      );
      return;
    }
    if (const {
      'always',
      'xun_kong',
      'yue_po',
      'ri_po',
      'in_tomb',
      'in_san_he',
      'hua_jue',
      'chu_ku',
      'fei_fu',
    }.contains(p.operatorId)) {
      return;
    }
    if (p.operatorId == '__unset__') {
      await _chooseProperty(target: p);
      return;
    }
    final result = await _pickFromRouter(
      '选择值',
      PickerRouter.requestForPredicate(p.operatorId),
    );
    if (result == null) return;
    final operands = [...p.operands];
    if (operands.length > 1) {
      operands[1] = LiteralOperand(RuleValue.string(result.value));
    } else {
      operands.add(LiteralOperand(RuleValue.string(result.value)));
    }
    _replaceFirst(
      PredicateExpr(operatorId: p.operatorId, operands: operands),
      p,
    );
  }

  PredicateExpr? _templateConditionFor(String label) {
    const properties = {
      '六神为': ('spirit', 'six_spirits', 'spirit.bai_hu'),
      '六亲为': ('relative', 'six_relatives', 'relative.parent'),
      '纳音为': ('nayin', 'nayin', 'nayin.hai_zhong_jin'),
      '天干为': ('stem', 'stems', '丙'),
      '地支为': ('branch', 'branches', '申'),
      '五行为': ('element', 'elements', '金'),
    };
    final property = properties[label];
    if (property != null) {
      return TemplateCompilerRegistry.compile(
            TemplateInvocation(
              template: TemplateCatalog.propertyEquals,
              values: {
                'object': const ObjectSlotValue('A'),
                'property': PropertySlotValue(property.$1),
                'value': ValueSlotValue(
                  catalogId: property.$2,
                  value: property.$3,
                ),
              },
            ),
          )
          as PredicateExpr;
    }
    const states = {
      '旬空': 'xun_kong',
      '月破': 'yue_po',
      '日破': 'ri_po',
      '在库': 'in_tomb',
    };
    final state = states[label];
    if (state != null) {
      return TemplateCompilerRegistry.compile(
            TemplateInvocation(
              template: TemplateCatalog.stateHas,
              values: {
                'object': const ObjectSlotValue('A'),
                'state': StateSlotValue(state),
              },
            ),
          )
          as PredicateExpr;
    }
    const wuxing = {'生': 'generate', '克': 'controls'};
    final wuxingRelation = wuxing[label];
    if (wuxingRelation != null) {
      return TemplateCompilerRegistry.compile(
            TemplateInvocation(
              template: TemplateCatalog.wuxingRelation,
              values: {
                'objectA': const ObjectSlotValue('A'),
                'relation': RelationSlotValue(wuxingRelation),
                'objectB': const ObjectSlotValue('B'),
              },
            ),
          )
          as PredicateExpr;
    }
    const branch = {
      '冲': 'clashes',
      '合': 'combines',
      '刑': 'punishes',
      '害': 'harms',
      '破': 'breaks',
    };
    final branchRelation = branch[label];
    if (branchRelation != null) {
      return TemplateCompilerRegistry.compile(
            TemplateInvocation(
              template: TemplateCatalog.branchRelation,
              values: {
                'objectA': const ObjectSlotValue('A'),
                'relation': RelationSlotValue(branchRelation),
                'objectB': const ObjectSlotValue('B'),
              },
            ),
          )
          as PredicateExpr;
    }
    return null;
  }

  PredicateExpr _conditionFor(String label) {
    final descriptor = RuleConditionCatalog.all.firstWhere(
      (item) => item.id == label,
      orElse: () => RuleConditionCatalog.all.firstWhere(
        (item) => item.displayName == label,
      ),
    );
    final canonicalLabel = descriptor.displayName;
    final compiled = _templateConditionFor(canonicalLabel);
    if (compiled != null) return compiled;
    // Legacy-only conditions remain here; the four E1 template families are
    // compiled above through TemplateInvocation and TemplateCompilerRegistry.
    final values = <String, List<RuleOperand>>{
      '恒成立': [const BindingRefOperand('A')],
      '爻位为': [const BindingRefOperand('A'), LiteralOperand(RuleValue.string('5'))],
      '动静为': [
        const BindingRefOperand('A'),
        LiteralOperand(RuleValue.string('moving')),
      ],
      '卦象为': [const BindingRefOperand('A'), LiteralOperand(RuleValue.string('艮'))],
      '含地支': [const BindingRefOperand('A'), LiteralOperand(RuleValue.string('午'))],
      '逢三合': [const BindingRefOperand('A')],
      '化绝': [const BindingRefOperand('A')],
      '出库态': [const BindingRefOperand('A')],
      '有伏神': [const BindingRefOperand('A')],
      '库逢三合': [
        const BindingRefOperand('A'),
        LiteralOperand(RuleValue.string('relative.officer')),
      ],
      '卦位为': [const BindingRefOperand('A'), LiteralOperand(RuleValue.string('游魂'))],
      '缺五行': [const BindingRefOperand('A'), LiteralOperand(RuleValue.string('木'))],
      '卦身临宫': [const BindingRefOperand('A'), LiteralOperand(RuleValue.string('乾'))],
      '旺衰为': [const BindingRefOperand('A'), LiteralOperand(RuleValue.string('旺相'))],
      '成结构': [LiteralOperand(RuleValue.string('sanHe.木'))],
      '入库于': [const BindingRefOperand('A'), const BindingRefOperand('B')],
      '冲库': [const BindingRefOperand('A'), const BindingRefOperand('B')],
      '出库': [
        const BindingRefOperand('A'),
        const BindingRefOperand('B'),
        const BindingRefOperand('C'),
      ],
      '有标签': [
        const BindingRefOperand('A'),
        LiteralOperand(RuleValue.string('shensha')),
        LiteralOperand(RuleValue.string('shensha.custom.my_rule')),
      ],
    };
    final ids = {
      '恒成立': 'always',
      '爻位为': 'position_is',
      '动静为': 'moving_is',
      '卦象为': 'trigram_is',
      '含地支': 'has_branch',
      '逢三合': 'in_san_he',
      '化绝': 'hua_jue',
      '已出库': 'chu_ku',
      '有伏神': 'fei_fu',
      '库逢三合': 'tomb_san_he',
      '卦位为': 'rank_is',
      '缺五行': 'missing_element',
      '卦身临宫': 'guashen_palace',
      '旺衰为': 'strength_is',
      '成结构': 'structure_formed',
      '入库于': 'ru_mu',
      '冲库': 'chong_mu',
      '出库': 'chu_mu',
      '有标签': 'has_tag',
    };
    return PredicateExpr(
      operatorId: ids[canonicalLabel]!,
      operands: values[canonicalLabel]!,
    );
  }

  Future<void> _addCondition() async {
    const customBlank = '空白积木（逐个拼接）';
    const customObjectOnly = '仅选对象（如：五爻）';
    final catalogLabels = RuleConditionCatalog.all
        .map((item) => item.displayName)
        .toList();
    final insertAt = catalogLabels.length >= 5 ? 5 : catalogLabels.length;
    catalogLabels.insertAll(insertAt, [customBlank, customObjectOnly]);
    final label = await _pick('添加条件', catalogLabels);
    if (label == null) return;
    late final PredicateExpr added;
    if (label == customBlank) {
      added = const PredicateExpr(
        operatorId: '__unset__',
        operands: [BindingRefOperand('__unset__')],
      );
    } else if (label == customObjectOnly) {
      final picked = await _pickFromRouter(
        '选择对象',
        const PickerRequest(
          slotId: 'object',
          slotType: RuleSlotType.object,
          catalogId: 'object_choices',
        ),
      );
      if (picked == null) return;
      final selector = picked.value.startsWith('dynamic.')
          ? DynamicBindingSelector(selectorId: picked.value)
          : DirectSelector(picked.value);
      final current = _draft.condition;
      final isEmptyRoot =
          current == null ||
          (current is AllExpr && current.nodes.isEmpty) ||
          (current is AnyExpr && current.nodes.isEmpty);
      final bindingName = isEmptyRoot ? 'A' : _nextBindingName();
      _upsertBinding(bindingName, selector);
      added = PredicateExpr(
        operatorId: 'always',
        operands: [BindingRefOperand(bindingName)],
      );
    } else {
      added = _conditionFor(
        RuleConditionCatalog.all
            .firstWhere((item) => item.displayName == label)
            .id,
      );
    }
    if (added.operands.any(
          (operand) =>
              operand is BindingRefOperand && operand.bindingName == 'B',
        ) &&
        !_draft.bindings.any((binding) => binding.name == 'B')) {
      _draft.bindings = [
        ..._draft.bindings,
        const RuleBinding(name: 'B', selector: DirectSelector('line/6')),
      ];
    }
    if (added.operands.any(
          (operand) =>
              operand is BindingRefOperand && operand.bindingName == 'C',
        ) &&
        !_draft.bindings.any((binding) => binding.name == 'C')) {
      _draft.bindings = [
        ..._draft.bindings,
        const RuleBinding(name: 'C', selector: DirectSelector('line/1')),
      ];
    }
    final current = _draft.condition!;
    if (current is QuantifiedExpr) {
      final inner = current.node;
      final nextNodes = inner is AllExpr
          ? [...inner.nodes, added]
          : inner is AnyExpr
          ? [...inner.nodes, added]
          : [inner, added];
      _draft.condition = QuantifiedExpr(
        bindingName: current.bindingName,
        selector: current.selector,
        kind: current.kind,
        count: current.count,
        node: inner is AnyExpr ? AnyExpr(nextNodes) : AllExpr(nextNodes),
      );
    } else if (current is AnyExpr) {
      _draft.condition = AnyExpr([...current.nodes, added]);
    } else if (current is AllExpr) {
      _draft.condition = current.nodes.isEmpty
          ? added
          : AllExpr([...current.nodes, added]);
    } else {
      _draft.condition = AllExpr([current, added]);
    }
    if (_draft.actions.isEmpty) _cursorSection = 'action';
    setState(_remember);
  }

  void _toggleJoiner() {
    RuleExpr swap(RuleExpr expr) {
      if (expr is AllExpr) return AnyExpr(expr.nodes);
      if (expr is AnyExpr) return AllExpr(expr.nodes);
      if (expr is QuantifiedExpr) {
        return QuantifiedExpr(
          bindingName: expr.bindingName,
          selector: expr.selector,
          kind: expr.kind,
          count: expr.count,
          node: swap(expr.node),
        );
      }
      return expr;
    }

    _draft.condition = swap(_draft.condition!);
    setState(_remember);
  }

  bool get _hasMultipleConditions {
    final c = _draft.condition;
    final inner = c is QuantifiedExpr ? c.node : c;
    return (inner is AllExpr && inner.nodes.length > 1) ||
        (inner is AnyExpr && inner.nodes.length > 1);
  }

  bool get _isAnyLogic {
    final c = _draft.condition;
    final inner = c is QuantifiedExpr ? c.node : c;
    return inner is AnyExpr;
  }

  void _deleteSpecificCondition(PredicateExpr target) {
    _draft.condition = RuleExprEditorOps.removeExpr(_draft.condition!, target);
    _cursorSection = 'condition';
    setState(_remember);
  }

  Future<void> _addNestedGroup() async {
    _unfocus();
    final mode = await _pick('添加嵌套条件组（若）', const ['全部满足（且）', '任一满足（或）']);
    if (mode == null) return;
    final first = _conditionFor('六神为');
    final group = mode.contains('或') ? AnyExpr([first]) : AllExpr([first]);
    final current = _draft.condition!;
    if (current is QuantifiedExpr) {
      final inner = current.node;
      final nextNodes = inner is AllExpr
          ? [...inner.nodes, group]
          : inner is AnyExpr
          ? [...inner.nodes, group]
          : [inner, group];
      _draft.condition = QuantifiedExpr(
        bindingName: current.bindingName,
        selector: current.selector,
        kind: current.kind,
        count: current.count,
        node: inner is AnyExpr ? AnyExpr(nextNodes) : AllExpr(nextNodes),
      );
    } else if (current is AnyExpr) {
      _draft.condition = AnyExpr([...current.nodes, group]);
    } else if (current is AllExpr) {
      _draft.condition = current.nodes.isEmpty
          ? group
          : AllExpr([...current.nodes, group]);
    } else {
      _draft.condition = AllExpr([current, group]);
    }
    setState(_remember);
  }

  void _addParallelBranch() {
    _unfocus();
    final title = _titleController.text.trim().isEmpty
        ? '新规则'
        : _titleController.text.trim();
    final base = _newRule(title: title);
    setState(() {
      _branches.add(RuleEditorDraft.fromDefinition(base));
      _activeBranchIndex = _branches.length - 1;
      _cursorSection = 'condition';
      _remember();
    });
  }

  void _removeParallelBranch(int branchIndex) {
    _unfocus();
    if (_branches.length <= 1) return;
    setState(() {
      _branches.removeAt(branchIndex);
      if (_activeBranchIndex >= _branches.length) {
        _activeBranchIndex = _branches.length - 1;
      }
      _remember();
    });
  }

  Future<void> _editJoiner(VisualToken token, int branchIndex) async {
    _activeBranchIndex = branchIndex;
    final targetExpr = token.expr;
    if (targetExpr == null) return;
    final action = await _pick('调整连接与逻辑', const [
      '设为 且（同时满足）',
      '设为 或（满足其一）',
      '切换 非（否定此条件）',
      '包成嵌套「若」条件组',
    ]);
    if (action == null) return;
    if (action.startsWith('设为 且')) {
      _draft.condition = RuleExprEditorOps.setJoinerBefore(
        _draft.condition!,
        targetExpr,
        false,
      );
    } else if (action.startsWith('设为 或')) {
      _draft.condition = RuleExprEditorOps.setJoinerBefore(
        _draft.condition!,
        targetExpr,
        true,
      );
    } else if (action.startsWith('切换 非')) {
      _draft.condition = RuleExprEditorOps.toggleNot(
        _draft.condition!,
        targetExpr,
      );
    } else if (action.startsWith('包成嵌套')) {
      _draft.condition = RuleExprEditorOps.wrapInGroup(
        _draft.condition!,
        targetExpr,
      );
    }
    setState(_remember);
  }

  void _deleteToken(VisualToken token, int branchIndex) {
    _unfocus();
    _activeBranchIndex = branchIndex;
    if (token.kind == VisualTokenKind.keyword) {
      if (token.text == '非' && token.expr is NotExpr) {
        _draft.condition = RuleExprEditorOps.unwrapNot(
          _draft.condition!,
          token.expr as NotExpr,
        );
        setState(_remember);
        return;
      }
      if ((token.text == '且' || token.text == '或' || token.text == '若') &&
          token.expr != null) {
        _draft.condition = RuleExprEditorOps.removeExpr(
          _draft.condition!,
          token.expr!,
        );
        setState(_remember);
        return;
      }
    }
    if (token.kind == VisualTokenKind.object &&
        token.expr is QuantifiedExpr &&
        token.predicate == null) {
      _draft.condition = RuleExprEditorOps.unwrapQuantifier(
        _draft.condition!,
        token.expr as QuantifiedExpr,
      );
      setState(_remember);
      return;
    }
    if (token.predicate != null) {
      final p = token.predicate!;
      if (p.operatorId == 'structure_formed' &&
          (token.kind == VisualTokenKind.object ||
              token.kind == VisualTokenKind.property)) {
        _deleteSpecificCondition(p);
        return;
      }
      if (token.kind == VisualTokenKind.object) {
        if (p.operands.isNotEmpty &&
            p.operands.first is BindingRefOperand &&
            (p.operands.first as BindingRefOperand).bindingName == '__unset__') {
          _deleteSpecificCondition(p);
          return;
        }
        final nextOps = p.operands.isEmpty
            ? [const BindingRefOperand('__unset__')]
            : [const BindingRefOperand('__unset__'), ...p.operands.skip(1)];
        _replaceFirst(
          PredicateExpr(operatorId: p.operatorId, operands: nextOps),
          p,
        );
        return;
      }
      if (token.kind == VisualTokenKind.property ||
          token.kind == VisualTokenKind.operator) {
        if (p.operatorId == '__unset__') {
          _deleteSpecificCondition(p);
          return;
        }
        _replaceFirst(
          PredicateExpr(
            operatorId: '__unset__',
            operands: p.operands.isEmpty ? const [] : [p.operands.first],
          ),
          p,
        );
        return;
      }
      if (token.kind == VisualTokenKind.value) {
        final hasEmpty =
            p.operands.length > 1 &&
            p.operands[1] is LiteralOperand &&
            ((p.operands[1] as LiteralOperand).value.value?.toString() ?? '')
                .isEmpty;
        if (hasEmpty) {
          _deleteSpecificCondition(p);
          return;
        }
        final nextOps = [
          if (p.operands.isNotEmpty) p.operands.first,
          LiteralOperand(RuleValue.string('')),
        ];
        _replaceFirst(
          PredicateExpr(operatorId: p.operatorId, operands: nextOps),
          p,
        );
        return;
      }
    }
    if (token.actionIndex != null) {
      final idx = token.actionIndex!;
      if (idx < 0 || idx >= _draft.actions.length) return;
      if (token.kind == VisualTokenKind.resultType) {
        _deleteSpecificAction(idx);
        return;
      }
      if (token.kind == VisualTokenKind.resultValue) {
        final action = _draft.actions[idx];
        final isEmpty =
            (action is TagAction &&
                (action.tagId.isEmpty || action.tagId == '__unset__')) ||
            (action is DeriveAction &&
                (action.factKey.isEmpty || action.factKey == '__unset__'));
        if (isEmpty) {
          _deleteSpecificAction(idx);
          return;
        }
        final updated = [..._draft.actions];
        if (action is TagAction) {
          updated[idx] = TagAction(
            categoryId: action.categoryId,
            tagId: '__unset__',
            subjectBinding: action.subjectBinding,
          );
        } else if (action is DeriveAction) {
          updated[idx] = DeriveAction(
            targetBinding: action.targetBinding,
            factKey: '__unset__',
          );
        } else {
          _deleteSpecificAction(idx);
          return;
        }
        _draft.actions = updated;
        setState(_remember);
      }
    }
  }

  void _deleteSpecificAction(int index) {
    if (index < 0 || index >= _draft.actions.length) return;
    final next = [..._draft.actions]..removeAt(index);
    _draft.actions = next;
    _cursorSection = 'action';
    setState(_remember);
  }

  Future<void> _chooseResultType({bool append = false}) async {
    final type = await _pick('选择结果类型', const ['取象', '标签', '状态', '记录结果']);
    if (type == null) return;
    final content = append || _draft.actions.isEmpty
        ? ''
        : _actionContent(_draft.actions.first);
    RuleAction action;
    if (type == '取象') {
      action = TagAction(
        categoryId: 'image',
        tagId: content,
        subjectBinding: 'A',
      );
    } else if (type == '标签') {
      action = TagAction(
        categoryId: 'common',
        tagId: content,
        subjectBinding: 'A',
      );
    } else if (type == '状态') {
      action = DeriveAction(targetBinding: 'A', factKey: content);
    } else if (type == '记录结果') {
      action = RecordAction(
        recordType: 'custom',
        content: {'text': RuleValue.string(content)},
      );
    } else {
      action = const TagAction(
        categoryId: 'common',
        tagId: 'custom',
        subjectBinding: 'A',
      );
    }
    if (append) {
      _draft.actions = [..._draft.actions, action];
    } else if (_draft.actions.isEmpty) {
      _draft.actions = [action];
    } else {
      _draft.actions = [action, ..._draft.actions.skip(1)];
    }
    setState(_remember);
  }

  String _actionContent(RuleAction action) {
    if (action is TagAction) return action.tagId;
    if (action is DeriveAction) return action.factKey;
    if (action is StructureAction) return action.structureId;
    return (action as RecordAction).content['text']?.value?.toString() ?? '';
  }

  Future<void> _chooseResultValue(int index) async {
    if (index < 0 || index >= _draft.actions.length) return;
    final current = _actionContent(_draft.actions[index]);
    final value = await showRuleTextInputDialog(
      context,
      title: '填写结果内容',
      initialValue: current,
      hintText: '例如：道路、丁字路、桥',
      helperText: RuleMappingTable.imageFor(current),
    );
    if (value == null || value.isEmpty) return;
    final old = _draft.actions[index];
    final type = old is TagAction
        ? (old.categoryId == 'image' ? '取象' : '标签')
        : old is DeriveAction
        ? '状态'
        : '记录结果';
    final action = type == '取象'
        ? TagAction(categoryId: 'image', tagId: value, subjectBinding: 'A')
        : type == '标签'
        ? TagAction(categoryId: 'common', tagId: value, subjectBinding: 'A')
        : type == '状态'
        ? DeriveAction(targetBinding: 'A', factKey: value)
        : RecordAction(
            recordType: 'custom',
            content: {'text': RuleValue.string(value)},
          );
    _draft.actions = [..._draft.actions]..[index] = action;
    setState(_remember);
  }

  Future<void> _addCustomShenSha() async {
    final created = await showCustomShenShaDialog(context);
    if (created == null) return;
    await _customShenShaStore.addOrUpdate(
      CustomShenShaDefinition(
        id: created.id,
        name: created.name,
        description: created.description,
      ),
    );
    if (mounted) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('自定义神煞已保存')));
    }
  }

  Future<void> _addQuantifier() async {
    final kind = await _pick('选择范围条件', const ['任一', '全部', '不存在', '至少', '恰好']);
    if (kind == null) return;
    if (!mounted) return;
    var count = 1;
    if (kind == '至少' || kind == '恰好') {
      final controller = TextEditingController(text: '1');
      final value = await showDialog<int>(
        context: context,
        builder: (context) => AlertDialog(
          title: Text('$kind几个发动之爻'),
          content: TextField(
            controller: controller,
            keyboardType: TextInputType.number,
            decoration: const InputDecoration(labelText: '数量'),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('取消'),
            ),
            FilledButton(
              onPressed: () =>
                  Navigator.pop(context, int.tryParse(controller.text)),
              child: const Text('确定'),
            ),
          ],
        ),
      );
      if (value == null || value < 1) return;
      count = value;
    }
    final quantifier = switch (kind) {
      '任一' => QuantifierKind.any,
      '全部' => QuantifierKind.all,
      '不存在' => QuantifierKind.none,
      '至少' => QuantifierKind.atLeast,
      _ => QuantifierKind.exactly,
    };
    final current = _draft.condition!;
    if (current is QuantifiedExpr) {
      _draft.condition = QuantifiedExpr(
        bindingName: current.bindingName,
        selector: const DynamicBindingSelector(
          selectorId: 'dynamic.line.moving',
        ),
        kind: quantifier,
        count: count,
        node: current.node,
      );
    } else {
      _draft.condition = QuantifiedExpr(
        bindingName: 'moving',
        selector: const DynamicBindingSelector(
          selectorId: 'dynamic.line.moving',
        ),
        kind: quantifier,
        count: count,
        node: current,
      );
    }
    setState(_remember);
  }

  Future<void> _showJson() async {
    final controller = TextEditingController(
      text: PortableRuleCodec.encodeText(_definition),
    );
    await showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('AST JSON'),
        content: SizedBox(
          width: 600,
          child: TextField(controller: controller, maxLines: 14),
        ),
        actions: [
          TextButton(
            onPressed: () =>
                Clipboard.setData(ClipboardData(text: controller.text)),
            child: const Text('复制'),
          ),
          TextButton(
            onPressed: () {
              try {
                _restore(PortableRuleCodec.decodeText(controller.text));
                Navigator.pop(context);
              } catch (e) {
                ScaffoldMessenger.of(
                  context,
                ).showSnackBar(SnackBar(content: Text('$e')));
              }
            },
            child: const Text('导入'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('关闭'),
          ),
        ],
      ),
    );
  }

  bool _isBranchIncomplete(RuleEditorDraft draft) {
    final c = draft.condition;
    final noCondition = c == null ||
        (c is AllExpr && c.nodes.isEmpty) ||
        (c is AnyExpr && c.nodes.isEmpty);
    return noCondition || draft.actions.isEmpty;
  }

  bool get _isRuleIncomplete => _branches.any(_isBranchIncomplete);

  bool get _hasUnsetPlaceholders => _branches.any(
    (b) => RuleExprEditorOps.hasUnsetPlaceholder(b.condition, b.actions),
  );

  Future<void> _save() async {
    _unfocus();
    if (_isRuleIncomplete) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('请先为每个分支添加至少一个条件和结果')));
      return;
    }
    if (_hasUnsetPlaceholders) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('还有未选完的积木占位，请点击补充或删除')));
      return;
    }
    try {
      final corpus = [...CommonRuleCorpus.v1(), ...ExamRuleCorpus.v1()];
      final title = _titleController.text.trim().isEmpty
          ? '新规则'
          : _titleController.text.trim();
      final primaryId = _branches[0].ruleId;
      final savedIds = <String>{};
      RuleDefinition? primarySaved;
      for (var i = 0; i < _branches.length; i++) {
        final b = _branches[i];
        b.title = title;
        if (i == 0) {
          b.ruleId = primaryId;
          b.provenance = b.provenance.startsWith('branch_of:')
              ? 'user'
              : b.provenance;
        } else {
          b.ruleId = RuleId('${primaryId.id}__b${i + 1}');
          b.provenance = 'branch_of:${primaryId.id}';
        }
        final def = b.toDefinition();
        await widget.service.save(def, corpus);
        savedIds.add(def.ruleId.id);
        if (i == 0) primarySaved = def;
      }
      for (final oldId in _initialBranchIds) {
        if (!savedIds.contains(oldId)) {
          await widget.service.store.delete(RuleId(oldId));
        }
      }
      if (primarySaved != null && widget.onSavedRule != null) {
        widget.onSavedRule!(primarySaved);
      }
      if (mounted) Navigator.pop(context);
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('规则未保存：$error')));
    }
  }

  void _testRule() {
    _unfocus();
    if (_isRuleIncomplete) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('请先添加至少一个条件和结果再测试')));
      return;
    }
    if (_hasUnsetPlaceholders) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('还有未选完的积木占位，请点击补充或删除')));
      return;
    }
    final hexagramCase = _testCase;
    if (hexagramCase == null) {
      _chooseTestCase();
      return;
    }
    _openTestResult(hexagramCase);
  }

  Future<void> _chooseTestCase() async {
    final repository = widget.caseRepository ?? await JsonCaseRepository.open();
    final page = await repository.list(const CaseQuery(limit: 20));
    if (!mounted) return;
    if (page.items.isEmpty) {
      await showDialog<void>(
        context: context,
        builder: (_) => const AlertDialog(
          title: Text('暂无可用于测试的卦例'),
          content: Text('规则测试需要真实卦象事实，请先创建一个卦例。'),
        ),
      );
      return;
    }
    final selected = await showModalBottomSheet<CaseRecord>(
      context: context,
      showDragHandle: true,
      builder: (_) => SafeArea(
        child: ListView(
          shrinkWrap: true,
          children: [
            const ListTile(title: Text('选择测试卦例')),
            for (final record in page.items)
              ListTile(
                title: Text(record.subjectDisplay),
                subtitle: Text(
                  '${record.snapshot.originalHexagramName} · ${record.snapshot.castingTime.toLocal().toString().split('.').first}',
                ),
                onTap: () => Navigator.pop(context, record),
              ),
          ],
        ),
      ),
    );
    if (!mounted || selected == null) return;
    setState(() => _testCase = selected.toHexagramCase());
    _openTestResult(_testCase!);
  }

  void _openTestResult(HexagramCase hexagramCase) {
    late final FactSnapshot snapshot;
    try {
      snapshot = CanonicalFactSnapshotBuilder.build(hexagramCase);
    } catch (error) {
      showDialog<void>(
        context: context,
        builder: (_) => AlertDialog(
          title: const Text('测试卦例数据不完整'),
          content: Text('$error'),
        ),
      );
      return;
    }
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => RuleTestResultPage(
          rule: _definition,
          snapshot: snapshot,
          testCase: hexagramCase,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final branchLines = [
      for (final b in _branches) _renderer.render(b.toDefinition()),
    ];
    final totalLines = branchLines.fold<int>(0, (s, l) => s + l.length);
    return Scaffold(
      appBar: AppBar(
        toolbarHeight: 54,
        elevation: 0,
        scrolledUnderElevation: 0,
        surfaceTintColor: Colors.transparent,
        centerTitle: true,
        shape: const Border(bottom: BorderSide(color: CastingTokens.divider)),
        title: const Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              '规则编辑器',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w700,
                color: CastingTokens.textPrimary,
                height: 1.15,
              ),
            ),
            SizedBox(height: 1),
            Text(
              '可视化积木 · 自动排版',
              style: TextStyle(
                fontSize: 9.5,
                fontWeight: FontWeight.w400,
                color: CastingTokens.textMuted,
                height: 1.2,
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            onPressed: _historyIndex > 0 ? _undo : null,
            tooltip: '撤销',
            icon: Icon(
              Icons.undo_rounded,
              size: 20,
              color: _historyIndex > 0
                  ? CastingTokens.textBody
                  : const Color(0xFFB8C5BF),
            ),
          ),
          IconButton(
            onPressed: _historyIndex < _history.length - 1 ? _redo : null,
            tooltip: '重做',
            icon: Icon(
              Icons.redo_rounded,
              size: 20,
              color: _historyIndex < _history.length - 1
                  ? CastingTokens.textBody
                  : const Color(0xFFB8C5BF),
            ),
          ),
          IconButton(
            onPressed: _showJson,
            tooltip: 'AST JSON',
            icon: const Icon(
              Icons.data_object,
              size: 20,
              color: CastingTokens.textBody,
            ),
          ),
        ],
      ),
      body: GestureDetector(
        behavior: HitTestBehavior.translucent,
        onTap: _unfocus,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(14, 12, 14, 20),
          children: [
          const Padding(
            padding: EdgeInsets.only(bottom: 6),
            child: Text(
              '规则名称',
              style: TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w700,
                color: CastingTokens.textSecondary,
              ),
            ),
          ),
          TextFormField(
            controller: _titleController,
            focusNode: _titleFocusNode,
            style: const TextStyle(
              fontSize: 14.5,
              fontWeight: FontWeight.w600,
              color: CastingTokens.textPrimary,
            ),
            decoration: InputDecoration(
              hintText: '输入规则名称',
              filled: true,
              fillColor: CastingTokens.surface,
              isDense: true,
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 14,
                vertical: 12,
              ),
              suffixIcon: Padding(
                padding: const EdgeInsets.only(right: 10),
                child: Center(
                  widthFactor: 1,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: CastingTokens.completeSurface,
                      borderRadius: BorderRadius.circular(6),
                      border: Border.all(color: CastingTokens.completeBorder),
                    ),
                    child: Text(
                      _draft.stage.name == 'tag' ? '取象阶段' : '状态阶段',
                      style: const TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                        color: CastingTokens.accent,
                      ),
                    ),
                  ),
                ),
              ),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10),
                borderSide: const BorderSide(color: CastingTokens.border),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10),
                borderSide: const BorderSide(color: CastingTokens.border),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10),
                borderSide: const BorderSide(
                  color: CastingTokens.accentBorder,
                  width: 1.4,
                ),
              ),
            ),
            onChanged: (value) => _draft.title = value,
          ),
          const SizedBox(height: 16),
          const Row(
            children: [
              Text(
                '可视化规则',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: CastingTokens.textSecondary,
                ),
              ),
              Spacer(),
              Text(
                '点击彩色胶囊直接修改',
                style: TextStyle(fontSize: 10.5, color: CastingTokens.textMuted),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Container(
            decoration: BoxDecoration(
              color: CastingTokens.surface,
              border: Border.all(color: CastingTokens.border),
              borderRadius: BorderRadius.circular(12),
            ),
            clipBehavior: Clip.antiAlias,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 8,
                  ),
                  decoration: const BoxDecoration(
                    color: CastingTokens.surfaceSoft,
                    border: Border(
                      bottom: BorderSide(color: CastingTokens.divider),
                    ),
                  ),
                  child: Row(
                    children: [
                      Text(
                        '行号与缩进自动生成 · 共 $totalLines 行',
                        style: const TextStyle(
                          fontSize: 10.5,
                          color: CastingTokens.textSecondary,
                        ),
                      ),
                      const Spacer(),
                      if (_hasMultipleConditions)
                        GestureDetector(
                          onTap: () {
                            _unfocus();
                            _toggleJoiner();
                          },
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: CastingTokens.accentSurface,
                              borderRadius: BorderRadius.circular(5),
                              border: Border.all(
                                color: CastingTokens.accentBorder,
                              ),
                            ),
                            child: Text(
                              _isAnyLogic ? '整组：或 ⇄ 且' : '整组：且 ⇄ 或',
                              style: const TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.w700,
                                color: CastingTokens.accent,
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 10),
                  child: Column(
                    children: [
                      for (var bIdx = 0, lineNum = 1;
                          bIdx < branchLines.length;
                          bIdx++) ...[
                        if (bIdx > 0)
                          const Padding(
                            padding: EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 6,
                            ),
                            child: Divider(
                              height: 1,
                              color: CastingTokens.divider,
                            ),
                          ),
                        for (var i = 0; i < branchLines[bIdx].length; i++) ...[
                          Builder(
                            builder: (_) {
                              final currentLine = branchLines[bIdx][i];
                              final displayNum = lineNum++;
                              final isBranchEmptyCond =
                                  _branches[bIdx].condition == null ||
                                  (_branches[bIdx].condition is AllExpr &&
                                      (_branches[bIdx].condition as AllExpr)
                                          .nodes
                                          .isEmpty) ||
                                  (_branches[bIdx].condition is AnyExpr &&
                                      (_branches[bIdx].condition as AnyExpr)
                                          .nodes
                                          .isEmpty);
                              return Column(
                                children: [
                                  _VisualLine(
                                    number: displayNum,
                                    line: currentLine,
                                    canDeleteBranchHeader:
                                        _branches.length > 1 &&
                                        currentLine.tokens.isNotEmpty &&
                                        currentLine.tokens.first.text == '若' &&
                                        currentLine.tokens.first.expr == null,
                                    onDeleteBranch: () =>
                                        _removeParallelBranch(bIdx),
                                    onTokenDelete: (token) =>
                                        _deleteToken(token, bIdx),
                                    onTokenTap: (token) {
                                      _unfocus();
                                      setState(() => _activeBranchIndex = bIdx);
                                      if (token.kind ==
                                          VisualTokenKind.keyword) {
                                        if (token.text == '若') {
                                          setState(
                                            () => _cursorSection = 'condition',
                                          );
                                          return;
                                        }
                                        if (token.text == '则') {
                                          setState(
                                            () => _cursorSection = 'action',
                                          );
                                          return;
                                        }
                                        if (token.text == '且' ||
                                            token.text == '或') {
                                          _editJoiner(token, bIdx);
                                          return;
                                        }
                                        if (token.text == '非' &&
                                            token.expr is NotExpr) {
                                          _draft.condition =
                                              RuleExprEditorOps.unwrapNot(
                                                _draft.condition!,
                                                token.expr as NotExpr,
                                              );
                                          setState(_remember);
                                          return;
                                        }
                                      }
                                      if (token.kind ==
                                          VisualTokenKind.object) {
                                        _chooseObject(
                                          target: token.predicate,
                                          expr: token.expr,
                                        );
                                      }
                                      if (token.kind ==
                                              VisualTokenKind.property ||
                                          token.kind ==
                                              VisualTokenKind.operator) {
                                        _chooseProperty(
                                          target: token.predicate,
                                        );
                                      }
                                      if (token.kind == VisualTokenKind.value) {
                                        _chooseValue(target: token.predicate);
                                      }
                                      if (token.kind ==
                                          VisualTokenKind.resultType) {
                                        _chooseResultType();
                                      }
                                      if (token.kind ==
                                              VisualTokenKind.resultValue &&
                                          token.actionIndex != null) {
                                        _chooseResultValue(token.actionIndex!);
                                      }
                                    },
                                  ),
                                  if (currentLine.tokens.isNotEmpty &&
                                      currentLine.tokens.first.text == '若' &&
                                      currentLine.tokens.first.expr == null &&
                                      isBranchEmptyCond)
                                    _CursorInsertRow(
                                      label: '点击添加条件',
                                      active: _activeBranchIndex == bIdx &&
                                          _cursorSection == 'condition',
                                      onTap: () {
                                        _unfocus();
                                        setState(() {
                                          _activeBranchIndex = bIdx;
                                          _cursorSection = 'condition';
                                        });
                                        _addCondition();
                                      },
                                    ),
                                  if (currentLine.tokens.isNotEmpty &&
                                      currentLine.tokens.first.text == '则' &&
                                      _branches[bIdx].actions.isEmpty)
                                    _CursorInsertRow(
                                      label: '点击添加结果',
                                      active: _activeBranchIndex == bIdx &&
                                          _cursorSection == 'action',
                                      onTap: () {
                                        _unfocus();
                                        setState(() {
                                          _activeBranchIndex = bIdx;
                                          _cursorSection = 'action';
                                        });
                                        _chooseResultType(append: true);
                                      },
                                    ),
                                ],
                              );
                            },
                          ),
                        ],
                      ],
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 8,
                  ),
                  decoration: const BoxDecoration(
                    border: Border(
                      top: BorderSide(color: CastingTokens.divider),
                    ),
                  ),
                  child: const Text(
                    '支持撤销 / 重做（最多 30 步），支持导入导出 AST JSON',
                    style: TextStyle(
                      fontSize: 10.5,
                      color: CastingTokens.textMuted,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          const Padding(
            padding: EdgeInsets.only(bottom: 8),
            child: Text(
              '积木操作',
              style: TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w700,
                color: CastingTokens.textSecondary,
              ),
            ),
          ),
          Row(
            children: [
              Expanded(
                child: _EditorBlockButton(
                  label: '添加条件',
                  icon: Icons.add_rounded,
                  textColor: CastingTokens.accent,
                  borderColor: CastingTokens.accentBorder,
                  onTap: _addCondition,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _EditorBlockButton(
                  label: '添加范围',
                  icon: Icons.filter_alt_outlined,
                  textColor: CastingTokens.pillarTeal,
                  borderColor: CastingTokens.relationBlueBorder,
                  onTap: _addQuantifier,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _EditorBlockButton(
                  label: '嵌套若组',
                  icon: Icons.account_tree_outlined,
                  textColor: CastingTokens.pillarTeal,
                  borderColor: CastingTokens.relationBlueBorder,
                  onTap: _addNestedGroup,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: _EditorBlockButton(
                  label: '并列若则',
                  icon: Icons.splitscreen_outlined,
                  textColor: CastingTokens.accent,
                  borderColor: CastingTokens.accentBorder,
                  onTap: _addParallelBranch,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _EditorBlockButton(
                  label: '添加结果',
                  icon: Icons.add_rounded,
                  textColor: CastingTokens.accent,
                  borderColor: CastingTokens.accentBorder,
                  onTap: () => _chooseResultType(append: true),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _EditorBlockButton(
                  label: '新建神煞',
                  icon: Icons.auto_awesome_outlined,
                  textColor: CastingTokens.guaNameGold,
                  backgroundColor: const Color(0xFFFDF8EE),
                  borderColor: const Color(0xFFD9C196),
                  onTap: _addCustomShenSha,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          const Padding(
            padding: EdgeInsets.only(bottom: 8),
            child: Text(
              '测试卦例',
              style: TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w700,
                color: CastingTokens.textSecondary,
              ),
            ),
          ),
          _TestCaseSummary(testCase: _testCase, onChange: _chooseTestCase),
          const SizedBox(height: 8),
        ],
      ),
      ),
      bottomNavigationBar: Container(
        decoration: const BoxDecoration(
          color: CastingTokens.surface,
          border: Border(top: BorderSide(color: CastingTokens.divider)),
        ),
        child: SafeArea(
          top: false,
          minimum: const EdgeInsets.fromLTRB(14, 10, 14, 12),
          child: Row(
            children: [
              Expanded(
                child: SizedBox(
                  height: 40,
                  child: OutlinedButton.icon(
                    onPressed: _testRule,
                    icon: const Icon(Icons.play_arrow_rounded, size: 18),
                    label: const Text('测试规则'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: CastingTokens.accent,
                      side: const BorderSide(color: CastingTokens.accentBorder),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: SizedBox(
                  height: 40,
                  child: FilledButton.icon(
                    onPressed: _save,
                    icon: const Icon(Icons.save, size: 17),
                    label: const Text('保存'),
                    style: FilledButton.styleFrom(
                      backgroundColor: CastingTokens.accent,
                      foregroundColor: CastingTokens.surface,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _EditorBlockButton extends StatelessWidget {
  const _EditorBlockButton({
    required this.label,
    required this.icon,
    required this.textColor,
    required this.borderColor,
    required this.onTap,
    this.backgroundColor = CastingTokens.surface,
  });

  final String label;
  final IconData icon;
  final Color textColor;
  final Color borderColor;
  final Color backgroundColor;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(9),
      child: Container(
        height: 36,
        decoration: BoxDecoration(
          color: backgroundColor,
          borderRadius: BorderRadius.circular(9),
          border: Border.all(color: borderColor),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 15, color: textColor),
            const SizedBox(width: 4),
            Text(
              label,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: textColor,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TestCaseSummary extends StatelessWidget {
  const _TestCaseSummary({required this.testCase, required this.onChange});

  final HexagramCase? testCase;
  final VoidCallback onChange;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: CastingTokens.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: CastingTokens.border),
      ),
      clipBehavior: Clip.antiAlias,
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(width: 4, color: CastingTokens.pillarTeal),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(12, 11, 12, 11),
                child: testCase == null
                    ? Row(
                        children: [
                          const Expanded(
                            child: Text(
                              '请选择测试卦例（只读沙盒，不改正式记录）',
                              style: TextStyle(
                                fontSize: 12,
                                color: CastingTokens.textSecondary,
                              ),
                            ),
                          ),
                          TextButton(
                            onPressed: onChange,
                            child: const Text('选择 ›'),
                          ),
                        ],
                      )
                    : Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  testCase!.question.isEmpty
                                      ? '当前卦例'
                                      : testCase!.question,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontSize: 13.5,
                                    fontWeight: FontWeight.w700,
                                    color: CastingTokens.textPrimary,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 6),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 7,
                                  vertical: 2,
                                ),
                                decoration: BoxDecoration(
                                  color: CastingTokens.accentSurface,
                                  borderRadius: BorderRadius.circular(5),
                                  border: Border.all(
                                    color: CastingTokens.accentBorder,
                                  ),
                                ),
                                child: Text(
                                  _hexagramName(testCase!),
                                  style: const TextStyle(
                                    fontSize: 10,
                                    fontWeight: FontWeight.w700,
                                    color: CastingTokens.accent,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              GestureDetector(
                                onTap: onChange,
                                child: const Text(
                                  '更换 ›',
                                  style: TextStyle(
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w600,
                                    color: CastingTokens.accent,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          const Divider(height: 1, color: CastingTokens.divider),
                          const SizedBox(height: 6),
                          Row(
                            children: [
                              Text(
                                testCase!.createdAt
                                    .toLocal()
                                    .toString()
                                    .split('.')
                                    .first,
                                style: const TextStyle(
                                  fontSize: 11,
                                  color: CastingTokens.textSecondary,
                                ),
                              ),
                              const Spacer(),
                              const Text(
                                '只读沙盒 · 不改正式记录',
                                style: TextStyle(
                                  fontSize: 10,
                                  color: CastingTokens.textMuted,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _hexagramName(HexagramCase value) => CastingEngine.cast([
        for (final line in value.lines) line.movementType,
      ]).original.name;
}

class _VisualLine extends StatelessWidget {
  const _VisualLine({
    required this.number,
    required this.line,
    required this.onTokenTap,
    required this.onTokenDelete,
    this.canDeleteBranchHeader = false,
    this.onDeleteBranch,
  });
  final int number;
  final VisualRuleLine line;
  final ValueChanged<VisualToken> onTokenTap;
  final ValueChanged<VisualToken> onTokenDelete;
  final bool canDeleteBranchHeader;
  final VoidCallback? onDeleteBranch;

  @override
  Widget build(BuildContext context) {
    final chips = Wrap(
      spacing: 8,
      runSpacing: 8,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: line.tokens.map((token) {
        final isBranchIf =
            canDeleteBranchHeader &&
            token.kind == VisualTokenKind.keyword &&
            token.text == '若' &&
            token.expr == null;
        return _Token(
          token: token,
          onTap: () => onTokenTap(token),
          onDelete: isBranchIf
              ? onDeleteBranch
              : _isTokenDeletable(token)
              ? () => onTokenDelete(token)
              : null,
        );
      }).toList(),
    );

    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 6, 12, 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          SizedBox(
            width: 24,
            child: Text(
              '$number',
              style: const TextStyle(
                fontSize: 11,
                color: CastingTokens.textMuted,
              ),
            ),
          ),
          Expanded(
            child: Padding(
              padding: EdgeInsets.only(left: line.indent * 22.0),
              child: chips,
            ),
          ),
        ],
      ),
    );
  }

  bool _isTokenDeletable(VisualToken token) {
    if (token.kind != VisualTokenKind.keyword) return true;
    if (token.text == '且' || token.text == '或' || token.text == '非') {
      return token.expr != null;
    }
    if (token.text == '若' && token.expr != null) return true;
    return false;
  }
}

class _CursorInsertRow extends StatelessWidget {
  const _CursorInsertRow({
    required this.label,
    required this.active,
    required this.onTap,
  });

  final String label;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(36, 4, 14, 6),
      child: Align(
        alignment: Alignment.centerLeft,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(8),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
              color: active
                  ? CastingTokens.accentSurface
                  : CastingTokens.surfaceSoft,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(
                color: active
                    ? CastingTokens.accentBorder
                    : CastingTokens.border,
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (active) const _BlinkingCursor(),
                if (active) const SizedBox(width: 6),
                Text(
                  label,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: active
                        ? CastingTokens.accent
                        : CastingTokens.textSecondary,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _BlinkingCursor extends StatefulWidget {
  const _BlinkingCursor();

  @override
  State<_BlinkingCursor> createState() => _BlinkingCursorState();
}

class _BlinkingCursorState extends State<_BlinkingCursor> {
  bool _visible = true;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(milliseconds: 550), (_) {
      if (mounted) setState(() => _visible = !_visible);
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedOpacity(
      opacity: _visible ? 1.0 : 0.15,
      duration: const Duration(milliseconds: 180),
      child: Container(
        width: 2,
        height: 14,
        decoration: BoxDecoration(
          color: CastingTokens.accent,
          borderRadius: BorderRadius.circular(1),
        ),
      ),
    );
  }
}

class _Token extends StatelessWidget {
  const _Token({required this.token, required this.onTap, this.onDelete});
  final VisualToken token;
  final VoidCallback onTap;
  final VoidCallback? onDelete;

  @override
  Widget build(BuildContext context) {
    final isJoinerOrNot =
        token.kind == VisualTokenKind.keyword &&
        (token.text == '且' || token.text == '或' || token.text == '非');

    if (token.kind == VisualTokenKind.keyword && !isJoinerOrNot) {
      final header = InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(6),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 3),
          child: Text(
            token.text,
            style: const TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w700,
              color: CastingTokens.textSecondary,
            ),
          ),
        ),
      );
      if (onDelete == null) return header;
      return _wrapWithDelete(header, onDelete!);
    }

    final isPlaceholder =
        token.text.startsWith('[选择') || token.text == '[自定义填写]';

    final (Color text, Color bg, Color border) = isJoinerOrNot
        ? (
            token.text == '非'
                ? CastingTokens.relationRed
                : CastingTokens.pillarTeal,
            token.text == '非'
                ? CastingTokens.relationRedSurface
                : CastingTokens.relationBlueSurface,
            token.text == '非'
                ? CastingTokens.relationRedBorder
                : CastingTokens.relationBlueBorder,
          )
        : isPlaceholder
        ? (
            CastingTokens.guaNameGold,
            const Color(0xFFFFFBF2),
            CastingTokens.guaNameGold,
          )
        : switch (token.kind) {
            VisualTokenKind.object => (
              CastingTokens.pillarTeal,
              CastingTokens.relationBlueSurface,
              CastingTokens.relationBlueBorder,
            ),
            VisualTokenKind.value => (
              CastingTokens.guaNameGold,
              const Color(0xFFFDF8EE),
              const Color(0xFFD9C196),
            ),
            VisualTokenKind.resultType || VisualTokenKind.resultValue => (
              CastingTokens.accent,
              CastingTokens.accentSurface,
              CastingTokens.accentBorder,
            ),
            _ => (
              CastingTokens.textPrimary,
              CastingTokens.chipSurface,
              CastingTokens.border,
            ),
          };

    final chip = InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(7),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(7),
          border: Border.all(color: border),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              token.text,
              style: TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w700,
                color: text,
              ),
            ),
            const SizedBox(width: 3),
            Text(
              '▾',
              style: TextStyle(fontSize: 10, color: text.withValues(alpha: 0.7)),
            ),
          ],
        ),
      ),
    );

    if (onDelete == null) return chip;
    return _wrapWithDelete(chip, onDelete!);
  }

  Widget _wrapWithDelete(Widget child, VoidCallback onDelete) {
    return Stack(
      clipBehavior: Clip.none,
      children: [
        child,
        Positioned(
          top: -6,
          right: -5,
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: onDelete,
            child: Container(
              width: 15,
              height: 15,
              decoration: BoxDecoration(
                color: CastingTokens.surface,
                shape: BoxShape.circle,
                border: Border.all(color: CastingTokens.relationRedBorder),
              ),
              child: const Icon(
                Icons.close_rounded,
                size: 10,
                color: CastingTokens.relationRed,
              ),
            ),
          ),
        ),
      ],
    );
  }
}
