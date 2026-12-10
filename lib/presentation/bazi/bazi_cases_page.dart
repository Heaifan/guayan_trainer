import 'package:flutter/material.dart';

import '../../domain/bazi/bazi_models.dart';
import '../../domain/di_zhi.dart';
import '../../domain/tian_gan.dart';
import '../../services/bazi/bazi_case_record.dart';
import '../../services/bazi/bazi_case_repository.dart';
import '../../theme/wuxing_colors.dart';
import '../casting/casting_tokens.dart';
import 'widgets/bazi_app_bar.dart';

enum _CasesFilter { all, favorites, male, female }

/// 八字命例档案管理页（对齐 `docs/bazi_cases_ui_design.svg`）。
class BaziCasesPage extends StatefulWidget {
  const BaziCasesPage({
    super.key,
    required this.repository,
    required this.onOpenCase,
    this.modeSwitch,
    this.refreshTick = 0,
    this.onChanged,
  });

  final BaziCaseRepository? repository;
  final ValueChanged<BaziCaseRecord> onOpenCase;
  final Widget? modeSwitch;
  final int refreshTick;
  final VoidCallback? onChanged;

  @override
  State<BaziCasesPage> createState() => _BaziCasesPageState();
}

class _BaziCasesPageState extends State<BaziCasesPage> {
  final TextEditingController _searchCtrl = TextEditingController();
  _CasesFilter _filter = _CasesFilter.all;
  List<BaziCaseRecord> _items = const [];

  @override
  void initState() {
    super.initState();
    _reload();
  }

  @override
  void didUpdateWidget(covariant BaziCasesPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.repository != widget.repository ||
        oldWidget.refreshTick != widget.refreshTick) {
      _reload();
    }
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _reload() async {
    final repo = widget.repository;
    if (repo == null) return;
    final list = await repo.list(
      keyword: _searchCtrl.text,
      favoritesOnly: _filter == _CasesFilter.favorites,
    );
    final filtered = switch (_filter) {
      _CasesFilter.male =>
        list.where((e) => e.input.gender == BaziGender.male).toList(),
      _CasesFilter.female =>
        list.where((e) => e.input.gender == BaziGender.female).toList(),
      _ => list,
    };
    if (mounted) setState(() => _items = filtered);
  }

