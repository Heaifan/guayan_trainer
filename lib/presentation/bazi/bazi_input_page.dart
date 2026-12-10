import 'package:flutter/material.dart';

import '../../data/bazi_city_longitudes.dart';
import '../../domain/bazi/bazi_models.dart';
import '../../domain/bazi/bazi_true_solar_time.dart';
import '../../domain/calendar/day/ganzhi_day.dart';
import '../../domain/calendar/lunar_calendar.dart';
import '../../services/bazi/bazi_case_record.dart';
import '../casting/casting_tokens.dart';
import 'widgets/bazi_app_bar.dart';
import 'widgets/bazi_reverse_panel.dart';
import 'widgets/bazi_time_picker_sheet.dart';

/// 四柱八字排盘输入工作台（对齐 `docs/bazi_input_ui_design.svg`）。
class BaziInputPage extends StatefulWidget {
  const BaziInputPage({
    super.key,
    required this.onGenerate,
    this.modeSwitch,
    this.recentCases = const [],
    this.onOpenRecent,
  });

  final ValueChanged<BaziInput> onGenerate;
  final Widget? modeSwitch;
  final List<BaziCaseRecord> recentCases;
  final ValueChanged<BaziCaseRecord>? onOpenRecent;

  @override
  State<BaziInputPage> createState() => _BaziInputPageState();
}

class _BaziInputPageState extends State<BaziInputPage> {
  final TextEditingController _nameCtrl = TextEditingController();
  final TextEditingController _lonCtrl = TextEditingController(text: '120.00');

  bool _isReverseMode = false;
  BaziGender _gender = BaziGender.male;
  bool _isLunar = false;
  bool _isLeapMonth = false;
  bool _useTrueSolarTime = false;
  String _cityName = '北京时间（基准）';
  double _longitude = 120.0;
  ZiHourMode _ziHourMode = ZiHourMode.splitEarlyLate;

  int _year = 1995;
  int _month = 6;
  int _day = 15;
  int _hour = 10;
  int _minute = 30;

  @override
  void dispose() {
    _nameCtrl.dispose();
    _lonCtrl.dispose();
    super.dispose();
  }

  int _maxDay() {
    if (_isLunar) {
      final leap = LunarCalendar.leapMonthOf(_year);
      final useLeap = _isLeapMonth && leap == _month;
      return LunarCalendar.daysInMonth(_year, _month, isLeapMonth: useLeap);
    }
    return daysInMonth(_year, _month);
  }

  void _clampDay() {
    final maxD = _maxDay();
    if (_day > maxD) _day = maxD;
    if (_isLunar && LunarCalendar.leapMonthOf(_year) != _month) {
      _isLeapMonth = false;
    }
  }

  DateTime _currentSolarDateTime() {
    final safeDay = _day.clamp(1, _maxDay());
    final solarDate = _isLunar
        ? LunarCalendar.solarFor(
            year: _year,
            month: _month,
            day: safeDay,
            isLeapMonth: _isLeapMonth && LunarCalendar.leapMonthOf(_year) == _month,
          )
        : DateTime(_year, _month, safeDay);
    return DateTime(solarDate.year, solarDate.month, solarDate.day, _hour, _minute);
  }

  void _submit() {
    final dt = _currentSolarDateTime();
    final lon = (double.tryParse(_lonCtrl.text.trim()) ?? _longitude).clamp(70.0, 140.0);
    widget.onGenerate(
      BaziInput(
        name: _nameCtrl.text.trim(),
        gender: _gender,
        birthDateTime: dt,
        isLunar: _isLunar,
        isLeapMonth: _isLeapMonth,
        useTrueSolarTime: _useTrueSolarTime,
        longitude: lon,
        cityName: _cityName,
        ziHourMode: _ziHourMode,
      ),
    );
  }

  Future<void> _openTimeSheet() async {
    final picked = await showModalBottomSheet<BaziPickedTime>(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (_) => BaziTimePickerSheet(
        isLunar: _isLunar,
        year: _year,
        month: _month,
        day: _day,
        hour: _hour,
        minute: _minute,
        isLeapMonth: _isLeapMonth,
      ),
    );
    if (picked == null) return;
    setState(() {
      _year = picked.year;
      _month = picked.month;
      _day = picked.day;
      _hour = picked.hour;
      _minute = picked.minute;
      _isLeapMonth = picked.isLeapMonth;
      _clampDay();
    });
  }

