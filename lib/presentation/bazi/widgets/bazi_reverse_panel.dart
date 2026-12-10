import 'package:flutter/material.dart';

import '../../../domain/bazi/bazi_reverse_lookup.dart';
import '../../../domain/di_zhi.dart';
import '../../../domain/tian_gan.dart';
import '../../../theme/wuxing_colors.dart';
import '../../casting/casting_tokens.dart';

/// 四柱反查面板：选择年月日时干支，反查 1900–2100 匹配公历时刻。
class BaziReversePanel extends StatefulWidget {
  const BaziReversePanel({super.key, required this.onPickDateTime});

  final ValueChanged<DateTime> onPickDateTime;

  @override
  State<BaziReversePanel> createState() => _BaziReversePanelState();
}

class _BaziReversePanelState extends State<BaziReversePanel> {
  final BaziReverseLookup _lookup = BaziReverseLookup();

  TianGan _yg = TianGan.jia;
  DiZhi _yz = DiZhi.chen;
  TianGan _mg = TianGan.bing;
  DiZhi _mz = DiZhi.yin;
  TianGan _dg = TianGan.jia;
  DiZhi _dz = DiZhi.zi;
  TianGan _hg = TianGan.jia;
  DiZhi _hz = DiZhi.zi;

  List<BaziReverseMatch> _matches = const [];
  bool _searched = false;

  void _search() {
    final found = _lookup.find(
      yearGan: _yg,
      yearZhi: _yz,
      monthGan: _mg,
      monthZhi: _mz,
      dayGan: _dg,
      dayZhi: _dz,
      hourGan: _hg,
      hourZhi: _hz,
    );
    setState(() {
      _matches = found;
      _searched = true;
    });
  }

  List<DiZhi> _validBranchesFor(TianGan gan) => [
    for (final z in DiZhi.values)
      if (gan.isYang == z.isYang) z,
  ];

  Widget _pillarPicker({
    required String title,
    required TianGan gan,
    required DiZhi zhi,
    required ValueChanged<TianGan> onGan,
    required ValueChanged<DiZhi> onZhi,
  }) {
    final branches = _validBranchesFor(gan);
    final safeZhi = branches.contains(zhi) ? zhi : branches.first;
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
        decoration: BoxDecoration(
          color: CastingTokens.surfaceSoft,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: CastingTokens.border),
        ),
        child: Column(
          children: [
            Text(
              title,
              style: const TextStyle(
                fontSize: 11,
                color: CastingTokens.textSecondary,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 6),
            DropdownButton<TianGan>(
              value: gan,
              isDense: true,
              underline: const SizedBox.shrink(),
              items: [
                for (final g in TianGan.values)
                  DropdownMenuItem(
                    value: g,
                    child: Text(
                      g.label,
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: WuxingColors.getColor(g.wuXing.label),
                      ),
                    ),
                  ),
              ],
              onChanged: (v) {
                if (v == null) return;
                onGan(v);
                final valid = _validBranchesFor(v);
                if (!valid.contains(zhi)) onZhi(valid.first);
              },
            ),
            DropdownButton<DiZhi>(
              value: safeZhi,
              isDense: true,
              underline: const SizedBox.shrink(),
              items: [
                for (final z in branches)
                  DropdownMenuItem(
                    value: z,
                    child: Text(
                      z.label,
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: WuxingColors.getColor(z.wuXing.label),
                      ),
                    ),
                  ),
              ],
              onChanged: (v) {
                if (v != null) onZhi(v);
              },
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: CastingTokens.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: CastingTokens.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text(
            '四柱干支反查（1900–2100）',
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w700,
              color: CastingTokens.textPrimary,
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              _pillarPicker(
                title: '年柱',
                gan: _yg,
                zhi: _yz,
                onGan: (g) => setState(() => _yg = g),
                onZhi: (z) => setState(() => _yz = z),
              ),
              const SizedBox(width: 6),
              _pillarPicker(
                title: '月柱',
                gan: _mg,
                zhi: _mz,
                onGan: (g) => setState(() => _mg = g),
                onZhi: (z) => setState(() => _mz = z),
              ),
              const SizedBox(width: 6),
              _pillarPicker(
                title: '日柱',
                gan: _dg,
                zhi: _dz,
                onGan: (g) => setState(() => _dg = g),
                onZhi: (z) => setState(() => _dz = z),
              ),
              const SizedBox(width: 6),
              _pillarPicker(
                title: '时柱',
                gan: _hg,
                zhi: _hz,
                onGan: (g) => setState(() => _hg = g),
                onZhi: (z) => setState(() => _hz = z),
              ),
            ],
          ),
          const SizedBox(height: 12),
          FilledButton.tonal(
            onPressed: _search,
            child: const Text('查找匹配出生时间'),
          ),
          if (_searched) ...[
            const SizedBox(height: 10),
            if (_matches.isEmpty)
              const Text(
                '1900–2100 年间无匹配四柱组合（请检查五虎遁/五鼠遁搭配）',
                style: TextStyle(fontSize: 12, color: CastingTokens.relationRed),
              )
            else ...[
              Text(
                '找到 ${_matches.length} 个匹配时刻（点击直接排盘）：',
                style: const TextStyle(
                  fontSize: 12,
                  color: CastingTokens.textSecondary,
                ),
              ),
              const SizedBox(height: 6),
              for (final m in _matches)
                InkWell(
                  onTap: () => widget.onPickDateTime(m.dateTime),
                  borderRadius: BorderRadius.circular(8),
                  child: Container(
                    margin: const EdgeInsets.only(bottom: 6),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: CastingTokens.accentSurface,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: CastingTokens.accentBorder),
                    ),
                    child: Row(
                      children: [
                        Text(
                          '${m.dateTime.year}-${m.dateTime.month.toString().padLeft(2, '0')}-${m.dateTime.day.toString().padLeft(2, '0')} '
                          '${m.dateTime.hour.toString().padLeft(2, '0')}:${m.dateTime.minute.toString().padLeft(2, '0')}',
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: CastingTokens.textPrimary,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          m.note,
                          style: const TextStyle(
                            fontSize: 11,
                            color: CastingTokens.accent,
                          ),
                        ),
                        const Spacer(),
                        const Icon(
                          Icons.arrow_forward_ios,
                          size: 13,
                          color: CastingTokens.accent,
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          ],
        ],
      ),
    );
  }
}
