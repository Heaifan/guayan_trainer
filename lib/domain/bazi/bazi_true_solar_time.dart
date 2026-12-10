/// 真太阳时校正（离线 Jean Meeus 均时差 + 经度偏移）。
library;

import 'dart:math' as math;

class TrueSolarTimeResult {
  const TrueSolarTimeResult({
    required this.corrected,
    required this.longitudeOffsetMinutes,
    required this.eotMinutes,
  });

  final DateTime corrected;
  final double longitudeOffsetMinutes;
  final double eotMinutes;

  double get totalOffsetMinutes => longitudeOffsetMinutes + eotMinutes;
}

class BaziTrueSolarTime {
  BaziTrueSolarTime._();

  /// 将东八区北京时间转换为指定经度（默认 120.0）的真太阳时。
  static TrueSolarTimeResult convert(
    DateTime localBeijing, {
    double longitude = 120.0,
  }) {
    final lonMinutes = (longitude - 120.0) * 4.0;
    final eotMinutes = equationOfTimeMinutes(localBeijing);
    final totalSeconds = ((lonMinutes + eotMinutes) * 60.0).round();
    return TrueSolarTimeResult(
      corrected: localBeijing.add(Duration(seconds: totalSeconds)),
      longitudeOffsetMinutes: lonMinutes,
      eotMinutes: eotMinutes,
    );
  }

  /// Jean Meeus 均时差（单位：分钟），误差在数十秒级以内。
  static double equationOfTimeMinutes(DateTime localBeijing) {
    final utc = DateTime.utc(
      localBeijing.year,
      localBeijing.month,
      localBeijing.day,
      localBeijing.hour,
      localBeijing.minute,
      localBeijing.second,
    ).subtract(const Duration(hours: 8));
    final jd = utc.millisecondsSinceEpoch / 86400000.0 + 2440587.5;
    final t = (jd - 2451545.0) / 36525.0;
    final eps = (23.439291 - 0.0130042 * t) * math.pi / 180.0;
    final y = math.pow(math.tan(eps / 2.0), 2).toDouble();
    final l0 = _normRad((280.46646 + 36000.76983 * t) * math.pi / 180.0);
    final m = _normRad((357.52911 + 35999.05029 * t) * math.pi / 180.0);
    final e = 0.016708634 - 0.000042037 * t;
    final eqRad =
        y * math.sin(2 * l0) -
        2 * e * math.sin(m) +
        4 * e * y * math.sin(m) * math.cos(2 * l0) -
        0.5 * y * y * math.sin(4 * l0) -
        1.25 * e * e * math.sin(2 * m);
    return (eqRad * 180.0 / math.pi) * 4.0;
  }

  static double _normRad(double rad) {
    const twoPi = math.pi * 2.0;
    final r = rad % twoPi;
    return r < 0 ? r + twoPi : r;
  }
}
