import 'package:flutter/services.dart'
    show FilteringTextInputFormatter, TextInputFormatter;
import 'package:hijri/hijri_calendar.dart';
import 'package:material_ui/material_ui.dart';

import '../app.dart';
import '../l10n/app_strings.dart';
import '../state/app_state.dart';

/// مناسبة إسلامية ثابتة التاريخ الهجري.
class _Occasion {
  const _Occasion(this.month, this.day, this.nameAr, this.nameEn, this.color);

  final int month;
  final int day;
  final String nameAr;
  final String nameEn;
  final Color color;
}

const List<_Occasion> _occasions = <_Occasion>[
  _Occasion(1, 1, 'رأس السنة الهجرية', 'Islamic New Year', Color(0xFF1F8A9E)),
  _Occasion(1, 10, 'يوم عاشوراء', 'Day of Ashura', Color(0xFF2E6C9E)),
  _Occasion(
    3,
    12,
    'ذكرى المولد النبوي الشريف',
    'Prophet Muhammad\'s Birthday',
    Color(0xFF5E9B4E),
  ),
  _Occasion(
    7,
    27,
    'ذكرى الإسراء والمعراج',
    'Isra and Mi\'raj',
    Color(0xFFD81B9A),
  ),
  _Occasion(
    8,
    15,
    'ليلة النصف من شعبان',
    'Mid-Sha\'ban Night',
    Color(0xFF845CC4),
  ),
  _Occasion(9, 1, 'بداية شهر رمضان المبارك', 'Start of Ramadan',
      Color(0xFF7A4FA3)),
  _Occasion(
    9,
    27,
    'ليلة السابع والعشرين من رمضان',
    '27th Night of Ramadan',
    Color(0xFFD69E1C),
  ),
  _Occasion(10, 1, 'عيد الفطر المبارك', 'Eid al-Fitr', Color(0xFFD96C2C)),
  _Occasion(12, 9, 'يوم عرفة', 'Day of Arafah', Color(0xFF2E7D5B)),
  _Occasion(12, 10, 'عيد الأضحى المبارك', 'Eid al-Adha', Color(0xFFB24258)),
  _Occasion(
    12,
    11,
    'أيام التشريق',
    'Days of Tashreeq',
    Color(0xFF8A6D3B),
  ),
];

