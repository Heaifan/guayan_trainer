import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import '../../../domain/calendar/day/ganzhi_day.dart';
import '../../../domain/calendar/lunar_calendar.dart';
import '../../casting/casting_tokens.dart';

typedef BaziPickedTime = ({
  int year,
  int month,
  int day,
  int hour,
  int minute,
  bool isLeapMonth,
});

/// 出生时间滚轮 + 年份直输底部面板。
class BaziTimePickerSheet extends StatefulWidget {
  const BaziTimePickerSheet({
    super.key,
    required this.isLunar,
    required this.year,
    required this.month,
    required this.day,
    required this.hour,
    required this.minute,
    required this.isLeapMonth,
  });

  final bool isLunar;
  final int year;
  final int month;
  final int day;
  final int hour;
  final int minute;
  final bool isLeapMonth;

  @override
  State<BaziTimePickerSheet> createState() => _BaziTimePickerSheetState();
}

class _BaziTimePickerSheetState extends State<BaziTimePickerSheet> {
  late int _year = widget.year.clamp(1900, 2100);
  late int _month = widget.month.clamp(1, 12);
  late int _day = widget.day;
  late int _hour = widget.hour.clamp(0, 23);
  late int _minute = widget.minute.clamp(0, 59);
  late bool _isLeap = widget.isLeapMonth;

  late final TextEditingController _yearInput = TextEditingController(
    text: '$_year',
  );
  late final FixedExtentScrollController _yearCtrl = FixedExtentScrollController(
    initialItem: _year - 1900,
  );
  late final FixedExtentScrollController _monthCtrl =
      FixedExtentScrollController(initialItem: _month - 1);
  late final FixedExtentScrollController _dayCtrl = FixedExtentScrollController(
    initialItem: (_day - 1).clamp(0, _maxDay() - 1),
  );
  late final FixedExtentScrollController _hourCtrl =
      FixedExtentScrollController(initialItem: _hour);
  late final FixedExtentScrollController _minCtrl =
      FixedExtentScrollController(initialItem: _minute);

  @override
  void dispose() {
    _yearInput.dispose();
    _yearCtrl.dispose();
    _monthCtrl.dispose();
    _dayCtrl.dispose();
    _hourCtrl.dispose();
    _minCtrl.dispose();
    super.dispose();
  }

  int _maxDay() {
    if (widget.isLunar) {
      final leap = LunarCalendar.leapMonthOf(_year);
      final useLeap = _isLeap && leap == _month;
      return LunarCalendar.daysInMonth(_year, _month, isLeapMonth: useLeap);
    }
    return daysInMonth(_year, _month);
  }

  void _clampDay() {
    if (widget.isLunar && LunarCalendar.leapMonthOf(_year) != _month) {
      _isLeap = false;
    }
    final maxD = _maxDay();
    if (_day > maxD) {
      _day = maxD;
      _dayCtrl.jumpToItem(_day - 1);
    }
  }

  @override
  Widget build(BuildContext context) {
    final maxD = _maxDay();
    final leapOfYear = widget.isLunar ? LunarCalendar.leapMonthOf(_year) : 0;

    return Container(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 20),
      decoration: const BoxDecoration(
        color: CastingTokens.surface,
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              Text(
                widget.isLunar ? '选择农历出生时间' : '选择公历出生时间',
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: CastingTokens.textPrimary,
                ),
              ),
              const Spacer(),
              SizedBox(
                width: 92,
                child: TextField(
                  controller: _yearInput,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: '年份直输',
                    isDense: true,
                    contentPadding: EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 6,
                    ),
                  ),
                  onChanged: (txt) {
                    final parsed = int.tryParse(txt.trim());
                    if (parsed != null && parsed >= 1900 && parsed <= 2100) {
                      setState(() {
                        _year = parsed;
                        _yearCtrl.jumpToItem(_year - 1900);
                        _clampDay();
                      });
                    }
                  },
                ),
              ),
            ],
          ),
          if (widget.isLunar && leapOfYear == _month) ...[
            const SizedBox(height: 4),
            SwitchListTile.adaptive(
              dense: true,
              contentPadding: EdgeInsets.zero,
              title: Text('闰$_month月', style: const TextStyle(fontSize: 13)),
              value: _isLeap,
              onChanged: (v) => setState(() {
                _isLeap = v;
                _clampDay();
              }),
            ),
          ],
          const SizedBox(height: 8),
          SizedBox(
            height: 170,
            child: Row(
              children: [
                _wheel(
                  controller: _yearCtrl,
                  count: 201,
                  labelBuilder: (i) => '${1900 + i}年',
                  onSelected: (i) => setState(() {
                    _year = 1900 + i;
                    _yearInput.text = '$_year';
                    _clampDay();
                  }),
                ),
                _wheel(
                  controller: _monthCtrl,
                  count: 12,
                  labelBuilder: (i) => '${i + 1}月',
                  onSelected: (i) => setState(() {
                    _month = i + 1;
                    _clampDay();
                  }),
                ),
                _wheel(
                  controller: _dayCtrl,
                  count: maxD,
                  labelBuilder: (i) => '${i + 1}日',
                  onSelected: (i) => setState(() => _day = i + 1),
                ),
                _wheel(
                  controller: _hourCtrl,
                  count: 24,
                  labelBuilder: (i) => '${i.toString().padLeft(2, '0')}时',
                  onSelected: (i) => setState(() => _hour = i),
                ),
                _wheel(
                  controller: _minCtrl,
                  count: 60,
                  labelBuilder: (i) => '${i.toString().padLeft(2, '0')}分',
                  onSelected: (i) => setState(() => _minute = i),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: FilledButton(
              onPressed: () => Navigator.of(context).pop((
                year: _year,
                month: _month,
                day: _day.clamp(1, maxD),
                hour: _hour,
                minute: _minute,
                isLeapMonth: _isLeap,
              )),
              style: FilledButton.styleFrom(
                backgroundColor: CastingTokens.accent,
                padding: const EdgeInsets.symmetric(vertical: 12),
              ),
              child: const Text(
                '确定',
                style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _wheel({
    required FixedExtentScrollController controller,
    required int count,
    required String Function(int) labelBuilder,
    required ValueChanged<int> onSelected,
  }) {
    return Expanded(
      child: CupertinoPicker.builder(
        scrollController: controller,
        itemExtent: 34,
        childCount: count,
        onSelectedItemChanged: onSelected,
        itemBuilder: (_, i) => Center(
          child: Text(
            labelBuilder(i),
            style: const TextStyle(
              fontSize: 13.5,
              color: CastingTokens.textPrimary,
            ),
          ),
        ),
      ),
    );
  }
}
