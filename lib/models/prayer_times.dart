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

/// طرق حساب مواقيت الصلاة العالمية المعتمدة في التطبيق.
///
/// الزوايا هي القيم المنشورة لكل جهة: زاوية الفجر وزاوية العشاء،
/// أو مدة ثابتة بعد المغرب للعشاء في أم القرى وفترة ثابتة للعشاء.
/// «إعدادات خاصة» تستخدم زاويتين يضبطهما المستخدم يدويًا.
enum CalculationMethod {
  egyptian,
  ummAlQura,
  karachi,
  isna,
  muslimWorldLeague,
  custom,
  tehran,
  franceUoif,
  kuwait,
  tunisia,
  algeria,
  turkey,
  egyptian2,
  fixedIshaInterval,
  france15,
  france18,
  malaysia,
  singapore,
  indonesia,
  uae,
  morocco,
  germany,
}

extension CalculationMethodInfo on CalculationMethod {
  String get nameAr => switch (this) {
    CalculationMethod.egyptian => 'الهيئة العامة المصرية للمساحة',
    CalculationMethod.ummAlQura => 'أم القرى مكة',
    CalculationMethod.karachi => 'جامعة العلوم الإسلامية بكراتشي',
    CalculationMethod.isna => 'الجمعية الإسلامية لأمريكا الشمالية',
    CalculationMethod.muslimWorldLeague => 'رابطة العالم الإسلامي',
    CalculationMethod.custom => 'إعدادات خاصة',
    CalculationMethod.tehran => 'معهد الجيوفيزياء بجامعة طهران',
    CalculationMethod.franceUoif => 'اتحاد المنظمات الإسلامية في فرنسا',
    CalculationMethod.kuwait => 'وزارة الأوقاف والشؤون الإسلامية في الكويت',
    CalculationMethod.tunisia => 'وزارة الأوقاف والشؤون الإسلامية بتونس',
    CalculationMethod.algeria => 'وزارة الأوقاف والشؤون الإسلامية بالجزائر',
    CalculationMethod.turkey => 'رئاسة الشؤون الدينية التركية',
    CalculationMethod.egyptian2 => 'الهيئة العامة المصرية للمساحة 2',
    CalculationMethod.fixedIshaInterval => 'فترة ثابتة للعشاء',
    CalculationMethod.france15 => 'فرنسا - زاوية 15',
    CalculationMethod.france18 => 'فرنسا - زاوية 18',
    CalculationMethod.malaysia => 'قسم التنمية الإسلامية بماليزيا',
    CalculationMethod.singapore => 'المجلس الديني الإسلامي بسنغافورة',
    CalculationMethod.indonesia => 'وزارة الشؤون الإسلامية بإندونيسيا',
    CalculationMethod.uae => 'الهيئة العامة للشؤون الإسلامية بالإمارات العربية',
    CalculationMethod.morocco => 'وزارة الأوقاف والشؤون الإسلامية بالمغرب',
    CalculationMethod.germany => 'ألمانيا',
  };

  String get nameEn => switch (this) {
    CalculationMethod.egyptian => 'Egyptian General Authority of Survey',
    CalculationMethod.ummAlQura => 'Umm al-Qura, Makkah',
    CalculationMethod.karachi => 'University of Islamic Sciences, Karachi',
    CalculationMethod.isna => 'Islamic Society of North America',
    CalculationMethod.muslimWorldLeague => 'Muslim World League',
    CalculationMethod.custom => 'Custom settings',
    CalculationMethod.tehran => 'Institute of Geophysics, University of Tehran',
    CalculationMethod.franceUoif => 'Union of Islamic Organisations of France',
    CalculationMethod.kuwait => 'Ministry of Awqaf and Islamic Affairs, Kuwait',
    CalculationMethod.tunisia => 'Ministry of Religious Affairs, Tunisia',
    CalculationMethod.algeria => 'Ministry of Religious Affairs, Algeria',
    CalculationMethod.turkey => 'Presidency of Religious Affairs, Turkey',
    CalculationMethod.egyptian2 => 'Egyptian General Authority of Survey 2',
    CalculationMethod.fixedIshaInterval => 'Fixed Isha interval',
    CalculationMethod.france15 => 'France - 15 degrees',
    CalculationMethod.france18 => 'France - 18 degrees',
    CalculationMethod.malaysia => 'Department of Islamic Development, Malaysia',
    CalculationMethod.singapore => 'Islamic Religious Council of Singapore',
    CalculationMethod.indonesia => 'Ministry of Religious Affairs, Indonesia',
    CalculationMethod.uae => 'General Authority of Islamic Affairs, UAE',
    CalculationMethod.morocco => 'Ministry of Awqaf and Islamic Affairs, Morocco',
    CalculationMethod.germany => 'Germany',
  };

