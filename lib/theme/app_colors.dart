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
}
