import 'package:flutter/material.dart';

import '../../../domain/bazi/bazi_hidden_stems.dart';
import '../../../domain/bazi/bazi_luck_engine.dart';
import '../../../domain/bazi/bazi_models.dart';
import '../../../domain/bazi/bazi_pro_analysis.dart';
import '../../../domain/bazi/bazi_ten_gods.dart';
import '../../../domain/di_zhi.dart';
import '../../../domain/tian_gan.dart';
import '../../../theme/wuxing_colors.dart';
import '../../casting/casting_tokens.dart';

/// 问真专业细盘大运 / 流年（含小运） / 流月三行联动矩阵与旺相休囚死底栏。
class BaziLuckPanel extends StatelessWidget {
  const BaziLuckPanel({
    super.key,
    required this.chart,
    required this.selectedDaYunIndex,
    required this.selectedLiuNianIndex,
    this.selectedLiuYueIndex,
    required this.onSelectDaYun,
    required this.onSelectLiuNian,
    this.onSelectLiuYue,
  });

  final BaziChart chart;
  final int? selectedDaYunIndex;
  final int? selectedLiuNianIndex;
  final int? selectedLiuYueIndex;
  final ValueChanged<int?> onSelectDaYun;
  final ValueChanged<int?> onSelectLiuNian;
  final ValueChanged<int?>? onSelectLiuYue;

  int _defaultDaYunIndex() {
    final nowYear = DateTime.now().year;
    final idx = chart.daYun.indexWhere((d) => nowYear >= d.startYear && nowYear <= d.endYear);
    return idx >= 0 ? idx : 0;
  }

  int _defaultLiuNianIndex(DaYunStep step) {
    final nowYear = DateTime.now().year;
    final idx = step.liuNian.indexWhere((n) => n.year == nowYear);
    return idx >= 0 ? idx : 0;
  }

  (TianGan, DiZhi) _xiaoYunAtAge(int age) {
    final dir = chart.qiYun.isForward ? 1 : -1;
    final gIdx = ((chart.hour.gan.index + dir * age) % 10 + 10) % 10;
    final zIdx = ((chart.hour.zhi.index + dir * age) % 12 + 12) % 12;
    return (TianGan.values[gIdx], DiZhi.values[zIdx]);
  }

