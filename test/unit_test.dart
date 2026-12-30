import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:rafiq_al_darb/l10n/app_strings.dart';
import 'package:rafiq_al_darb/models/prayer_times.dart';
import 'package:rafiq_al_darb/models/quran_index.dart';
import 'package:rafiq_al_darb/models/reading_mode.dart';
import 'package:rafiq_al_darb/models/user_profile.dart';
import 'package:rafiq_al_darb/screens/qibla_screen.dart';
import 'package:rafiq_al_darb/services/date_formatter.dart';
import 'package:rafiq_al_darb/services/prayer_times_calculator.dart';
import 'package:rafiq_al_darb/state/app_state.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues(<String, Object>{});
  });

  group('DateFormatter', () {
    test('formats Gregorian dates in Arabic and English', () {
      final DateTime date = DateTime(2026, 12, 16);
      expect(
        DateFormatter.gregorian(date, arabic: true),
        'الأربعاء 16 ديسمبر 2026 م',
      );
      expect(
        DateFormatter.gregorian(date, arabic: false),
        'Wednesday 16 December 2026',
      );
    });

    test('formats 12-hour clock', () {
      expect(
        DateFormatter.clock(DateTime(2026, 1, 1, 17, 5), arabic: true),
        '5:05 م',
      );
      expect(
        DateFormatter.clock(DateTime(2026, 1, 1, 5, 7), arabic: false),
        '5:07 AM',
      );
      expect(
        DateFormatter.clock(DateTime(2026, 1, 1, 0, 30), arabic: false),
        '12:30 AM',
      );
    });
  });

  group('PrayerTimesCalculator', () {
    test('Cairo 2026-12-16 matches the Egyptian method reference times', () {
      final List<PrayerEntry> entries = PrayerTimesCalculator.calculate(
        date: DateTime(2026, 12, 16),
        latitude: 30.0626,
        longitude: 31.2497,
        timeZoneOffset: const Duration(hours: 2),
      );

      String hhmm(Prayer prayer) {
        final PrayerEntry entry =
            entries.firstWhere((PrayerEntry item) => item.prayer == prayer);
        final String h = entry.time.hour.toString().padLeft(2, '0');
        final String m = entry.time.minute.toString().padLeft(2, '0');
        return '$h:$m';
      }

      expect(hhmm(Prayer.fajr), '05:11');
      expect(hhmm(Prayer.dhuhr), '11:51');
      expect(hhmm(Prayer.asr), '14:39');
      expect(hhmm(Prayer.maghrib), '16:57');
      expect(hhmm(Prayer.isha), '18:20');
    });

    test('schedule picks the next prayer after a given time', () {
      final DateTime day = DateTime(2026, 12, 16);
      final List<PrayerEntry> today = PrayerTimesCalculator.calculate(
        date: day,
        latitude: 30.0626,
        longitude: 31.2497,
        timeZoneOffset: const Duration(hours: 2),
      );
      final List<PrayerEntry> tomorrow = PrayerTimesCalculator.calculate(
        date: DateTime(2026, 12, 17),
        latitude: 30.0626,
        longitude: 31.2497,
        timeZoneOffset: const Duration(hours: 2),
      );
      final PrayerSchedule schedule = PrayerSchedule(
        date: day,
        today: today,
        tomorrow: tomorrow,
      );

      expect(
        schedule.nextAfter(DateTime(2026, 12, 16, 10))?.prayer,
        Prayer.dhuhr,
      );
      expect(
        schedule.nextAfter(DateTime(2026, 12, 16, 23))?.prayer,
        Prayer.fajr,
      );
    });
  });

  group('Qibla bearing', () {
    test('Cairo points roughly south-east (about 136 degrees)', () {
      final double bearing = qiblaBearingDegrees(
        latitude: 30.0444,
        longitude: 31.2357,
      );
      expect(bearing, closeTo(136.14, 0.3));
    });

    test('from Makkah the bearing is near zero', () {
      final double bearing = qiblaBearingDegrees(
        latitude: 21.4225,
        longitude: 39.8262,
      );
      expect(bearing, closeTo(0, 0.01));
    });
  });

  group('QuranIndex', () {
    test('parses metadata and searches surahs', () {
      const String source = '''
{
  "pageCount": 2,
  "surahs": [
    {"number": 1, "nameAr": "الفاتحة", "nameEn": "Al-Faatiha", "isMeccan": true, "ayahCount": 7, "startPage": 1},
    {"number": 2, "nameAr": "البقرة", "nameEn": "Al-Baqara", "isMeccan": false, "ayahCount": 286, "startPage": 2}
  ],
  "juzs": [{"number": 1, "startPage": 1}],
  "pageSurahs": [1, 2],
  "pageJuzs": [1, 1],
  "pageHizbs": [1, 1]
}
''';
      final QuranIndex index = QuranIndex.fromJson(source);
      expect(index.surahs.length, 2);
      expect(index.surahForPage(2).nameAr, 'البقرة');
      expect(index.juzForPage(2), 1);
      expect(index.hizbForPage(1), 1);
      expect(index.pageForSurah(2), 2);
      expect(index.pageForJuz(1), 1);
      expect(index.search('البقرة').single.number, 2);
      expect(index.search('al-ba').single.number, 2);
      expect(index.search('2').single.number, 2);
      expect(index.search('').length, 2);
    });

    test('bundled asset has 114 surahs, 30 juzs, 604 pages and fixed names', () {
      final String raw = File('assets/quran/quran_index.json').readAsStringSync();
      final QuranIndex index = QuranIndex.fromJson(raw);
      expect(index.surahs.length, 114);
      expect(index.juzStartPages.length, 30);
      expect(index.pageSurahs.length, 604);
      expect(index.pageJuzs.length, 604);
      expect(index.pageHizbs.length, 604);

      expect(index.surahByNumber(1).nameAr, 'الفاتحة');
      expect(index.surahByNumber(3).nameAr, 'آل عمران');
      expect(index.surahByNumber(34).nameAr, 'سبأ');
      expect(index.surahByNumber(78).nameAr, 'النبأ');

      expect(index.pageForSurah(1), 1);
      expect(index.pageForSurah(2), 2);
      expect(index.pageForSurah(3), 50);
      expect(index.pageForSurah(18), 293);
      expect(index.pageForSurah(36), 440);
      expect(index.pageForSurah(67), 562);
      expect(index.pageForSurah(78), 582);
      expect(index.pageForSurah(112), 604);
      expect(index.juzStartPages, <int>[
        1, 22, 42, 62, 82, 102, 121, 142, 162, 182,
        201, 222, 242, 262, 282, 302, 322, 342, 362, 382,
        402, 422, 442, 462, 482, 502, 522, 542, 562, 582,
      ]);
      expect(index.juzForPage(1), 1);
      expect(index.juzForPage(22), 2);
      expect(index.juzForPage(62), 4);
      expect(index.juzForPage(604), 30);

      // اتساق ربط الصفحة بالسورة والجزء والحزب مع بدايات السور والأجزاء.
      expect(index.surahForPage(293).nameAr, 'الكهف');
      expect(index.surahForPage(440).nameAr, 'يس');
      expect(index.surahForPage(62).nameAr, 'آل عمران');
      expect(index.hizbForPage(62), 7);
      // السورة الافتراضية للصفحة هي الأولى عند اشتراك أكثر من سورة في بدايتها.
      expect(index.surahForPage(604).nameAr, 'الإخلاص');
    });

    test('lists every surah starting on a shared page', () {
      final String raw =
          File('assets/quran/quran_index.json').readAsStringSync();
      final QuranIndex index = QuranIndex.fromJson(raw);

      expect(
        index.surahsStartingOnPage(604).map((SurahInfo s) => s.nameAr).toList(),
        <String>['الإخلاص', 'الفلق', 'الناس'],
      );
      expect(
        index.surahsStartingOnPage(587).map((SurahInfo s) => s.number).toList(),
        <int>[82, 83],
      );
      expect(
        index.surahsStartingOnPage(591).map((SurahInfo s) => s.nameAr).toList(),
        <String>['الطارق', 'الأعلى'],
      );

      // كل سورة مشتركة يمكن تمييزها برقمها لا برقم الصفحة وحده.
      final SurahInfo mutaffifin = index.surahByNumber(83);
      expect(mutaffifin.nameAr, 'المطففين');
      expect(mutaffifin.startPage, 587);
      expect(index.surahByNumber(87).nameAr, 'الأعلى');
      expect(index.surahByNumber(87).startPage, 591);
      expect(index.surahByNumber(113).nameAr, 'الفلق');
      expect(index.surahByNumber(113).startPage, 604);
      expect(index.surahByNumber(114).nameAr, 'الناس');
      expect(index.surahByNumber(114).startPage, 604);

      // الصفحات غير المشتركة تُرجع سورة واحدة فقط.
      expect(index.surahsStartingOnPage(293).single.nameAr, 'الكهف');
      expect(index.surahsStartingOnPage(440).single.nameAr, 'يس');
      expect(index.surahsStartingOnPage(1).single.nameAr, 'الفاتحة');
    });
  });

  group('AppState', () {
    test('persists welcome, locale, theme, profile, location and quran settings', () async {
      final AppState state = AppState();
      await state.load();
      expect(state.ready, isTrue);
      expect(state.welcomeSeen, isFalse);
      expect(state.profile.name, isEmpty);
      expect(state.profile.preset, AvatarPreset.person);

      state.markWelcomeSeen();
      state.setLocale(const Locale('en'));
      state.setThemeMode(ThemeMode.light);

      await state.updateProfile(
        name: 'اسم طويل جدًا يتجاوز الحد الأقصى المسموح به وهو أربعون حرفًا بالتأكيد',
        preset: AvatarPreset.star,
      );
      expect(state.profile.name.length, 40);
      expect(state.profile.preset, AvatarPreset.star);

      await state.updateProfile(name: '   ');
      expect(state.profile.name, isEmpty);

      state.setFontSize(10);
      expect(state.fontSize, 18);
      state.setFontSize(50);
      expect(state.fontSize, 36);

      state.setVerticalSpeed(0);
      expect(state.verticalSpeed, 1);
      state.setHorizontalSpeed(99);
      expect(state.horizontalSpeed, 10);

      state.setReadingMode(ReadingMode.horizontal);
      state.setQuranPageColor(2);
      state.setLastPage(999);
      state.toggleBookmark(5);
      expect(state.isBookmarked(5), isTrue);
      expect(state.lastPage, 604);

      await state.setManualLocationName(city: 'القاهرة', country: 'مصر');
      expect(state.city, 'القاهرة');
      expect(state.country, 'مصر');
      expect(
        state.locationLabel(AppStrings.fromLocale(const Locale('ar'))),
        'القاهرة، مصر',
      );
      // بالإنجليزية الفاصلة إنجليزية، وبالعربية فاصلة عربية.
      expect(
        state.locationLabel(AppStrings.fromLocale(const Locale('en'))),
        'القاهرة, مصر',
      );

      state.dispose();
      await Future<void>.delayed(Duration.zero);

      final AppState reloaded = AppState();
      await reloaded.load();
      expect(reloaded.welcomeSeen, isTrue);
      expect(reloaded.locale.languageCode, 'en');
      expect(reloaded.themeMode, ThemeMode.light);
      expect(reloaded.profile.preset, AvatarPreset.star);
      expect(reloaded.fontSize, 36);
      expect(reloaded.verticalSpeed, 1);
      expect(reloaded.horizontalSpeed, 10);
      expect(reloaded.readingMode, ReadingMode.horizontal);
      expect(reloaded.quranPageColor, 2);
      expect(reloaded.lastPage, 604);
      expect(reloaded.isBookmarked(5), isTrue);
      expect(reloaded.city, 'القاهرة');
      expect(reloaded.country, 'مصر');
      reloaded.dispose();
    });

    test('horizontal speed defaults to 2 and keeps saved values', () async {
      SharedPreferences.setMockInitialValues(<String, Object>{});
      final AppState defaults = AppState();
      await defaults.load();
      expect(defaults.horizontalSpeed, 2);
      expect(defaults.verticalSpeed, 3);
      defaults.dispose();
      await Future<void>.delayed(Duration.zero);

      SharedPreferences.setMockInitialValues(<String, Object>{
        'horizontal_speed': 7,
      });
      final AppState saved = AppState();
      await saved.load();
      expect(saved.horizontalSpeed, 7);
      saved.dispose();
      await Future<void>.delayed(Duration.zero);
    });
  });
}
