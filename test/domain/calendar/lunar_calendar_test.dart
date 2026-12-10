import 'package:flutter_test/flutter_test.dart';

import 'package:guayan_trainer/domain/calendar/lunar_calendar.dart';

void main() {
  test('2026-09-17 converts to the real lunar date', () {
    final result = LunarCalendar.dateFor(DateTime(2026, 9, 17));

    expect(result.yearLabel, '丙午年');
    expect(result.dateLabel, '八月初七');
  });

  test('lunar date conversion is independent of the host timezone', () {
    final result = LunarCalendar.dateFor(DateTime(2026, 9, 17, 23, 59));

    expect(result.dateLabel, '八月初七');
  });

  test('solarFor and dateFor round-trip across normal and leap months', () {
    final samples = [
      (year: 1990, month: 5, day: 15, leap: false),
      (year: 2023, month: 2, day: 10, leap: false),
      (year: 2023, month: 2, day: 10, leap: true),
      (year: 2025, month: 6, day: 15, leap: true),
      (year: 2026, month: 8, day: 7, leap: false),
      (year: 2099, month: 12, day: 29, leap: false),
    ];
    for (final s in samples) {
      final solar = LunarCalendar.solarFor(
        year: s.year,
        month: s.month,
        day: s.day,
        isLeapMonth: s.leap,
      );
      final back = LunarCalendar.dateFor(solar);
      expect(back.year, s.year);
      expect(back.month, s.month);
      expect(back.day, s.day);
      expect(back.isLeapMonth, s.leap);
    }
    expect(LunarCalendar.leapMonthOf(2023), 2);
    expect(LunarCalendar.leapMonthOf(2025), 6);
    expect(LunarCalendar.dateFor(LunarCalendar.solarFor(
      year: 2023,
      month: 2,
      day: 1,
      isLeapMonth: true,
    )).dateLabel, '闰二月初一');
  });
}