  void _toggleCalendar(bool lunar) {
    if (lunar == _isLunar) return;
    setState(() {
      if (lunar) {
        final ld = LunarCalendar.dateFor(DateTime(_year, _month, _day));
        _year = ld.year.clamp(1900, 2100);
        _month = ld.month;
        _day = ld.day;
        _isLeapMonth = ld.isLeapMonth;
      } else {
        final sd = LunarCalendar.solarFor(
          year: _year,
          month: _month,
          day: _day,
          isLeapMonth: _isLeapMonth && LunarCalendar.leapMonthOf(_year) == _month,
        );
        _year = sd.year.clamp(1900, 2100);
        _month = sd.month;
        _day = sd.day;
        _isLeapMonth = false;
      }
      _isLunar = lunar;
      _clampDay();
    });
  }

  @override
  Widget build(BuildContext context) {
    final solarDt = _currentSolarDateTime();
    final lunarPreview = LunarCalendar.dateFor(solarDt);
    const branchNames = ['子', '丑', '寅', '卯', '辰', '巳', '午', '未', '申', '酉', '戌', '亥'];
    final shichen = branchNames[((_hour + 1) % 24) ~/ 2];
    final lon = (double.tryParse(_lonCtrl.text.trim()) ?? _longitude).clamp(70.0, 140.0);
    final solarOffset = BaziTrueSolarTime.convert(solarDt, longitude: lon).totalOffsetMinutes;

    return Scaffold(
      backgroundColor: CastingTokens.page,
      body: SafeArea(
        top: true,
        bottom: false,
        child: Column(
          children: [
            BaziAppBar(subtitle: '四柱八字 · 排盘', modeSwitch: widget.modeSwitch),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(14, 12, 14, 24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _segmentBar(
                      left: '按时间排盘',
                      right: '四柱反查',
                      isRight: _isReverseMode,
                      onChanged: (v) => setState(() => _isReverseMode = v),
                    ),
                    const SizedBox(height: 12),
                    _card(
                      child: Row(
                        children: [
                          Expanded(
                            child: TextField(
                              key: const Key('bazi_name_field'),
                              controller: _nameCtrl,
                              decoration: const InputDecoration(
                                labelText: '命主姓名 / 备注',
                                hintText: '可选，默认「未命名命例」',
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          _genderToggle(),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                    if (_isReverseMode)
                      BaziReversePanel(
                        onPickDateTime: (dt) {
                          widget.onGenerate(
                            BaziInput(
                              name: _nameCtrl.text.trim(),
                              gender: _gender,
                              birthDateTime: dt,
                              ziHourMode: _ziHourMode,
                            ),
                          );
                        },
                      )
                    else ...[
                      _card(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Row(
                              children: [
                                const Text(
                                  '出生时间',
                                  style: TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w700,
                                    color: CastingTokens.textPrimary,
                                  ),
                                ),
                                const Spacer(),
                                _miniToggle('公历', '农历', _isLunar, _toggleCalendar),
                              ],
                            ),
                            const SizedBox(height: 10),
                            InkWell(
                              key: const Key('bazi_time_selector'),
                              onTap: _openTimeSheet,
                              borderRadius: BorderRadius.circular(10),
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 14,
                                  vertical: 12,
                                ),
                                decoration: BoxDecoration(
                                  color: CastingTokens.editSurface,
                                  borderRadius: BorderRadius.circular(10),
                                  border: Border.all(
                                    color: CastingTokens.editBorder,
                                  ),
                                ),
                                child: Row(
                                  children: [
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            _isLunar
                                                ? '$_year年 ${_isLeapMonth ? '闰' : ''}${_month.toString().padLeft(2, '0')}月 ${_day.toString().padLeft(2, '0')}日  ${_hour.toString().padLeft(2, '0')}:${_minute.toString().padLeft(2, '0')}'
                                                : '$_year年 ${_month.toString().padLeft(2, '0')}月 ${_day.toString().padLeft(2, '0')}日  ${_hour.toString().padLeft(2, '0')}:${_minute.toString().padLeft(2, '0')}',
                                            style: const TextStyle(
                                              fontSize: 18,
                                              fontWeight: FontWeight.w700,
                                              color: CastingTokens.textPrimary,
                                            ),
                                          ),
                                          const SizedBox(height: 3),
                                          Text(
                                            _isLunar
                                                ? '公历 ${solarDt.year}-${solarDt.month.toString().padLeft(2, '0')}-${solarDt.day.toString().padLeft(2, '0')} · $shichen时（点击修改）'
                                                : '农历 ${lunarPreview.displayLabel} · $shichen时（点击修改）',
                                            style: const TextStyle(
                                              fontSize: 11.5,
                                              color: CastingTokens.accent,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    const Icon(
                                      Icons.chevron_right,
                                      color: CastingTokens.accent,
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 12),
                      _card(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Row(
                              children: [
                                const Text(
                                  '子时口径',
                                  style: TextStyle(
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w600,
                                    color: CastingTokens.textPrimary,
                                  ),
                                ),
                                const Spacer(),
                                _miniToggle(
                                  '区分早晚子时',
                                  '23:00换日',
                                  _ziHourMode == ZiHourMode.changeDayAt23,
                                  (v) => setState(() {
                                    _ziHourMode = v
                                        ? ZiHourMode.changeDayAt23
                                        : ZiHourMode.splitEarlyLate;
                                  }),
                                ),
                              ],
                            ),
                            const Divider(height: 18, color: CastingTokens.divider),
                            Row(
                              children: [
                                const Expanded(
                                  child: Text(
                                    '真太阳时校正（经度 + 均时差）',
                                    style: TextStyle(
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.w600,
                                      color: CastingTokens.textPrimary,
                                    ),
                                  ),
                                ),
                                Switch.adaptive(
                                  value: _useTrueSolarTime,
                                  onChanged: (v) =>
                                      setState(() => _useTrueSolarTime = v),
                                ),
                              ],
                            ),
                            if (_useTrueSolarTime) ...[
                              const SizedBox(height: 8),
                              Row(
                                children: [
                                  Expanded(
                                    flex: 3,
                                    child: DropdownButtonFormField<String>(
                                      initialValue: _cityName,
                                      isExpanded: true,
                                      decoration: const InputDecoration(labelText: '城市'),
                                      items: [
                                        for (final c in baziCityLongitudes)
                                          DropdownMenuItem(
                                            value: c.name,
                                            child: Text(
                                              '${c.name} (${c.longitude.toStringAsFixed(1)}°E)',
                                              overflow: TextOverflow.ellipsis,
                                              style: const TextStyle(fontSize: 12),
                                            ),
                                          ),
                                      ],
                                      onChanged: (v) {
                                        if (v == null) return;
                                        final city = baziCityLongitudes.firstWhere(
                                          (c) => c.name == v,
                                        );
                                        setState(() {
                                          _cityName = city.name;
                                          _longitude = city.longitude;
                                          _lonCtrl.text = city.longitude.toStringAsFixed(2);
                                        });
                                      },
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    flex: 2,
                                    child: TextField(
                                      controller: _lonCtrl,
                                      onChanged: (_) => setState(() {}),
                                      keyboardType: const TextInputType.numberWithOptions(
                                        decimal: true,
                                      ),
                                      decoration: const InputDecoration(labelText: '东经(°)'),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 8),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 6,
                                ),
                                decoration: BoxDecoration(
                                  color: CastingTokens.accentSurface,
                                  borderRadius: BorderRadius.circular(8),
                                  border: Border.all(
                                    color: CastingTokens.completeBorder,
                                  ),
                                ),
                                child: Text(
                                  '真太阳偏移：${solarOffset >= 0 ? '+' : ''}${solarOffset.toStringAsFixed(1)} 分钟',
                                  style: const TextStyle(
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w700,
                                    color: CastingTokens.accent,
                                  ),
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),
                      FilledButton(
                        key: const Key('bazi_cast_button'),
                        onPressed: _submit,
                        style: FilledButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          backgroundColor: CastingTokens.accent,
                        ),
                        child: const Text(
                          '开始排盘',
                          style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
                        ),
                      ),
                      if (widget.recentCases.isNotEmpty) ...[
                        const SizedBox(height: 18),
                        const Row(
                          children: [
                            Text(
                              '最近排盘',
                              style: TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w700,
                                color: CastingTokens.textBody,
                              ),
                            ),
                            Spacer(),
                            Text(
                              '点选直达命盘',
                              style: TextStyle(
                                fontSize: 11,
                                color: CastingTokens.textMuted,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        for (final rec in widget.recentCases.take(2))
                          _recentCard(rec),
                      ],
                    ],
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _recentCard(BaziCaseRecord rec) {
    final isMale = rec.input.gender == BaziGender.male;
    final barColor = isMale ? CastingTokens.accent : CastingTokens.traditionalGold;
    final dt = rec.input.birthDateTime;
    final name = rec.input.name.isEmpty ? '未命名命例' : rec.input.name;
    return InkWell(
      onTap: () => widget.onOpenRecent?.call(rec),
      borderRadius: BorderRadius.circular(12),
      child: Container(
        margin: const EdgeInsets.only(bottom: 8),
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
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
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
                              borderRadius: BorderRadius.circular(5),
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
                                fontSize: 13.5,
                                fontWeight: FontWeight.w700,
                                color: CastingTokens.textPrimary,
                              ),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          const Icon(
                            Icons.chevron_right,
                            size: 16,
                            color: CastingTokens.textSecondary,
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '${dt.year}-${dt.month.toString().padLeft(2, '0')}-${dt.day.toString().padLeft(2, '0')} '
                        '${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')} · ${rec.pillarSummary}',
                        style: const TextStyle(
                          fontSize: 11.5,
                          color: CastingTokens.textSecondary,
                        ),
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

  Widget _card({required Widget child}) => Container(
    padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(
      color: CastingTokens.surface,
      borderRadius: BorderRadius.circular(14),
      border: Border.all(color: CastingTokens.border),
    ),
    child: child,
  );

  Widget _genderToggle() => Container(
    padding: const EdgeInsets.all(3),
    decoration: BoxDecoration(
      color: CastingTokens.chipSurface,
      borderRadius: BorderRadius.circular(10),
      border: Border.all(color: CastingTokens.border),
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (final g in BaziGender.values)
          InkWell(
            key: Key('bazi_gender_${g.name}'),
            onTap: () => setState(() => _gender = g),
            borderRadius: BorderRadius.circular(8),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
              decoration: BoxDecoration(
                color: _gender == g ? CastingTokens.accent : Colors.transparent,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                g.zaoLabel,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: _gender == g
                      ? CastingTokens.surface
                      : CastingTokens.textSecondary,
                ),
              ),
            ),
          ),
      ],
    ),
  );

  Widget _segmentBar({
    required String left,
    required String right,
    required bool isRight,
    required ValueChanged<bool> onChanged,
  }) => Container(
    padding: const EdgeInsets.all(3),
    decoration: BoxDecoration(
      color: CastingTokens.surface,
      borderRadius: BorderRadius.circular(12),
      border: Border.all(color: CastingTokens.border),
    ),
    child: Row(
      children: [
        _segItem(left, !isRight, () => onChanged(false)),
        _segItem(right, isRight, () => onChanged(true)),
      ],
    ),
  );

  Widget _segItem(String label, bool active, VoidCallback onTap) => Expanded(
    child: InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(9),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 8),
        decoration: BoxDecoration(
          color: active ? CastingTokens.accentSurface : Colors.transparent,
          borderRadius: BorderRadius.circular(9),
        ),
        child: Center(
          child: Text(
            label,
            style: TextStyle(
              fontSize: 13,
              fontWeight: active ? FontWeight.w700 : FontWeight.w500,
              color: active ? CastingTokens.accent : CastingTokens.textSecondary,
            ),
          ),
        ),
      ),
    ),
  );

  Widget _miniToggle(
    String left,
    String right,
    bool isRight,
    ValueChanged<bool> onChanged,
  ) => Container(
    padding: const EdgeInsets.all(2),
    decoration: BoxDecoration(
      color: CastingTokens.chipSurface,
      borderRadius: BorderRadius.circular(8),
      border: Border.all(color: CastingTokens.border),
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        _miniChip(left, !isRight, () => onChanged(false)),
        _miniChip(right, isRight, () => onChanged(true)),
      ],
    ),
  );

  Widget _miniChip(String label, bool active, VoidCallback onTap) => InkWell(
    onTap: onTap,
    borderRadius: BorderRadius.circular(6),
    child: Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: active ? CastingTokens.accent : Colors.transparent,
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w600,
          color: active ? CastingTokens.surface : CastingTokens.textSecondary,
        ),
      ),
    ),
  );
}
