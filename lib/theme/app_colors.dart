import 'dart:ui' show Color;

/// ألوان هوية «رفيق الدرب» الأساسية.
abstract final class AppColors {
  /// الأخضر الداكن — الخلفية الأساسية في الوضع الداكن.
  static const Color deepGreen = Color(0xFF102D26);

  /// الأخضر الحرجي — الأسطح الثانوية في الوضع الداكن.
  static const Color forestGreen = Color(0xFF1A3930);

  /// الذهبي — اللون المميز والتفاصيل.
  static const Color gold = Color(0xFFD6AD65);

  /// الكريمي — النص الأساسي في الوضع الداكن.
  static const Color cream = Color(0xFFF5F0E5);

  /// الأبيض الدافئ — الخلفية الأساسية في الوضع الفاتح.
  static const Color ivory = Color(0xFFFFFCF5);

  /// الأخضر الزمردي — اللون الأساسي في الوضع الفاتح.
  static const Color emerald = Color(0xFF0D5C46);

  /// البرونزي — اللون الثانوي في الوضع الفاتح.
  static const Color bronze = Color(0xFFA87932);

  // ===== أسطح الوضع الفاتح المحسّنة =====

  /// خلفية الصفحة في الوضع الفاتح: عاجي دافئ هادئ.
  static const Color lightSurface = Color(0xFFFAF8F1);

  /// سطح البطاقات في الوضع الفاتح: أخضر فاتح هادئ يفصل البطاقات عن الخلفية.
  static const Color lightSurfaceContainer = Color(0xFFEDF2E9);

  static const Color lightSurfaceContainerLow = Color(0xFFF4F7F0);

  static const Color lightSurfaceContainerLowest = Color(0xFFFFFEFA);

  static const Color lightSurfaceContainerHigh = Color(0xFFE4ECE0);

  static const Color lightSurfaceContainerHighest = Color(0xFFD9E4D5);

  /// درجات بطاقات الصلوات الخمس في الوضع الفاتح.
  static const List<Color> prayerCardLight = <Color>[
    Color(0xFFE7EFF4), // الفجر: أزرق فجري هادئ.
    Color(0xFFFBF2D8), // الظهر: ذهبي شمسي هادئ.
    Color(0xFFEAF1E2), // العصر: أخضر زيتوني فاتح.
    Color(0xFFF7E9E0), // المغرب: طيني دافئ.
    Color(0xFFECEBF4), // العشاء: بنفسجي ليلي هادئ.
  ];

  /// درجات بطاقات الصلوات الخمس في الوضع الداكن، قريبة من الأخضر الحرجي.
  static const List<Color> prayerCardDark = <Color>[
    Color(0xFF183530),
    Color(0xFF203C2F),
    Color(0xFF1B3A32),
    Color(0xFF223A31),
    Color(0xFF193639),
  ];

  // ===== ألوان عداد الصلاة القادمة في الوضع الفاتح =====

  /// خلفية مستطيل العد التنازلي في الوضع الفاتح (بداية تدرّجه في الرئيسية).
  static const Color lightCountdownSurface = Color(0xFF235278);

  /// خانات الساعات والدقائق والثواني داخل مستطيل العد في الوضع الفاتح.
  static const Color lightCountdownUnit = Color(0xFF2E6C9E);

  // ===== شاشة القبلة =====

  /// خلفية شاشة القبلة في الوضع الفاتح وفق المرجع البصري المعتمد.
  static const Color qiblaLightBackground = Color(0xFFE6DBC7);
}
