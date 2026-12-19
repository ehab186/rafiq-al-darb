/// الصلوات الخمس المفروضة التي تعرضها الشاشة الرئيسية.
enum Prayer { fajr, dhuhr, asr, maghrib, isha }

extension PrayerNames on Prayer {
  String get nameAr => switch (this) {
    Prayer.fajr => 'الفجر',
    Prayer.dhuhr => 'الظهر',
    Prayer.asr => 'العصر',
    Prayer.maghrib => 'المغرب',
    Prayer.isha => 'العشاء',
  };

  String get nameEn => switch (this) {
    Prayer.fajr => 'Fajr',
    Prayer.dhuhr => 'Dhuhr',
    Prayer.asr => 'Asr',
    Prayer.maghrib => 'Maghrib',
    Prayer.isha => 'Isha',
  };
}

/// وقت صلاة واحدة في يوم محدد.
class PrayerEntry {
  const PrayerEntry({required this.prayer, required this.time});

  final Prayer prayer;
  final DateTime time;
}

/// جدول صلوات اليوم واليوم التالي (لحساب الصلاة القادمة بعد العشاء).
class PrayerSchedule {
  const PrayerSchedule({
    required this.date,
    required this.today,
    required this.tomorrow,
    this.sunrise,
  });

  /// تاريخ اليوم الذي حُسبت له المواقيت (منتصف الليل المحلي).
  final DateTime date;
  final List<PrayerEntry> today;
  final List<PrayerEntry> tomorrow;

  /// وقت الشروق لليوم الحالي، منفصل عن الصلوات الخمس.
  final DateTime? sunrise;

  PrayerEntry? nextAfter(DateTime now) {
    for (final PrayerEntry entry in today) {
      if (entry.time.isAfter(now)) {
        return entry;
      }
    }
    for (final PrayerEntry entry in tomorrow) {
      if (entry.time.isAfter(now)) {
        return entry;
      }
    }
    return null;
  }

  PrayerEntry? todayEntry(Prayer prayer) {
    for (final PrayerEntry entry in today) {
      if (entry.prayer == prayer) {
        return entry;
      }
    }
    return null;
  }
}