const List<String> _hijriMonthsAr = <String>[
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

const List<String> _hijriMonthsEn = <String>[
  'Muharram',
  'Safar',
  'Rabi\' al-Awwal',
  'Rabi\' al-Thani',
  'Jumada al-Ula',
  'Jumada al-Akhirah',
  'Rajab',
  'Sha\'ban',
  'Ramadan',
  'Shawwal',
  'Dhu al-Qi\'dah',
  'Dhu al-Hijjah',
];

const List<String> _gregMonthsAr = <String>[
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

const List<String> _gregMonthsEn = <String>[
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

/// أسماء أيام الأسبوع من السبت للجمعة، ترتيب أعمدة الشبكة.
const List<String> _weekdaysAr = <String>[
  'السبت',
  'الأحد',
  'الاثنين',
  'الثلاثاء',
  'الأربعاء',
  'الخميس',
  'الجمعة',
];

const List<String> _weekdaysEn = <String>[
  'Sat',
  'Sun',
  'Mon',
  'Tue',
  'Wed',
  'Thu',
  'Fri',
];

/// قسم التقويم الهجري: تاريخ النهاردة بالهجري والميلادي، شبكة الشهر
/// الهجري والتنقل بين الشهور، مناسبات الشهر، ومحول تاريخ بين الهجري
/// والميلادي. الحساب كله على تقويم أم القرى المستخدم في التطبيق
/// (حزمة hijri) من غير إنترنت.
class HijriCalendarScreen extends StatefulWidget {
  const HijriCalendarScreen({super.key, this.initialSection});

  /// فرع يفتح مباشرة من الأمر الصوتي: 'converter' أو 'occasions'.
  final String? initialSection;

  @override
  State<HijriCalendarScreen> createState() => _HijriCalendarScreenState();
}

class _HijriCalendarScreenState extends State<HijriCalendarScreen> {
  final GlobalKey _occasionsKey = GlobalKey();
  final GlobalKey _converterKey = GlobalKey();

  late final DateTime _today;
  late final HijriCalendar _todayHijri;

  /// الشهر المعروض في الشبكة.
  late int _viewYear;
  late int _viewMonth;

  /// المحول: true من هجري لميلادي، وfalse العكس.
  bool _fromHijri = true;
  late int _convDay;
  late int _convMonth;
  final TextEditingController _convYearController = TextEditingController();

  @override
  void initState() {
    super.initState();
    final DateTime now = DateTime.now();
    _today = DateTime(now.year, now.month, now.day);
    _todayHijri = HijriCalendar.fromDate(_today);
    _viewYear = _todayHijri.hYear;
    _viewMonth = _todayHijri.hMonth;
    _convDay = _todayHijri.hDay;
    _convMonth = _todayHijri.hMonth;
    _convYearController.text = '${_todayHijri.hYear}';
    if (widget.initialSection != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        final GlobalKey key = widget.initialSection == 'converter'
            ? _converterKey
            : _occasionsKey;
        final BuildContext? target = key.currentContext;
        if (target != null) {
          Scrollable.ensureVisible(
            target,
            duration: const Duration(milliseconds: 450),
            alignment: 0.05,
          );
        }
      });
    }
  }

  @override
  void dispose() {
    _convYearController.dispose();
    super.dispose();
  }

  String _num(int value, bool ar) {
    if (!ar) return '$value';
    const List<String> digits = <String>[
      '٠', '١', '٢', '٣', '٤', '٥', '٦', '٧', '٨', '٩',
    ];
    return '$value'.split('').map((String c) {
      final int? d = int.tryParse(c);
      return d == null ? c : digits[d];
    }).join();
  }

  DateTime _hijriToGregorian(int year, int month, int day) {
    return HijriCalendar().hijriToGregorian(year, month, day);
  }

  /// عدد أيام الشهر الهجري من فرق أول الشهر وأول اللي بعده،
  /// على حساب أم القرى نفسه.
  int _monthLength(int year, int month) {
    final DateTime first = _hijriToGregorian(year, month, 1);
    final int nextMonth = month == 12 ? 1 : month + 1;
    final int nextYear = month == 12 ? year + 1 : year;
    final DateTime nextFirst = _hijriToGregorian(nextYear, nextMonth, 1);
    return nextFirst.difference(first).inDays;
  }

  void _moveMonth(int delta) {
    setState(() {
      int month = _viewMonth + delta;
      int year = _viewYear;
      if (month < 1) {
        month = 12;
        year -= 1;
      } else if (month > 12) {
        month = 1;
        year += 1;
      }
      _viewMonth = month;
      _viewYear = year;
    });
  }

  /// مفتاح حفظ تذكير المناسبة في إعدادات التنبيهات:
  /// 1 قبلها بيوم، 0 في يومها، -1 أو غائب يعني ملغي.
  String _reminderKey(_Occasion occasion) =>
      'occasionReminder_${occasion.month}_${occasion.day}';

  int _reminderValue(AppState state, _Occasion occasion) {
    final dynamic v = state.adhanSettings[_reminderKey(occasion)];
    return v is num ? v.toInt() : -1;
  }

  /// ورقة اختيار التذكير بالمناسبة: قبلها بيوم أو في يومها
  /// الساعة ٩ صباحًا، أو إلغاء التذكير. الاختيار يتحفظ ويتجدول
  /// فورًا بنفس نظام تنبيهات التطبيق.
  void _showReminderSheet(
    AppState state,
    _Occasion occasion,
    bool ar,
    Color card,
    Color onCard,
    Color gold,
    Color muted,
  ) {
    final int current = _reminderValue(state, occasion);
    final String occasionName = ar ? occasion.nameAr : occasion.nameEn;
    void choose(int value, String message) {
      state.updateAdhanSetting(_reminderKey(occasion), value);
      Navigator.of(context).pop();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(message)),
      );
    }

    Widget option({
      required IconData icon,
      required String label,
      required bool selected,
      required VoidCallback onTap,
    }) {
      return ListTile(
        leading: Icon(icon, color: selected ? gold : muted, size: 26),
        title: Text(
          label,
          style: TextStyle(
            color: onCard,
            fontSize: 16.5,
            fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
          ),
        ),
        trailing: selected
            ? Icon(Icons.check_circle_rounded, color: gold, size: 24)
            : null,
        onTap: onTap,
      );
    }

    showModalBottomSheet<void>(
      context: context,
      backgroundColor: card,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (BuildContext sheetContext) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(10, 14, 10, 10),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Text(
                    ar
                        ? 'التذكير بـ$occasionName'
                        : 'Remind me of $occasionName',
                    style: TextStyle(
                      color: gold,
                      fontSize: 19,
                      fontWeight: FontWeight.w800,
                      height: 1.3,
                    ),
                  ),
                ),
                const SizedBox(height: 6),
                option(
                  icon: Icons.notifications_active_rounded,
                  label: ar
                      ? 'فكرني قبلها بيوم، ٩ صباحًا'
                      : 'Remind me a day before, 9 AM',
                  selected: current == 1,
                  onTap: () => choose(
                    1,
                    ar
                        ? 'هيوصلك تذكير بـ$occasionName قبلها بيوم'
                        : 'You will be reminded of $occasionName a day before',
                  ),
                ),
                option(
                  icon: Icons.notifications_rounded,
                  label: ar
                      ? 'فكرني في يومها، ٩ صباحًا'
                      : 'Remind me on the day, 9 AM',
                  selected: current == 0,
                  onTap: () => choose(
                    0,
                    ar
                        ? 'هيوصلك تذكير بـ$occasionName في يومها'
                        : 'You will be reminded of $occasionName on the day',
                  ),
                ),
                if (current >= 0)
                  option(
                    icon: Icons.notifications_off_rounded,
                    label: ar ? 'إلغاء التذكير' : 'Cancel the reminder',
                    selected: false,
                    onTap: () => choose(
                      -1,
                      ar
                          ? 'اتلغى التذكير بـ$occasionName'
                          : 'Reminder for $occasionName cancelled',
                    ),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }

  String _weekdayName(DateTime date, bool ar) {
    // weekday: الاثنين 1 .. الأحد 7، والسبت 6 أول عمود.
    final int index = (date.weekday + 1) % 7;
    return ar ? _weekdaysAr[index] : _weekdaysEn[index];
  }

  String _gregorianText(DateTime date, bool ar) {
    final String month =
        ar ? _gregMonthsAr[date.month - 1] : _gregMonthsEn[date.month - 1];
    return ar
        ? '${_num(date.day, ar)} $month ${_num(date.year, ar)} م'
        : '${date.day} $month ${date.year}';
  }

  String _hijriText(int day, int month, int year, bool ar) {
    final String monthName =
        ar ? _hijriMonthsAr[month - 1] : _hijriMonthsEn[month - 1];
    return ar
        ? '${_num(day, ar)} $monthName ${_num(year, ar)} هـ'
        : '$day $monthName $year AH';
  }

  @override
  Widget build(BuildContext context) {
    final AppState state = AppScope.of(context);
    final AppStrings strings = AppStrings.of(context);
    final bool ar = strings.isArabic;
    final bool dark = Theme.of(context).brightness == Brightness.dark;
    final bool rtl = Directionality.of(context) == TextDirection.rtl;

    final Color page = dark ? const Color(0xFF072B23) : const Color(0xFFE6DBC7);
    final Color card = dark ? const Color(0xFF0D3B30) : const Color(0xFFF7F0E2);
    final Color cardAlt =
        dark ? const Color(0xFF0C4F3E) : const Color(0xFF2E6C9E);
    final Color onCard = dark ? const Color(0xFFF7F3E8) : const Color(0xFF132A24);
    const Color onCardAlt = Color(0xFFF7F3E8);
    final Color muted =
        dark ? const Color(0xFFC9D2C8) : const Color(0xFF4C5F55);
    final Color gold = dark ? const Color(0xFFD6AD65) : const Color(0xFF7A5518);
    const Color goldFill = Color(0xFFD6AD65);
    final Color outline =
        dark ? const Color(0xFF3B6B5A) : const Color(0xFFA6977C);

    final int monthLength = _monthLength(_viewYear, _viewMonth);
    final DateTime firstGreg = _hijriToGregorian(_viewYear, _viewMonth, 1);
    final DateTime lastGreg =
        _hijriToGregorian(_viewYear, _viewMonth, monthLength);
    final List<_Occasion> monthOccasions = _occasions
        .where((_Occasion o) => o.month == _viewMonth && o.day <= monthLength)
        .toList();
    final Set<int> occasionDays =
        monthOccasions.map((_Occasion o) => o.day).toSet();

    String gregorianSpan() {
      final String firstMonth = ar
          ? _gregMonthsAr[firstGreg.month - 1]
          : _gregMonthsEn[firstGreg.month - 1];
      final String lastMonth = ar
          ? _gregMonthsAr[lastGreg.month - 1]
          : _gregMonthsEn[lastGreg.month - 1];
      if (firstGreg.year == lastGreg.year && firstGreg.month == lastGreg.month) {
        return ar
            ? '$firstMonth ${_num(firstGreg.year, ar)} م'
            : '$firstMonth ${firstGreg.year}';
      }
      if (firstGreg.year == lastGreg.year) {
        return ar
            ? '$firstMonth و$lastMonth ${_num(firstGreg.year, ar)} م'
            : '$firstMonth and $lastMonth ${firstGreg.year}';
      }
      return ar
          ? '$firstMonth ${_num(firstGreg.year, ar)} م و$lastMonth '
              '${_num(lastGreg.year, ar)} م'
          : '$firstMonth ${firstGreg.year} and $lastMonth ${lastGreg.year}';
    }

    Widget dayCell(int? day, int column) {
      if (day == null) return const Expanded(child: SizedBox(height: 54));
      final bool isToday = _viewYear == _todayHijri.hYear &&
          _viewMonth == _todayHijri.hMonth &&
          day == _todayHijri.hDay;
      final bool isFriday = column == 6;
      final bool hasOccasion = occasionDays.contains(day);
      final Color dayColor = isToday
          ? const Color(0xFF132A24)
          : (isFriday ? gold : onCard);
      return Expanded(
        child: SizedBox(
          height: 54,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.start,
            children: <Widget>[
              Container(
                width: 38,
                height: 38,
                decoration: isToday
                    ? const BoxDecoration(
                        color: goldFill,
                        shape: BoxShape.circle,
                      )
                    : null,
                child: Center(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      _num(day, ar),
                      style: TextStyle(
                        color: dayColor,
                        fontSize: 17,
                        fontWeight:
                            isToday || isFriday ? FontWeight.w800 : FontWeight.w600,
                        height: 1.1,
                      ),
                    ),
                  ),
                ),
              ),
              if (isToday)
                Text(
                  ar ? 'اليوم' : 'Today',
                  style: TextStyle(
                    color: gold,
                    fontSize: 10.5,
                    fontWeight: FontWeight.w800,
                    height: 1.1,
                  ),
                )
              else if (hasOccasion)
                Container(
                  width: 7,
                  height: 7,
                  margin: const EdgeInsets.only(top: 3),
                  decoration: BoxDecoration(
                    color: monthOccasions
                        .firstWhere((_Occasion o) => o.day == day)
                        .color,
                    shape: BoxShape.circle,
                  ),
                ),
            ],
          ),
        ),
      );
    }

    List<Widget> gridRows() {
      final int leadingBlanks = (firstGreg.weekday + 1) % 7;
      final List<int?> cells = <int?>[
        for (int i = 0; i < leadingBlanks; i++) null,
        for (int d = 1; d <= monthLength; d++) d,
      ];
      while (cells.length % 7 != 0) {
        cells.add(null);
      }
      return <Widget>[
        for (int row = 0; row < cells.length ~/ 7; row++)
          Row(
            children: <Widget>[
              for (int col = 0; col < 7; col++)
                dayCell(cells[row * 7 + col], col),
            ],
          ),
      ];
    }

    String occasionBadge(_Occasion occasion) {
      final DateTime date =
          _hijriToGregorian(_viewYear, occasion.month, occasion.day);
      final int diff = date.difference(_today).inDays;
      if (diff == 0) return ar ? 'اليوم' : 'Today';
      if (diff == 1) return ar ? 'غدًا' : 'Tomorrow';
      if (diff > 1) {
        return ar ? 'بعد ${_num(diff, ar)} أيام' : 'In $diff days';
      }
      if (diff == -1) return ar ? 'أمس' : 'Yesterday';
      return ar ? 'منذ ${_num(-diff, ar)} أيام' : '${-diff} days ago';
    }

    // نتيجة المحول محسوبة على طول مع كل تغيير.
    String converterResult() {
      final int? year = int.tryParse(_convYearController.text.trim());
      if (year == null || year <= 0) {
        return ar ? 'اكتب السنة' : 'Enter the year';
      }
      try {
        if (_fromHijri) {
          if (_convMonth < 1 || _convMonth > 12) {
            return ar ? 'تاريخ غير صحيح' : 'Invalid date';
          }
          if (_convDay > _monthLength(year, _convMonth)) {
            return ar
                ? 'هذا الشهر أيامه أقل من ${_num(_convDay, ar)}'
                : 'This month has fewer than $_convDay days';
          }
          final DateTime greg =
              _hijriToGregorian(year, _convMonth, _convDay);
          final String weekday = ar
              ? _weekdaysAr[(greg.weekday + 1) % 7]
              : _weekdaysEn[(greg.weekday + 1) % 7];
          return '$weekday ${_gregorianText(greg, ar)}';
        }
        final DateTime greg = DateTime(year, _convMonth, _convDay);
        if (greg.year != year ||
            greg.month != _convMonth ||
            greg.day != _convDay) {
          return ar ? 'تاريخ غير صحيح' : 'Invalid date';
        }
        final HijriCalendar hijri = HijriCalendar.fromDate(greg);
        final String weekday = ar
            ? _weekdaysAr[(greg.weekday + 1) % 7]
            : _weekdaysEn[(greg.weekday + 1) % 7];
        return '$weekday ${_hijriText(hijri.hDay, hijri.hMonth, hijri.hYear, ar)}';
      } catch (_) {
        return ar ? 'تاريخ غير صحيح' : 'Invalid date';
      }
    }

    Widget converterField({
      required String label,
      required Widget child,
    }) {
      return Expanded(
        child: Column(
          children: <Widget>[
            Container(
              height: 52,
              padding: const EdgeInsets.symmetric(horizontal: 10),
              decoration: BoxDecoration(
                color: page,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: outline),
              ),
              child: Center(child: child),
            ),
            const SizedBox(height: 4),
            Text(
              label,
              style: TextStyle(
                color: muted,
                fontSize: 12.5,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      );
    }

    final List<String> converterMonths = _fromHijri
        ? (ar ? _hijriMonthsAr : _hijriMonthsEn)
        : (ar ? _gregMonthsAr : _gregMonthsEn);
    final int maxConvDay = _fromHijri ? 30 : 31;

    return Scaffold(
      backgroundColor: page,
      appBar: AppBar(
        backgroundColor: page,
        foregroundColor: onCard,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: true,
        title: FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            ar ? 'التقويم الهجري' : 'Hijri Calendar',
            style: TextStyle(
              color: onCard,
              fontSize: 24,
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
        actions: <Widget>[
          Padding(
            padding: const EdgeInsetsDirectional.only(end: 14),
            child: Icon(Icons.nightlight_round, color: gold, size: 28),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(14, 6, 14, 96),
        children: <Widget>[
          Container(height: 1.4, color: gold.withAlpha(160)),
          const SizedBox(height: 14),
          // مستطيل النهاردة.
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
            decoration: BoxDecoration(
              color: cardAlt,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: goldFill, width: 1.4),
            ),
            child: Column(
              children: <Widget>[
                Text(
                  _weekdayName(_today, ar),
                  style: const TextStyle(
                    color: goldFill,
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 4),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    _hijriText(
                      _todayHijri.hDay,
                      _todayHijri.hMonth,
                      _todayHijri.hYear,
                      ar,
                    ),
                    style: const TextStyle(
                      color: onCardAlt,
                      fontSize: 34,
                      fontWeight: FontWeight.w800,
                      height: 1.2,
                    ),
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  _gregorianText(_today, ar),
                  style: TextStyle(
                    color: onCardAlt.withAlpha(205),
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          // التنقل بين الشهور.
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
            decoration: BoxDecoration(
              color: card,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: outline.withAlpha(120)),
            ),
            child: Row(
              children: <Widget>[
                IconButton(
                  onPressed: () => _moveMonth(-1),
                  icon: Icon(
                    rtl
                        ? Icons.chevron_right_rounded
                        : Icons.chevron_left_rounded,
                    color: gold,
                    size: 34,
                  ),
                  tooltip: ar ? 'الشهر السابق' : 'Previous month',
                ),
                Expanded(
                  child: Column(
                    children: <Widget>[
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          ar
                              ? '${_hijriMonthsAr[_viewMonth - 1]} '
                                  '${_num(_viewYear, ar)} هـ'
                              : '${_hijriMonthsEn[_viewMonth - 1]} '
                                  '$_viewYear AH',
                          style: TextStyle(
                            color: onCard,
                            fontSize: 21,
                            fontWeight: FontWeight.w800,
                            height: 1.2,
                          ),
                        ),
                      ),
                      Text(
                        gregorianSpan(),
                        style: TextStyle(
                          color: muted,
                          fontSize: 13.5,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  onPressed: () => _moveMonth(1),
                  icon: Icon(
                    rtl
                        ? Icons.chevron_left_rounded
                        : Icons.chevron_right_rounded,
                    color: gold,
                    size: 34,
                  ),
                  tooltip: ar ? 'الشهر التالي' : 'Next month',
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          // أسماء أيام الأسبوع من السبت للجمعة.
          Row(
            children: <Widget>[
              for (int col = 0; col < 7; col++)
                Expanded(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      ar ? _weekdaysAr[col] : _weekdaysEn[col],
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: col == 6 ? gold : muted,
                        fontSize: 14,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 8),
          ...gridRows(),
          const SizedBox(height: 8),
          // مناسبات الشهر.
          Container(
            key: _occasionsKey,
            padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
            decoration: BoxDecoration(
              color: card,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: gold.withAlpha(150)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  ar ? 'مناسبات الشهر' : 'Occasions of the Month',
                  style: TextStyle(
                    color: gold,
                    fontSize: 19,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 8),
                if (monthOccasions.isEmpty)
                  Text(
                    ar
                        ? 'لا مناسبات ثابتة في هذا الشهر'
                        : 'No fixed occasions this month',
                    style: TextStyle(
                      color: muted,
                      fontSize: 14.5,
                      fontWeight: FontWeight.w600,
                    ),
                  )
                else
                  for (final _Occasion occasion in monthOccasions)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: Row(
                        children: <Widget>[
                          Container(
                            width: 12,
                            height: 12,
                            decoration: BoxDecoration(
                              color: occasion.color,
                              shape: BoxShape.circle,
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: <Widget>[
                                Text(
                                  ar
                                      ? '${_num(occasion.day, ar)} '
                                          '${_hijriMonthsAr[occasion.month - 1]}: '
                                          '${occasion.nameAr}'
                                      : '${occasion.day} '
                                          '${_hijriMonthsEn[occasion.month - 1]}: '
                                          '${occasion.nameEn}',
                                  style: TextStyle(
                                    color: onCard,
                                    fontSize: 16,
                                    fontWeight: FontWeight.w700,
                                    height: 1.3,
                                  ),
                                ),
                                if (_reminderValue(state, occasion) >= 0)
                                  Text(
                                    _reminderValue(state, occasion) == 1
                                        ? (ar
                                            ? 'التذكير: قبلها بيوم، ٩ صباحًا'
                                            : 'Reminder: a day before, 9 AM')
                                        : (ar
                                            ? 'التذكير: في يومها، ٩ صباحًا'
                                            : 'Reminder: on the day, 9 AM'),
                                    style: TextStyle(
                                      color: gold,
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.w700,
                                      height: 1.3,
                                    ),
                                  ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 5,
                            ),
                            decoration: BoxDecoration(
                              color: goldFill,
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Text(
                              occasionBadge(occasion),
                              style: const TextStyle(
                                color: Color(0xFF132A24),
                                fontSize: 13,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                          IconButton(
                            onPressed: () => _showReminderSheet(
                              state,
                              occasion,
                              ar,
                              card,
                              onCard,
                              gold,
                              muted,
                            ),
                            tooltip: ar
                                ? 'التذكير بالمناسبة'
                                : 'Remind me of this occasion',
                            icon: Icon(
                              _reminderValue(state, occasion) >= 0
                                  ? Icons.notifications_active_rounded
                                  : Icons.notifications_none_rounded,
                              color: _reminderValue(state, occasion) >= 0
                                  ? gold
                                  : muted,
                              size: 27,
                            ),
                          ),
                        ],
                      ),
                    ),
                Text(
                  ar
                      ? 'المواعيد على تقويم أم القرى، وقد تختلف يومًا حسب الرؤية.'
                      : 'Dates follow the Umm al-Qura calendar and may '
                          'differ by a day with moon sighting.',
                  style: TextStyle(
                    color: muted,
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    height: 1.35,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          // محول التاريخ.
          Container(
            key: _converterKey,
            padding: const EdgeInsets.fromLTRB(14, 12, 14, 14),
            decoration: BoxDecoration(
              color: card,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: outline.withAlpha(120)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  ar ? 'محول التاريخ' : 'Date Converter',
                  style: TextStyle(
                    color: gold,
                    fontSize: 19,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 10),
                Row(
                  children: <Widget>[
                    Expanded(
                      child: _modeButton(
                        label: ar
                            ? 'من هجري إلى ميلادي'
                            : 'Hijri to Gregorian',
                        selected: _fromHijri,
                        gold: gold,
                        goldFill: goldFill,
                        onCard: onCard,
                        outline: outline,
                        onTap: () {
                          if (_fromHijri) return;
                          setState(() {
                            _fromHijri = true;
                            _convDay = _todayHijri.hDay;
                            _convMonth = _todayHijri.hMonth;
                            _convYearController.text =
                                '${_todayHijri.hYear}';
                          });
                        },
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _modeButton(
                        label: ar
                            ? 'من ميلادي إلى هجري'
                            : 'Gregorian to Hijri',
                        selected: !_fromHijri,
                        gold: gold,
                        goldFill: goldFill,
                        onCard: onCard,
                        outline: outline,
                        onTap: () {
                          if (!_fromHijri) return;
                          setState(() {
                            _fromHijri = false;
                            _convDay = _today.day;
                            _convMonth = _today.month;
                            _convYearController.text = '${_today.year}';
                          });
                        },
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    converterField(
                      label: ar ? 'اليوم' : 'Day',
                      child: DropdownButton<int>(
                        value: _convDay > maxConvDay ? maxConvDay : _convDay,
                        isExpanded: true,
                        underline: const SizedBox.shrink(),
                        dropdownColor: card,
                        style: TextStyle(
                          color: onCard,
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                        ),
                        items: <DropdownMenuItem<int>>[
                          for (int d = 1; d <= maxConvDay; d++)
                            DropdownMenuItem<int>(
                              value: d,
                              child: Text(_num(d, ar)),
                            ),
                        ],
                        onChanged: (int? value) {
                          if (value == null) return;
                          setState(() => _convDay = value);
                        },
                      ),
                    ),
                    const SizedBox(width: 10),
                    converterField(
                      label: ar ? 'الشهر' : 'Month',
                      child: DropdownButton<int>(
                        value: _convMonth,
                        isExpanded: true,
                        underline: const SizedBox.shrink(),
                        dropdownColor: card,
                        style: TextStyle(
                          color: onCard,
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                        ),
                        items: <DropdownMenuItem<int>>[
                          for (int m = 1; m <= 12; m++)
                            DropdownMenuItem<int>(
                              value: m,
                              child: FittedBox(
                                fit: BoxFit.scaleDown,
                                child: Text(converterMonths[m - 1]),
                              ),
                            ),
                        ],
                        onChanged: (int? value) {
                          if (value == null) return;
                          setState(() => _convMonth = value);
                        },
                      ),
                    ),
                    const SizedBox(width: 10),
                    converterField(
                      label: ar ? 'السنة' : 'Year',
                      child: TextField(
                        controller: _convYearController,
                        keyboardType: TextInputType.number,
                        textAlign: TextAlign.center,
                        inputFormatters: <TextInputFormatter>[
                          FilteringTextInputFormatter.digitsOnly,
                        ],
                        style: TextStyle(
                          color: onCard,
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                        ),
                        decoration: const InputDecoration(
                          border: InputBorder.none,
                          isDense: true,
                          contentPadding: EdgeInsets.zero,
                        ),
                        onChanged: (_) => setState(() {}),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Center(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      converterResult(),
                      style: TextStyle(
                        color: gold,
                        fontSize: 19,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _modeButton({
    required String label,
    required bool selected,
    required Color gold,
    required Color goldFill,
    required Color onCard,
    required Color outline,
    required VoidCallback onTap,
  }) {
    return Material(
      color: selected ? goldFill : Colors.transparent,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 11),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: selected ? goldFill : outline),
          ),
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              label,
              style: TextStyle(
                color: selected ? const Color(0xFF132A24) : onCard,
                fontSize: 14.5,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