  double get fajrAngle => switch (this) {
    CalculationMethod.egyptian => 19.5,
    CalculationMethod.ummAlQura => 18.5,
    CalculationMethod.karachi => 18.0,
    CalculationMethod.isna => 15.0,
    CalculationMethod.muslimWorldLeague => 18.0,
    CalculationMethod.custom => 18.0,
    CalculationMethod.tehran => 17.7,
    CalculationMethod.franceUoif => 12.0,
    CalculationMethod.kuwait => 18.0,
    CalculationMethod.tunisia => 18.0,
    CalculationMethod.algeria => 18.0,
    CalculationMethod.turkey => 18.0,
    CalculationMethod.egyptian2 => 19.5,
    CalculationMethod.fixedIshaInterval => 18.0,
    CalculationMethod.france15 => 15.0,
    CalculationMethod.france18 => 18.0,
    CalculationMethod.malaysia => 20.0,
    CalculationMethod.singapore => 20.0,
    CalculationMethod.indonesia => 20.0,
    CalculationMethod.uae => 18.2,
    CalculationMethod.morocco => 19.0,
    CalculationMethod.germany => 18.0,
  };

  /// زاوية العشاء، أو null إذا كانت العشاء مدة ثابتة بعد المغرب.
  double? get ishaAngle => switch (this) {
    CalculationMethod.egyptian => 17.5,
    CalculationMethod.ummAlQura => null,
    CalculationMethod.karachi => 18.0,
    CalculationMethod.isna => 15.0,
    CalculationMethod.muslimWorldLeague => 17.0,
    CalculationMethod.custom => 18.0,
    CalculationMethod.tehran => 14.0,
    CalculationMethod.franceUoif => 12.0,
    CalculationMethod.kuwait => 17.5,
    CalculationMethod.tunisia => 18.0,
    CalculationMethod.algeria => 17.0,
    CalculationMethod.turkey => 17.0,
    CalculationMethod.egyptian2 => 17.5,
    CalculationMethod.fixedIshaInterval => null,
    CalculationMethod.france15 => 15.0,
    CalculationMethod.france18 => 18.0,
    CalculationMethod.malaysia => 18.0,
    CalculationMethod.singapore => 18.0,
    CalculationMethod.indonesia => 18.0,
    CalculationMethod.uae => 18.2,
    CalculationMethod.morocco => 17.0,
    CalculationMethod.germany => 18.0,
  };

  /// دقائق العشاء بعد المغرب للطرق ذات المدة الثابتة، وإلا null.
  int? get ishaIntervalMinutes => switch (this) {
    CalculationMethod.ummAlQura => 90,
    CalculationMethod.fixedIshaInterval => 90,
    _ => null,
  };

  /// ترحيل آمن: أي اسم محفوظ غير موجود في القائمة الحالية
  /// (مثل الطرق القديمة المحذوفة) يرجع للهيئة المصرية.
  static CalculationMethod fromName(String? name) {
    for (final CalculationMethod method in CalculationMethod.values) {
      if (method.name == name) {
        return method;
      }
    }
    return CalculationMethod.egyptian;
  }
}

/// مذهب حساب وقت العصر: الشافعي - المالكي - الحنبلي (ظل المثل)
/// أو الحنفي (ظل المثلين).
enum AsrMadhab { shafiiMalikiHanbali, hanafi }

extension AsrMadhabInfo on AsrMadhab {
  double get shadowFactor => this == AsrMadhab.hanafi ? 2.0 : 1.0;

  static AsrMadhab fromName(String? name) {
    return name == AsrMadhab.hanafi.name
        ? AsrMadhab.hanafi
        : AsrMadhab.shafiiMalikiHanbali;
  }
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
