import 'dart:async';
import 'package:flutter/material.dart';
import '../../domain/cases/case_record.dart';
import '../../services/cases/case_query.dart';
import '../../services/cases/case_repository.dart';
import '../../services/cases/json_case_repository.dart';
import '../casting/casting_tokens.dart';
import 'widgets/case_archive_card.dart';

/// 卦例档案库：查询、定位和管理历史真实排盘。
class CasesPage extends StatefulWidget {
  const CasesPage({
    super.key,
    this.repository,
    this.onOpenCase,
    this.showAppBar = true,
  });
  final CaseRepository? repository;
  final ValueChanged<CaseRecord>? onOpenCase;
  final bool showAppBar;
  @override
  State<CasesPage> createState() => _CasesPageState();
}

class _CasesPageState extends State<CasesPage> {
  CaseRepository? _repository;
  final _search = TextEditingController();
  Timer? _timer;
  List<CaseRecord> _items = [];
  final _selected = <String>{};
  String _range = '全部';
  bool _favoritesOnly = false,
      _deletedOnly = false,
      _loading = true,
      _hasMore = false;
  bool _batchMode = false;
  CaseSort _sort = CaseSort.descending;

  @override
  void initState() {
    super.initState();
    _openRepository();
  }

  @override
  void dispose() {
    _timer?.cancel();
    _search.dispose();
    super.dispose();
  }

  Future<void> _openRepository() async {
    _repository = widget.repository ?? await JsonCaseRepository.open();
    await _reload();
  }

  Future<void> _reload() async {
    final repository = _repository;
    if (repository == null) return;
    if (mounted) setState(() => _loading = true);
    final result = await repository.list(_query());
    if (!mounted) return;
    setState(() {
      _items = result.items;
      _hasMore = result.hasMore;
      _selected.clear();
      _loading = false;
    });
  }

  Future<void> _loadMore() async {
    final repository = _repository;
    if (repository == null || !_hasMore) return;
    final result = await repository.list(_query(offset: _items.length));
    if (!mounted) return;
    setState(() {
      _items = [..._items, ...result.items];
      _hasMore = result.hasMore;
    });
  }

  CaseQuery _query({int offset = 0}) {
    final now = DateTime.now();
    DateTime? from;
    if (_range == '今天') from = DateTime(now.year, now.month, now.day);
    if (_range == '近 7 天') from = now.subtract(const Duration(days: 7));
    if (_range == '近 30 天') from = now.subtract(const Duration(days: 30));
    return CaseQuery(
      keyword: _search.text,
      from: from,
      to: _range == '今天'
          ? DateTime(now.year, now.month, now.day, 23, 59, 59, 999)
          : null,
      favoritesOnly: _favoritesOnly,
      deletedOnly: _deletedOnly,
      sort: _sort,
      offset: offset,
      limit: 20,
    );
  }

  void _searchChanged(String _) {
    _timer?.cancel();
    _timer = Timer(const Duration(milliseconds: 500), _reload);
  }

  Future<void> _deleteSelected() async {
    for (final id in _selected) {
      await _repository?.softDelete(id);
    }
    await _reload();
  }