  @override
  Widget build(BuildContext context) {
    final qy = chart.qiYun;
    final startD = qy.startSolarDate;
    final daYunIdx = selectedDaYunIndex ?? _defaultDaYunIndex();
    final activeDaYun = chart.daYun.isNotEmpty ? chart.daYun[daYunIdx] : null;
    final liuNianIdx = activeDaYun == null
        ? 0
        : (selectedLiuNianIndex ?? _defaultLiuNianIndex(activeDaYun));
    final activeLiuNian = (activeDaYun != null && activeDaYun.liuNian.isNotEmpty)
        ? activeDaYun.liuNian[liuNianIdx.clamp(0, activeDaYun.liuNian.length - 1)]
        : null;
    final liuYue = activeLiuNian == null
        ? const <LiuYueItem>[]
        : BaziLuckEngine.liuYueOf(activeLiuNian.year, chart.dayMaster);
    final seasons = BaziProAnalysis.seasonStates(chart.month.zhi);
    final virtualAge = (DateTime.now().year - chart.effectiveTime.year + 1).clamp(1, 120);

    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: CastingTokens.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: CastingTokens.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(10, 9, 10, 7),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '起运：${qy.summaryLabel}',
                        style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: CastingTokens.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 1),
                      Text(
                        '交运：${qy.isForward ? '顺行' : '逆行'} · ${startD.year}-${startD.month.toString().padLeft(2, '0')}-${startD.day.toString().padLeft(2, '0')} 交大运',
                        style: const TextStyle(fontSize: 10, color: CastingTokens.textSecondary),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      '$virtualAge岁',
                      style: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: CastingTokens.textPrimary,
                      ),
                    ),
                    Text(
                      '司令：${chart.termInfo.commanderStem.label}',
                      style: const TextStyle(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w700,
                        color: CastingTokens.relationRed,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const Divider(height: 1, color: CastingTokens.divider),
          _matrixRow(
            label: '大运',
            height: 76,
            children: [
              if (qy.startVirtualAge > 1)
                _xiaoYunHeaderCell(chart.effectiveTime.year, qy.startVirtualAge),
              for (var i = 0; i < chart.daYun.length; i++)
                _daYunCell(i, chart.daYun[i], selectedDaYunIndex == i || (selectedDaYunIndex == null && i == daYunIdx)),
            ],
          ),
          if (activeDaYun != null) ...[
            const Divider(height: 1, color: CastingTokens.divider),
            _matrixRow(
              label: '流年',
              subLabel: '小运',
              height: 78,
              children: [
                for (var i = 0; i < activeDaYun.liuNian.length; i++)
                  _liuNianCell(
                    i,
                    activeDaYun.liuNian[i],
                    selectedLiuNianIndex == i || (selectedLiuNianIndex == null && i == liuNianIdx),
                  ),
              ],
            ),
          ],
          if (liuYue.isNotEmpty) ...[
            const Divider(height: 1, color: CastingTokens.divider),
            _matrixRow(
              label: '流月',
              height: 66,
              children: [
                for (var i = 0; i < liuYue.length; i++)
                  _liuYueCell(i, liuYue[i], selectedLiuYueIndex == i),
              ],
            ),
          ],
          Container(
            padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 8),
            color: const Color(0xFF9B8258),
            child: Row(
              children: [
                for (var i = 0; i < seasons.length; i++) ...[
                  if (i > 0)
                    Container(width: 1, height: 11, color: Colors.white24),
                  Expanded(
                    child: Center(
                      child: Text(
                        '${seasons[i].$1.label}${seasons[i].$2}',
                        style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _matrixRow({
    required String label,
    String? subLabel,
    required double height,
    required List<Widget> children,
  }) => SizedBox(
    height: height,
    child: Row(
      children: [
        Container(
          width: 30,
          alignment: Alignment.center,
          decoration: const BoxDecoration(
            border: Border(right: BorderSide(color: CastingTokens.divider)),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              for (final ch in label.split(''))
                Text(
                  ch,
                  style: const TextStyle(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w700,
                    color: CastingTokens.textSecondary,
                    height: 1.15,
                  ),
                ),
              if (subLabel != null) ...[
                const SizedBox(height: 6),
                Text(
                  subLabel,
                  style: const TextStyle(fontSize: 8.5, color: CastingTokens.textMuted),
                ),
              ],
            ],
          ),
        ),
        Expanded(
          child: ListView(
            scrollDirection: Axis.horizontal,
            children: children,
          ),
        ),
      ],
    ),
  );

  Widget _xiaoYunHeaderCell(int birthYear, int startAge) => Container(
    width: 40,
    padding: const EdgeInsets.symmetric(vertical: 4),
    child: Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Text('$birthYear', style: const TextStyle(fontSize: 8.5, color: CastingTokens.textMuted)),
        Text('1~$startAge岁', style: const TextStyle(fontSize: 8, color: CastingTokens.textMuted)),
        const SizedBox(height: 4),
        const Text('小', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: CastingTokens.textBody)),
        const Text('运', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: CastingTokens.textBody)),
      ],
    ),
  );

  Widget _daYunCell(int i, DaYunStep step, bool active) {
    final sShort = tenGodOf(chart.dayMaster, step.gan).shortLabel;
    final bShort = hiddenStemsFor(step.zhi, chart.dayMaster).first.tenGod.shortLabel;
    return InkWell(
      key: Key('bazi_dayun_$i'),
      onTap: () => onSelectDaYun(selectedDaYunIndex == i ? null : i),
      child: Container(
        width: 42,
        padding: const EdgeInsets.symmetric(vertical: 4),
        color: active ? const Color(0xFFF3EFE6) : Colors.transparent,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text('${step.startYear}', style: const TextStyle(fontSize: 8.5, color: CastingTokens.textMuted)),
            Text('${step.startAge}岁', style: const TextStyle(fontSize: 8, color: CastingTokens.textMuted)),
            const SizedBox(height: 2),
            _ganZhiPair(step.gan.label, sShort, step.gan.wuXing.label),
            _ganZhiPair(step.zhi.label, bShort, step.zhi.wuXing.label),
          ],
        ),
      ),
    );
  }

  Widget _liuNianCell(int i, LiuNianItem item, bool active) {
    final sShort = tenGodOf(chart.dayMaster, item.gan).shortLabel;
    final bShort = hiddenStemsFor(item.zhi, chart.dayMaster).first.tenGod.shortLabel;
    final (xyGan, xyZhi) = _xiaoYunAtAge(item.age);
    return InkWell(
      key: Key('bazi_liunian_$i'),
      onTap: () => onSelectLiuNian(selectedLiuNianIndex == i ? null : i),
      child: Container(
        width: 42,
        padding: const EdgeInsets.symmetric(vertical: 4),
        color: active ? const Color(0xFFF3EFE6) : Colors.transparent,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              '${item.year}',
              style: TextStyle(
                fontSize: 8.8,
                fontWeight: active ? FontWeight.w800 : FontWeight.w500,
                color: active ? CastingTokens.textPrimary : CastingTokens.textMuted,
              ),
            ),
            const SizedBox(height: 2),
            _ganZhiPair(item.gan.label, sShort, item.gan.wuXing.label),
            _ganZhiPair(item.zhi.label, bShort, item.zhi.wuXing.label),
            const SizedBox(height: 2),
            Text(
              '${xyGan.label}${xyZhi.label}',
              style: const TextStyle(fontSize: 8.5, color: CastingTokens.textSecondary),
            ),
          ],
        ),
      ),
    );
  }

  Widget _liuYueCell(int i, LiuYueItem item, bool active) {
    final sShort = tenGodOf(chart.dayMaster, item.gan).shortLabel;
    final bShort = hiddenStemsFor(item.zhi, chart.dayMaster).first.tenGod.shortLabel;
    return InkWell(
      key: Key('bazi_liuyue_$i'),
      onTap: onSelectLiuYue == null
          ? null
          : () => onSelectLiuYue!(selectedLiuYueIndex == i ? null : i),
      child: Container(
        width: 42,
        color: active ? const Color(0xFFF3EFE6) : Colors.transparent,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              item.termLabel,
              style: TextStyle(
                fontSize: 8.5,
                fontWeight: active ? FontWeight.w800 : FontWeight.w500,
                color: active ? CastingTokens.textPrimary : CastingTokens.textSecondary,
              ),
            ),
            const SizedBox(height: 3),
            _ganZhiPair(item.gan.label, sShort, item.gan.wuXing.label),
            _ganZhiPair(item.zhi.label, bShort, item.zhi.wuXing.label),
          ],
        ),
      ),
    );
  }

  Widget _ganZhiPair(String charLabel, String tenGodShort, String wuXing) => Row(
    mainAxisAlignment: MainAxisAlignment.center,
    mainAxisSize: MainAxisSize.min,
    children: [
      Text(
        charLabel,
        style: TextStyle(
          fontSize: 13.5,
          fontWeight: FontWeight.w800,
          color: WuxingColors.getColor(wuXing),
          height: 1.15,
        ),
      ),
      const SizedBox(width: 1),
      Text(
        tenGodShort,
        style: const TextStyle(fontSize: 8.2, color: CastingTokens.textSecondary, height: 1.15),
      ),
    ],
  );
}

