import 'dart:math' as math;

import '../models/prayer_times.dart';

/// حساب مواقيت الصلوات الخمس محليًا (دون إنترنت) بالمعادلات الفلكية المعتادة.
///
/// الطريقة الافتراضية: الهيئة المصرية العامة للمساحة (الفجر 19.5°، العشاء 17.5°)،
/// ويمكن اختيار طرق عالمية أخرى ومذهب العصر وتصحيح يدوي بالدقائق لكل صلاة.
/// النتائج تقريبية بدقة الدقيقة وتحتاج مطابقة بتقويم المسجد عند الحاجة، خصوصًا
/// في خطوط العرض العالية حيث تُطبَّق معالجة تقريبية.
abstract final class PrayerTimesCalculator {
  static const double _degree = math.pi / 180.0;
  static const double _riseSetAngle = 0.833;

  static List<PrayerEntry> calculate({
    required DateTime date,
    required double latitude,
    required double longitude,
    required Duration timeZoneOffset,
    CalculationMethod method = CalculationMethod.egyptian,
    AsrMadhab asrMadhab = AsrMadhab.shafiiMalikiHanbali,
    double customFajrAngle = 18.0,
    double customIshaAngle = 18.0,
    Map<Prayer, int> adjustments = const <Prayer, int>{},
  }) {
    final double jd = _julian(date.year, date.month, date.day) - longitude / (15.0 * 24.0);
    final double shift = timeZoneOffset.inMinutes / 60.0 - longitude / 15.0;

    final double fajrAngle = method == CalculationMethod.custom
        ? customFajrAngle
        : method.fajrAngle;
    final double fajr =
        _sunAngleTime(fajrAngle, jd, 5.0 / 24.0, true, latitude) + shift;
    final double dhuhr = _midDay(jd, 12.0 / 24.0) + shift;
    final double asr =
        _asrTime(asrMadhab.shadowFactor, jd, 13.0 / 24.0, latitude) + shift;
    final double maghrib =
        _sunAngleTime(_riseSetAngle, jd, 18.0 / 24.0, false, latitude) +
        shift;
    final int? ishaInterval = method.ishaIntervalMinutes;
    final double ishaAngle = method == CalculationMethod.custom
        ? customIshaAngle
        : (method.ishaAngle ?? 18.0);
    final double isha = ishaInterval != null
        ? maghrib + ishaInterval / 60.0
        : _sunAngleTime(ishaAngle, jd, 18.0 / 24.0, false, latitude) + shift;

    return <PrayerEntry>[
      _entry(Prayer.fajr, date, fajr, adjustments),
      _entry(Prayer.dhuhr, date, dhuhr, adjustments),
      _entry(Prayer.asr, date, asr, adjustments),
      _entry(Prayer.maghrib, date, maghrib, adjustments),
      _entry(Prayer.isha, date, isha, adjustments),
    ];
  }

  /// حساب وقت الشروق لليوم المحدد، منفصلًا عن الصلوات الخمس.
  static DateTime calculateSunrise({
    required DateTime date,
    required double latitude,
    required double longitude,
    required Duration timeZoneOffset,
  }) {
    final double jd =
        _julian(date.year, date.month, date.day) - longitude / (15.0 * 24.0);
    final double shift = timeZoneOffset.inMinutes / 60.0 - longitude / 15.0;
    final double sunriseHours =
        _sunAngleTime(_riseSetAngle, jd, 5.0 / 24.0, true, latitude) + shift;
    return _dateTime(date, sunriseHours);
  }

  static PrayerEntry _entry(
    Prayer prayer,
    DateTime date,
    double hours,
    Map<Prayer, int> adjustments,
  ) {
    final int adjustment = adjustments[prayer] ?? 0;
    return PrayerEntry(
      prayer: prayer,
      time: _dateTime(date, hours).add(Duration(minutes: adjustment)),
    );
  }

  static DateTime _dateTime(DateTime date, double hours) {
    final double normalized = _fixHour(hours);
    int hour = normalized.floor();
    int minute = ((normalized - hour) * 60.0).round();
    if (minute == 60) {
      hour += 1;
      minute = 0;
    }
    if (hour >= 24) {
      hour -= 24;
    }
    return DateTime(date.year, date.month, date.day, hour, minute);
  }

  static double _dsin(double value) => math.sin(value * _degree);

  static double _dcos(double value) => math.cos(value * _degree);

  static double _dtan(double value) => math.tan(value * _degree);

  static double _darcsin(double value) {
    return math.asin(_clampUnit(value)) / _degree;
  }

  static double _darccos(double value) {
    return math.acos(_clampUnit(value)) / _degree;
  }

  static double _darctan2(double y, double x) {
    return math.atan2(y, x) / _degree;
  }

  static double _darccot(double value) {
    if (value == 0) {
      return 90.0;
    }
    return math.atan(1.0 / value) / _degree;
  }

  static double _clampUnit(double value) {
    if (value < -1.0) {
      return -1.0;
    }
    if (value > 1.0) {
      return 1.0;
    }
    return value;
  }

  static double _fixAngle(double angle) {
    return angle - 360.0 * (angle / 360.0).floorToDouble();
  }

  static double _fixHour(double hour) {
    return hour - 24.0 * (hour / 24.0).floorToDouble();
  }

  static double _julian(int year, int month, int day) {
    int y = year;
    int m = month;
    if (m <= 2) {
      y -= 1;
      m += 12;
    }
    final double a = (y / 100).floorToDouble();
    final double b = 2.0 - a + (a / 4.0).floorToDouble();
    return (365.25 * (y + 4716)).floorToDouble() +
        (30.6001 * (m + 1)).floorToDouble() +
        day +
        b -
        1524.5;
  }

  static _SunPosition _sunPosition(double jd) {
    final double d = jd - 2451545.0;
    final double g = _fixAngle(357.529 + 0.98560028 * d);
    final double q = _fixAngle(280.459 + 0.98564736 * d);
    final double l = _fixAngle(q + 1.915 * _dsin(g) + 0.020 * _dsin(2.0 * g));
    final double e = 23.439 - 0.00000036 * d;
    final double ra = _fixHour(_darctan2(_dcos(e) * _dsin(l), _dcos(l)) / 15.0);
    final double declination = _darcsin(_dsin(e) * _dsin(l));
    final double equation = q / 15.0 - ra;
    return _SunPosition(declination: declination, equation: equation);
  }

  static double _midDay(double jd, double t) {
    final double equation = _sunPosition(jd + t).equation;
    return _fixHour(12.0 - equation);
  }

  static double _sunAngleTime(
    double angle,
    double jd,
    double t,
    bool counterClockwise,
    double latitude,
  ) {
    final double declination = _sunPosition(jd + t).declination;
    final double noon = _midDay(jd, t);
    final double denominator = _dcos(declination) * _dcos(latitude);
    if (denominator.abs() < 1e-9) {
      return noon;
    }
    final double cosValue =
        (-_dsin(angle) - _dsin(declination) * _dsin(latitude)) / denominator;
    final double diff = _darccos(cosValue) / 15.0;
    return noon + (counterClockwise ? -diff : diff);
  }

  static double _asrTime(double factor, double jd, double t, double latitude) {
    final double declination = _sunPosition(jd + t).declination;
    final double angle = -_darccot(factor + _dtan((latitude - declination).abs()));
    return _sunAngleTime(angle, jd, t, false, latitude);
  }
}

class _SunPosition {
  const _SunPosition({required this.declination, required this.equation});

  final double declination;
  final double equation;
}