  Future<void> _permanentlyDelete(CaseRecord record) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('永久删除卦例？'),
        content: const Text('删除后无法恢复排盘事实、备注和规则记录。'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('取消'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('永久删除'),
          ),
        ],
      ),
    );
    if (ok == true) {
      await _repository?.permanentlyDelete(record.id);
      await _reload();
    }
  }

  Future<void> _showActions(CaseRecord record) async {
    final action = await showModalBottomSheet<String>(
      context: context,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.folder_open_outlined),
              title: const Text('打开'),
              onTap: () => Navigator.pop(context, 'open'),
            ),
            ListTile(
              leading: Icon(record.isFavorite ? Icons.star : Icons.star_border),
              title: Text(record.isFavorite ? '取消收藏' : '收藏'),
              onTap: () => Navigator.pop(context, 'favorite'),
            ),
            ListTile(
              leading: const Icon(Icons.delete_outline),
              title: const Text('移入回收站'),
              onTap: () => Navigator.pop(context, 'archive'),
            ),
            ListTile(
              leading: const Icon(Icons.delete_forever, color: Colors.red),
              title: const Text('永久删除', style: TextStyle(color: Colors.red)),
              onTap: () => Navigator.pop(context, 'delete'),
            ),
            const Divider(height: 1),
            ListTile(
              title: const Center(child: Text('取消')),
              onTap: () => Navigator.pop(context),
            ),
          ],
        ),
      ),
    );
    if (!mounted) return;
    if (action == 'open') widget.onOpenCase?.call(record);
    if (action == 'favorite') {
      await _repository?.setFavorite(record.id, !record.isFavorite);
      await _reload();
    }
    if (action == 'archive') {
      await _repository?.softDelete(record.id);
      await _reload();
    }
    if (action == 'delete') await _permanentlyDelete(record);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: widget.showAppBar
        ? AppBar(
            title: Text(_deletedOnly ? '回收站' : '卦例'),
            actions: [
              if (!_deletedOnly)
                IconButton(
                  tooltip: _batchMode ? '退出批量模式' : '批量选择',
                  icon: Icon(
                    _batchMode ? Icons.close : Icons.check_box_outlined,
                  ),
                  onPressed: () => setState(() {
                    _batchMode = !_batchMode;
                    _selected.clear();
                  }),
                ),
              IconButton(
                tooltip: _deletedOnly ? '返回卦例' : '回收站',
                icon: Icon(
                  _deletedOnly
                      ? Icons.folder_open_outlined
                      : Icons.delete_outline,
                ),
                onPressed: () {
                  setState(() => _deletedOnly = !_deletedOnly);
                  _reload();
                },
              ),
            ],
          )
        : null,
    backgroundColor: CastingTokens.page,
    body: Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(14, 10, 14, 6),
          child: TextField(
            controller: _search,
            onChanged: _searchChanged,
            decoration: const InputDecoration(
              hintText: '搜索问事内容、卦名、时间…',
              prefixIcon: Icon(Icons.search, size: 18),
              border: OutlineInputBorder(),
              isDense: true,
            ),
          ),
        ),
        _filters(),
        _toolbar(),
        if (_batchMode && !_deletedOnly && _items.isNotEmpty) _batchBar(),
        Expanded(
          child: _loading
              ? const Center(child: CircularProgressIndicator())
              : _items.isEmpty
              ? Center(
                  child: Text(
                    _deletedOnly ? '回收站为空' : '暂无卦例',
                    style: const TextStyle(color: CastingTokens.textSecondary),
                  ),
                )
              : ListView.separated(
                  padding: const EdgeInsets.fromLTRB(14, 4, 14, 20),
                  itemCount: _items.length + (_hasMore ? 1 : 0),
                  separatorBuilder: (_, _) => const SizedBox(height: 8),
                  itemBuilder: (context, index) {
                    if (index == _items.length) {
                      return Center(
                        child: TextButton(
                          onPressed: _loadMore,
                          child: const Text('加载更多'),
                        ),
                      );
                    }
                    final record = _items[index];
                    return CaseArchiveCard(
                      record: record,
                      deleted: _deletedOnly,
                      batchMode: _batchMode,
                      selected: _selected.contains(record.id),
                      onTap: () => widget.onOpenCase?.call(record),
                      onLongPress: () => _showActions(record),
                      onMore: () => _showActions(record),
                      onSelect: (v) => setState(
                        () => v
                            ? _selected.add(record.id)
                            : _selected.remove(record.id),
                      ),
                      onFavorite: () async {
                        await _repository?.setFavorite(
                          record.id,
                          !record.isFavorite,
                        );
                        await _reload();
                      },
                      onRestore: () async {
                        await _repository?.restore(record.id);
                        await _reload();
                      },
                      onDelete: () => _permanentlyDelete(record),
                    );
                  },
                ),
        ),
      ],
    ),
  );

  Widget _filters() => SingleChildScrollView(
    scrollDirection: Axis.horizontal,
    padding: const EdgeInsets.fromLTRB(14, 2, 14, 6),
    child: Row(
      children: [
        for (final value in ['全部', '今天', '近 7 天', '近 30 天'])
          Padding(
            padding: const EdgeInsets.only(right: 6),
            child: _FilterPill(
              label: value,
              selected: _range == value,
              onTap: () {
                setState(() => _range = value);
                _reload();
              },
            ),
          ),
        _FilterPill(
          label: '★ 收藏',
          selected: _favoritesOnly,
          isGold: true,
          onTap: () {
            setState(() => _favoritesOnly = !_favoritesOnly);
            _reload();
          },
        ),
      ],
    ),
  );

  bool get _allSelected =>
      _items.isNotEmpty && _items.every((item) => _selected.contains(item.id));

  void _toggleSelectAll() => setState(() {
    if (_allSelected) {
      _selected.clear();
    } else {
      _selected.addAll(_items.map((item) => item.id));
    }
  });

  Widget _batchBar() => Padding(
    padding: const EdgeInsets.fromLTRB(14, 0, 14, 4),
    child: Row(
      children: [
        TextButton.icon(
          onPressed: _toggleSelectAll,
          icon: Icon(
            _allSelected ? Icons.deselect : Icons.select_all,
            size: 17,
          ),
          label: Text(_allSelected ? '取消全选' : '全选（${_items.length}）'),
        ),
        const Spacer(),
        if (_selected.isNotEmpty)
          TextButton.icon(
            onPressed: _deleteSelected,
            icon: const Icon(Icons.delete_outline, size: 17),
            label: Text('移入回收站（${_selected.length}）'),
          ),
      ],
    ),
  );

  Widget _toolbar() => Padding(
    padding: const EdgeInsets.fromLTRB(14, 0, 14, 6),
    child: Row(
      children: [
        Expanded(
          child: Text(
            _deletedOnly ? '回收站（${_items.length}）' : '共 ${_items.length} 条卦例',
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: CastingTokens.textSecondary,
            ),
          ),
        ),
        _ToolPill(
          label: _sort == CaseSort.descending ? '最新 ↓' : '最早 ↑',
          onTap: () {
            setState(
              () => _sort = _sort == CaseSort.descending
                  ? CaseSort.ascending
                  : CaseSort.descending,
            );
            _reload();
          },
        ),
        if (!_deletedOnly) ...[
          const SizedBox(width: 6),
          _ToolPill(
            label: _batchMode ? '完成' : '批量',
            active: _batchMode,
            onTap: () => setState(() {
              _batchMode = !_batchMode;
              _selected.clear();
            }),
          ),
        ],
        const SizedBox(width: 6),
        _ToolPill(
          label: _deletedOnly ? '返回卦例' : '回收站',
          active: _deletedOnly,
          onTap: () {
            setState(() {
              _deletedOnly = !_deletedOnly;
              _batchMode = false;
              _selected.clear();
            });
            _reload();
          },
        ),
      ],
    ),
  );
}

