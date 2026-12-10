import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import '../../../domain/calendar/day/ganzhi_day.dart';
import '../../../domain/calendar/lunar_calendar.dart';
import '../casting_page_state.dart';
import '../casting_tokens.dart';

/// 起卦时间编辑弹层（统一中文滚轮 + 年份直输 + 自动换算农历与时辰）。
class TimeEditorSheet extends StatefulWidget {
  const TimeEditorSheet({
    super.key,
    this.initial,
    this.onSave,
    this.onClear,
  });

  final DateTime? initial;
  final ValueChanged<DateTime>? onSave;
  final VoidCallback? onClear;

  @override
  State<TimeEditorSheet> createState() => _TimeEditorSheetState();
}

class _TimeEditorSheetState extends State<TimeEditorSheet> {
  late final DateTime _init = widget.initial ?? DateTime.now();
  late int _year = _init.year.clamp(1900, 2100);
  late int _month = _init.month.clamp(1, 12);
  late int _day = _init.day.clamp(1, daysInMonth(_year, _month));
  late int _hour = _init.hour.clamp(0, 23);
  late int _minute = _init.minute.clamp(0, 59);

  late final TextEditingController _yearInput = TextEditingController(
    text: '$_year',
  );
  late final FixedExtentScrollController _yearCtrl = FixedExtentScrollController(
    initialItem: _year - 1900,
  );
  late final FixedExtentScrollController _monthCtrl =
      FixedExtentScrollController(initialItem: _month - 1);
  late final FixedExtentScrollController _dayCtrl = FixedExtentScrollController(
    initialItem: _day - 1,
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

  DateTime get _selected => DateTime(_year, _month, _day, _hour, _minute);

  void _clampDay() {
    final maxD = daysInMonth(_year, _month);
    if (_day > maxD) {
      _day = maxD;
      _dayCtrl.jumpToItem(_day - 1);
    }
  }

  void _jumpToNow() {
    final now = DateTime.now();
    setState(() {
      _year = now.year.clamp(1900, 2100);
      _month = now.month;
      _day = now.day;
      _hour = now.hour;
      _minute = now.minute;
      _yearInput.text = '$_year';
      _yearCtrl.jumpToItem(_year - 1900);
      _monthCtrl.jumpToItem(_month - 1);
      _dayCtrl.jumpToItem(_day - 1);
      _hourCtrl.jumpToItem(_hour);
      _minCtrl.jumpToItem(_minute);
    });
  }

  @override
  Widget build(BuildContext context) {
    final maxD = daysInMonth(_year, _month);
    final selected = _selected;
    final lunar = LunarCalendar.dateFor(selected);

    return SafeArea(
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.fromLTRB(18, 16, 18, 18),
        decoration: const BoxDecoration(
          color: CastingTokens.surface,
          borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      '起卦时间',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: CastingTokens.textPrimary,
                        height: 1.2,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      '农历 ${lunar.displayLabel} · ${shichenForHour(_hour)}时',
                      style: const TextStyle(
                        fontSize: 11.5,
                        color: CastingTokens.accent,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
                const Spacer(),
                TextButton(
                  onPressed: _jumpToNow,
                  child: const Text(
                    '此刻',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: CastingTokens.accent,
                    ),
                  ),
                ),
                SizedBox(
                  width: 86,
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
            const SizedBox(height: 10),
            SizedBox(
              height: 164,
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
            const SizedBox(height: 14),
            Row(
              children: [
                if (widget.onClear != null)
                  TextButton(
                    key: const Key('time_clear'),
                    onPressed: () {
                      widget.onClear!();
                      Navigator.of(context).pop();
                    },
                    child: const Text(
                      '清除',
                      style: TextStyle(
                        fontSize: 12,
                        color: CastingTokens.textSecondary,
                      ),
                    ),
                  ),
                const Spacer(),
                _SaveButton(
                  key: const Key('time_save'),
                  label: '保存',
                  onTap: () {
                    widget.onSave?.call(selected);
                    Navigator.of(context).pop();
                  },
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _wheel({
    required FixedExtentScrollController controller,
    required int count,
    required String Function(int) labelBuilder,
    required ValueChanged<int> onSelected,
  }) => Expanded(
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

class _SaveButton extends StatelessWidget {
  const _SaveButton({super.key, required this.label, required this.onTap});

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 9),
          decoration: BoxDecoration(
            color: CastingTokens.accentSurface,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: CastingTokens.accentBorder),
          ),
          child: Text(
            label,
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: CastingTokens.accent,
              height: 1.2,
            ),
          ),
        ),
      ),
    );
  }
}
