import 'package:hijri/hijri_calendar.dart';

/// تنسيق التاريخين الهجري (أم القرى) والميلادي بالعربية والإنجليزية.
abstract final class DateFormatter {
  static const List<String> _arMonths = <String>[
    'يناير',
    'فبراير',
    'مارس',
    'أبريل',
    'مايو',
    'يونيو',
    'يوليو',
    'أغسطس',
    'سبتمبر',
    'أكتوبر',
    'نوفمبر',
    'ديسمبر',
  ];

  static const List<String> _enMonths = <String>[
    'January',
    'February',
    'March',
    'April',
    'May',
    'June',
    'July',
    'August',
    'September',
    'October',
    'November',
    'December',
  ];

  static const List<String> _arWeekdays = <String>[
    'الاثنين',
    'الثلاثاء',
    'الأربعاء',
    'الخميس',
    'الجمعة',
    'السبت',
    'الأحد',
  ];

  static const List<String> _enWeekdays = <String>[
    'Monday',
    'Tuesday',
    'Wednesday',
    'Thursday',
    'Friday',
    'Saturday',
    'Sunday',
  ];

  static const List<String> _hijriMonthsAr = <String>[
    'محرم',
    'صفر',
    'ربيع الأول',
    'ربيع الآخر',
    'جمادى الأولى',
    'جمادى الآخرة',
    'رجب',
    'شعبان',
    'رمضان',
    'شوال',
    'ذو القعدة',
    'ذو الحجة',
  ];

  static const List<String> _hijriMonthsEn = <String>[
    'Muharram',
    'Safar',
    "Rabi' al-Awwal",
    "Rabi' al-Thani",
    'Jumada al-Ula',
    'Jumada al-Akhirah',
    'Rajab',
    "Sha'ban",
    'Ramadan',
    'Shawwal',
    "Dhu al-Qi'dah",
    'Dhu al-Hijjah',
  ];

  static int _safeIndex(int value, int length) {
    if (value < 0) {
      return 0;
    }
    if (value >= length) {
      return length - 1;
    }
    return value;
  }

  static String hijri(DateTime date, {required bool arabic}) {
    try {
      final HijriCalendar calendar = HijriCalendar.fromDate(date);
      final List<String> months = arabic ? _hijriMonthsAr : _hijriMonthsEn;
      final String month = months[
          _safeIndex(calendar.hMonth - 1, months.length)];
      return arabic
          ? '${calendar.hDay} $month ${calendar.hYear} هـ'
          : '${calendar.hDay} $month ${calendar.hYear} AH';
    } catch (_) {
      return arabic ? 'التاريخ الهجري غير متاح' : 'Hijri date unavailable';
    }
  }

  static String gregorian(DateTime date, {required bool arabic}) {
    final String weekday = arabic
        ? _arWeekdays[_safeIndex(date.weekday - 1, _arWeekdays.length)]
        : _enWeekdays[_safeIndex(date.weekday - 1, _enWeekdays.length)];
    final String month = arabic
        ? _arMonths[_safeIndex(date.month - 1, _arMonths.length)]
        : _enMonths[_safeIndex(date.month - 1, _enMonths.length)];
    return arabic
        ? '$weekday ${date.day} $month ${date.year} م'
        : '$weekday ${date.day} $month ${date.year}';
  }

  /// تنسيق الوقت بنظام 12 ساعة مع ص/م أو AM/PM.
  static String clock(DateTime time, {required bool arabic}) {
    final int hour24 = time.hour;
    final int hour12 = hour24 % 12 == 0 ? 12 : hour24 % 12;
    final String minute = time.minute.toString().padLeft(2, '0');
    if (arabic) {
      return '$hour12:$minute ${hour24 < 12 ? 'ص' : 'م'}';
    }
    return '$hour12:$minute ${hour24 < 12 ? 'AM' : 'PM'}';
  }
}