class _FilterPill extends StatelessWidget {
  const _FilterPill({
    required this.label,
    required this.selected,
    required this.onTap,
    this.isGold = false,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;
  final bool isGold;

  @override
  Widget build(BuildContext context) {
    final activeBg = isGold ? const Color(0xFFFDF8EE) : CastingTokens.accent;
    final activeBorder = isGold
        ? const Color(0xFFD9C196)
        : CastingTokens.accent;
    final activeText = isGold
        ? CastingTokens.guaNameGold
        : CastingTokens.surface;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        height: 28,
        padding: const EdgeInsets.symmetric(horizontal: 12),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: selected ? activeBg : CastingTokens.surface,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: selected ? activeBorder : CastingTokens.border,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 11,
            fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
            color: selected
                ? activeText
                : (isGold
                      ? CastingTokens.guaNameGold
                      : CastingTokens.textBody),
          ),
        ),
      ),
    );
  }
}

class _ToolPill extends StatelessWidget {
  const _ToolPill({
    required this.label,
    required this.onTap,
    this.active = false,
  });

  final String label;
  final VoidCallback onTap;
  final bool active;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        height: 24,
        padding: const EdgeInsets.symmetric(horizontal: 10),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: active ? CastingTokens.accentSurface : CastingTokens.surface,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: active ? CastingTokens.accentBorder : CastingTokens.border,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 10.5,
            fontWeight: FontWeight.w600,
            color: active
                ? CastingTokens.accent
                : CastingTokens.textSecondary,
          ),
        ),
      ),
    );
  }
}