  Widget _coloredPillars(String summary) {
    final parts = summary.split(' ').where((s) => s.length >= 2).toList();
    if (parts.isEmpty) {
      return Text(
        summary,
        style: const TextStyle(
          fontSize: 14,
          fontWeight: FontWeight.w800,
          color: CastingTokens.textPrimary,
        ),
      );
    }
    return Wrap(
      spacing: 10,
      children: [
        for (final p in parts)
          RichText(
            text: TextSpan(
              style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800),
              children: [
                TextSpan(
                  text: p.substring(0, 1),
                  style: TextStyle(color: _charColor(p.substring(0, 1), isGan: true)),
                ),
                TextSpan(
                  text: p.substring(1, 2),
                  style: TextStyle(color: _charColor(p.substring(1, 2), isGan: false)),
                ),
              ],
            ),
          ),
      ],
    );
  }

  Color _charColor(String ch, {required bool isGan}) {
    if (isGan) {
      final g = TianGan.tryFromLabel(ch);
      return g == null
          ? CastingTokens.textPrimary
          : WuxingColors.getColor(g.wuXing.label);
    }
    final z = DiZhi.tryFromLabel(ch);
    return z == null
        ? CastingTokens.textPrimary
        : WuxingColors.getColor(z.wuXing.label);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: CastingTokens.page,
      body: SafeArea(
        top: true,
        bottom: false,
        child: Column(
          children: [
            BaziAppBar(subtitle: '四柱八字 · 命例', modeSwitch: widget.modeSwitch),
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 10, 12, 8),
              child: Column(
                children: [
                  TextField(
                    controller: _searchCtrl,
                    onChanged: (_) => _reload(),
                    decoration: const InputDecoration(
                      hintText: '搜索姓名、干支或批注',
                      prefixIcon: Icon(Icons.search, size: 18),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      _filterPill('全部', _CasesFilter.all),
                      const SizedBox(width: 6),
                      _filterPill('收藏', _CasesFilter.favorites),
                      const SizedBox(width: 6),
                      _filterPill('乾造', _CasesFilter.male),
                      const SizedBox(width: 6),
                      _filterPill('坤造', _CasesFilter.female),
                      const Spacer(),
                      Text(
                        '共 ${_items.length} 例',
                        style: const TextStyle(
                          fontSize: 11,
                          color: CastingTokens.textMuted,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            Expanded(
              child: _items.isEmpty
                  ? const Center(
                      child: Text(
                        '暂无八字命例',
                        style: TextStyle(
                          fontSize: 13,
                          color: CastingTokens.textSecondary,
                        ),
                      ),
                    )
                  : ListView.separated(
                      padding: const EdgeInsets.fromLTRB(12, 2, 12, 24),
                      itemCount: _items.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 8),
                      itemBuilder: (_, i) => _caseCard(_items[i]),
                    ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _filterPill(String label, _CasesFilter value) {
    final active = _filter == value;
    return InkWell(
      key: Key('bazi_cases_filter_${value.name}'),
      onTap: () {
        setState(() => _filter = value);
        _reload();
      },
      borderRadius: BorderRadius.circular(13),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 5),
        decoration: BoxDecoration(
          color: active ? CastingTokens.accent : CastingTokens.surface,
          borderRadius: BorderRadius.circular(13),
          border: Border.all(
            color: active ? CastingTokens.accent : CastingTokens.border,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 11.5,
            fontWeight: active ? FontWeight.w700 : FontWeight.w600,
            color: active ? CastingTokens.surface : CastingTokens.textBody,
          ),
        ),
      ),
    );
  }

  Widget _caseCard(BaziCaseRecord rec) {
    final dt = rec.input.birthDateTime;
    final name = rec.input.name.isEmpty ? '未命名命例' : rec.input.name;
    final isMale = rec.input.gender == BaziGender.male;
    final barColor = isMale ? CastingTokens.accent : CastingTokens.traditionalGold;

    return InkWell(
      onTap: () => widget.onOpenCase(rec),
      borderRadius: BorderRadius.circular(12),
      child: Container(
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          color: CastingTokens.surface,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: CastingTokens.border),
        ),
        child: IntrinsicHeight(
          child: Row(
            children: [
              Container(width: 4, color: barColor),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(12, 10, 8, 10),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 6,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: isMale
                                  ? CastingTokens.accentSurface
                                  : const Color(0xFFFBF6EC),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(
                              rec.input.gender.zaoLabel,
                              style: TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.w700,
                                color: barColor,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              name,
                              style: const TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w700,
                                color: CastingTokens.textPrimary,
                              ),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          IconButton(
                            visualDensity: VisualDensity.compact,
                            onPressed: () async {
                              await widget.repository?.setFavorite(
                                rec.id,
                                !rec.isFavorite,
                              );
                              await _reload();
                              widget.onChanged?.call();
                            },
                            icon: Icon(
                              rec.isFavorite ? Icons.star : Icons.star_border,
                              size: 18,
                              color: rec.isFavorite
                                  ? CastingTokens.traditionalGold
                                  : CastingTokens.textSecondary,
                            ),
                          ),
                          IconButton(
                            visualDensity: VisualDensity.compact,
                            onPressed: () async {
                              await widget.repository?.delete(rec.id);
                              await _reload();
                              widget.onChanged?.call();
                            },
                            icon: const Icon(
                              Icons.delete_outline,
                              size: 18,
                              color: CastingTokens.textSecondary,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      _coloredPillars(rec.pillarSummary),
                      const SizedBox(height: 4),
                      Text(
                        '${dt.year}-${dt.month.toString().padLeft(2, '0')}-${dt.day.toString().padLeft(2, '0')} '
                        '${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')}'
                        '${rec.input.useTrueSolarTime ? ' · 真太阳时(${rec.input.cityName})' : ''}'
                        '${rec.note.isEmpty ? '' : '  ·  ${rec.note}'}',
                        style: const TextStyle(
                          fontSize: 11,
                          color: CastingTokens.textSecondary,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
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
