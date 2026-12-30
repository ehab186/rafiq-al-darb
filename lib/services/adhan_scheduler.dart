import 'dart:async';

import 'package:flutter/services.dart';
import 'package:hijri/hijri_calendar.dart';

import '../models/adhan_voice.dart';
import '../models/prayer_times.dart';

/// جدولة الأذان الفعلية على أندرويد بمنبهات دقيقة أصلية
/// (AlarmManager) من غير أي حزمة إضافية.
///
/// Dart يبني أحداث الأيام السبعة القادمة من إعدادات كل فرض
/// المحفوظة، والجانب الأصلي يخزنها ويجدولها، ويعيد جدولتها
/// بعد إعادة تشغيل الهاتف. كل حدث: تذكير قبل الصلاة، أو أذان
/// (كامل/تكبير فقط/صوت قصير) يعقبه الدعاء إن فُعّل، أو إقامة.
abstract final class AdhanScheduler {
  static const MethodChannel _channel =
      MethodChannel('rafiq_al_darb/adhan_alarm');

  static Timer? _debounce;

  static const Map<String, String> _themeAssets = <String, String>{
    'default': 'assets/adhan_themes/default.jpg',
    'makkah_madinah': 'assets/adhan_themes/makkah_madinah.jpg',
    'madinah': 'assets/adhan_themes/madinah.jpg',
    'islamic': 'assets/adhan_themes/islamic.jpg',
    'roses': 'assets/adhan_themes/roses.jpg',
    'sunrise_sunset': 'assets/adhan_themes/sunrise_sunset.jpg',
    'universe': 'assets/adhan_themes/universe.jpg',
    'mountains': 'assets/adhan_themes/mountains.jpg',
    'birds': 'assets/adhan_themes/birds.jpg',
    'sea': 'assets/adhan_themes/sea.jpg',
  };

  static bool _bool(Map<String, dynamic> s, String key, bool fallback) {
    final dynamic v = s[key];
    return v is bool ? v : fallback;
  }

  static int _int(Map<String, dynamic> s, String key, int fallback) {
    final dynamic v = s[key];
    return v is num ? v.toInt() : fallback;
  }

  static double _double(Map<String, dynamic> s, String key, double fallback) {
    final dynamic v = s[key];
    return v is num ? v.toDouble() : fallback;
  }

  static String _string(Map<String, dynamic> s, String key, String fallback) {
    final dynamic v = s[key];
    return v is String && v.isNotEmpty ? v : fallback;
  }

  /// يجدول الأحداث بعد مهلة قصيرة حتى لا تتكرر الجدولة مع كل
  /// تغيير إعداد متتالٍ (مثل تحريك شريط مستوى الصوت).
  static void scheduleSoon({
    required List<PrayerEntry> entries,
    required Map<String, dynamic> settings,
    List<DateTime?> sunriseTimes = const <DateTime?>[],
  }) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 800), () {
      unawaited(
        _schedule(
          entries: entries,
          settings: settings,
          sunriseTimes: sunriseTimes,
        ),
      );
    });
  }

  static Future<void> _schedule({
    required List<PrayerEntry> entries,
    required Map<String, dynamic> settings,
    List<DateTime?> sunriseTimes = const <DateTime?>[],
  }) async {
    final DateTime now = DateTime.now();
    final bool globalEnabled = _bool(settings, 'adhanEnabled', true);
    final bool overrideVolume =
        _bool(settings, 'overrideSystemVolume', true);
    final String generalThemeId = _string(settings, 'theme', 'default');
    final String voiceId = _string(settings, 'voiceId', '');
    final AdhanVoice generalVoice = voiceId.isNotEmpty
        ? AdhanVoices.byId(voiceId)
        : AdhanVoices
            .all[_int(settings, 'allMuezzin', 0)
                .clamp(0, AdhanVoices.all.length - 1)];

    final List<Map<String, dynamic>> events = <Map<String, dynamic>>[];
    int seq = 0;
    for (final PrayerEntry entry in entries) {
      final Prayer prayer = entry.prayer;
      final String pk = 'p_${prayer.name}_';
      final double volume =
          _double(settings, '${pk}volume', _double(settings, 'volume', 1.0))
              .clamp(0.0, 1.0);
      final int muezzinIndex = _int(
        settings,
        '${pk}muezzin',
        AdhanVoices.indexOfId(generalVoice.id),
      ).clamp(0, AdhanVoices.all.length - 1);
      final AdhanVoice voice = AdhanVoices.all[muezzinIndex];
      final String themeId = _string(settings, '${pk}theme', generalThemeId);
      final String themeAsset =
          _themeAssets[themeId] ?? _themeAssets['default']!;

      void addEvent({
        required DateTime time,
        required String kind,
        required String titleAr,
        required String titleEn,
        required String asset,
        String? secondAsset,
        bool fullScreen = false,
        bool stopByFlip = false,
        bool stopByVolume = false,
      }) {
        if (!time.isAfter(now)) {
          return;
        }
        events.add(<String, dynamic>{
          'id': 730000 + seq++,
          'timeMillis': time.millisecondsSinceEpoch,
          'kind': kind,
          'prayer': prayer.name,
          'titleAr': titleAr,
          'titleEn': titleEn,
          'asset': asset,
          'secondAsset': secondAsset,
          'volume': volume,
          'overrideVolume': overrideVolume,
          'fullScreen': fullScreen,
          'stopByFlip': stopByFlip,
          'stopByVolume': stopByVolume,
          'themeAsset': themeAsset,
          'voiceNameAr': voice.nameAr,
          'isFajrVoice': voice.isFajr,
        });
      }

      // التذكير قبل الصلاة بالدقائق التي حددها المستخدم.
      if (_bool(settings, '${pk}reminderEnabled', true)) {
        final int minutes =
            _int(settings, '${pk}reminderMinutes', 16).clamp(1, 180);
        addEvent(
          time: entry.time.subtract(Duration(minutes: minutes)),
          kind: 'reminder',
          titleAr: 'اقتربت صلاة ${prayer.nameAr}',
          titleEn: '${prayer.nameEn} prayer is approaching',
          asset: 'assets/reminders/approaching_${prayer.name}.mp3',
        );
      }

      // الأذان نفسه حسب طريقة التنبيه المختارة للفرض.
      if (globalEnabled && _bool(settings, '${pk}enabled', true)) {
        final int alertMode = _int(settings, '${pk}alertMode', 0);
        final String asset = switch (alertMode) {
          1 => 'assets/sunrise/adhan_entry.mp3', // تكبير فقط
          2 => 'assets/sunrise/noor.mp3', // صوت إسلامي قصير
          _ => voice.asset, // الأذان كامل
        };
        addEvent(
          time: entry.time,
          kind: 'adhan',
          titleAr: 'أذان ${prayer.nameAr}',
          titleEn: '${prayer.nameEn} adhan',
          asset: asset,
          secondAsset: _bool(settings, '${pk}duaEnabled', false)
              ? 'assets/dua/shaarawy_short.mp3'
              : null,
          fullScreen: _bool(settings, '${pk}displayFullScreen', true),
          stopByFlip: _bool(settings, 'stopByFlip', true),
          stopByVolume: _bool(settings, 'stopByVolume', false),
        );
      }

      // الإقامة بعد الفرق الذي حدده المستخدم.
      if (_bool(settings, '${pk}iqamaEnabled', true)) {
        final int minutes =
            _int(settings, '${pk}iqamaMinutes', 16).clamp(1, 120);
        final int savedSound = _int(settings, '${pk}iqamaSound', 0);
        addEvent(
          time: entry.time.add(Duration(minutes: minutes)),
          kind: 'iqama',
          titleAr: 'إقامة صلاة ${prayer.nameAr}',
          titleEn: '${prayer.nameEn} iqama',
          asset: savedSound == 1 || savedSound == 7
              ? 'assets/iqama/alafasy_full.mp3'
              : 'assets/iqama/hussary_qad_qamat_v2.mp3',
        );
      }

      // الصامت أثناء الصلاة: كتم عند دخول الوقت وإرجاع بعده بنصف ساعة.
      if (_bool(settings, 'silentDuringPrayer', false) ||
          _bool(settings, '${pk}silent', false)) {
        addEvent(
          time: entry.time,
          kind: 'silent_on',
          titleAr: 'الصامت أثناء صلاة ${prayer.nameAr}',
          titleEn: 'Silent during ${prayer.nameEn}',
          asset: '',
        );
        addEvent(
          time: entry.time.add(const Duration(minutes: 30)),
          kind: 'silent_off',
          titleAr: 'انتهى الصامت بعد صلاة ${prayer.nameAr}',
          titleEn: 'Silent ended after ${prayer.nameEn}',
          asset: '',
        );
      }
    }

    // ===== تنبيهات الإعدادات العامة =====
    // الإشعار الدائم مقفول افتراضيًا ويخص إشعار الصلاة التالية
    // بس، ولا يوقف الصلاة على النبي أو باقي التنبيهات العامة؛
    // كل تنبيه له مفتاحه الخاص، والأذان له تفعيله الخاص.
    if (entries.length >= 5) {
      void addGeneral({
        required DateTime time,
        required String kind,
        required String titleAr,
        required String titleEn,
        required String asset,
        String bodyAr = '',
        bool fullScreen = false,
      }) {
        if (!time.isAfter(now)) {
          return;
        }
        events.add(<String, dynamic>{
          'id': 730000 + seq++,
          'timeMillis': time.millisecondsSinceEpoch,
          'kind': kind,
          'prayer': '',
          'titleAr': titleAr,
          'titleEn': titleEn,
          'bodyAr': bodyAr,
          'asset': asset,
          'secondAsset': null,
          'volume': 0.8,
          'overrideVolume': false,
          'fullScreen': fullScreen,
          'stopByFlip': _bool(settings, 'stopByFlip', true),
          'stopByVolume': false,
          'themeAsset': 'assets/adhan_themes/default.jpg',
          'voiceNameAr': '',
          'isFajrVoice': false,
        });
      }

      DateTime atMinutes(DateTime day, int minutes) =>
          DateTime(day.year, day.month, day.day)
              .add(Duration(minutes: minutes));

      final int dayCount = entries.length ~/ 5;
      for (int day = 0; day < dayCount; day++) {
        final List<PrayerEntry> dayEntries =
            entries.sublist(day * 5, day * 5 + 5);
        final DateTime date = dayEntries.first.time;
        final bool isFriday = date.weekday == DateTime.friday;
        final DateTime? sunrise =
            day < sunriseTimes.length ? sunriseTimes[day] : null;
        final DateTime dhuhr = dayEntries[1].time;
        final DateTime maghrib = dayEntries[3].time;

        // الصلاة على النبي: يوم الجمعة أو جميع أيام الأسبوع.
        if (_bool(settings, 'salawatEnabled', true) &&
            (_bool(settings, 'salawatAllWeek', true) ||
                (isFriday && _bool(settings, 'salawatFriday', true)))) {
          final int count = _int(settings, 'salawatCount', 3);
          final List<int> hours = switch (count) {
            5 => const <int>[7, 10, 13, 16, 19],
            7 => const <int>[6, 8, 11, 13, 16, 18, 21],
            _ => const <int>[9, 13, 17],
          };
          for (final int hour in hours) {
            addGeneral(
              time: atMinutes(date, hour * 60),
              kind: 'salawat',
              titleAr: 'الصلاة على النبي محمد ﷺ',
              titleEn: 'Send blessings on Prophet Muhammad',
              bodyAr: 'اللهم صلِّ وسلم وبارك على سيدنا محمد',
              asset: const <String>[
                'assets/salawat/salli_ala_muhammad.mp3',
                'assets/salawat/la_tansa_zikrallah.mp3',
                'assets/salawat/salawat_madinah_child.mp3',
                'assets/salawat/salawat_ibrahimiyya_jumah_short.mp3',
                'assets/salawat/salawat_azwaj_jumah.mp3',
              ][_int(settings, 'salawatSound', 3).clamp(0, 4)],
            );
          }
        }

        // تذكير قراءة سورة الكهف يوم الجمعة في الميعاد المختار.
        if (isFriday && _bool(settings, 'kahfEnabled', true)) {
          addGeneral(
            time: atMinutes(date, _int(settings, 'kahfMinutes', 540)),
            kind: 'kahf',
            titleAr: 'تذكير بقراءة سورة الكهف',
            titleEn: 'Reminder to read Surah Al-Kahf',
            bodyAr: 'من قرأ سورة الكهف يوم الجمعة أضاء له من النور ما بين الجمعتين',
            asset: 'assets/sunrise/noor.mp3',
          );
        }

        // تنبيه الشروق بصوته المختار.
        if (sunrise != null && _bool(settings, 'sunriseEnabled', true)) {
          const List<String> sunriseAssets = <String>[
            'assets/sunrise/bird_1.mp3',
            'assets/sunrise/bird_2.mp3',
            'assets/sunrise/adhan_entry.mp3',
            'assets/sunrise/ya_rabb_repeated.mp3',
            'assets/sunrise/ya_rabb.mp3',
            'assets/sunrise/noor.mp3',
            'assets/sunrise/door_knock.mp3',
          ];
          final int idx = _int(settings, 'sunriseSound', 0)
              .clamp(0, sunriseAssets.length - 1);
          addGeneral(
            time: sunrise,
            kind: 'sunrise',
            titleAr: 'وقت الشروق',
            titleEn: 'Sunrise time',
            asset: sunriseAssets[idx],
          );
        }

        // تذكير صلاة الضحى بوقته وصوته المختارين.
        if (_bool(settings, 'duhaEnabled', false)) {
          final int duhaTime = _int(settings, 'duhaTime', 0);
          final DateTime? when = switch (duhaTime) {
            1 => dhuhr.subtract(const Duration(hours: 1)),
            2 => dhuhr.subtract(const Duration(hours: 2)),
            _ => sunrise?.add(const Duration(minutes: 20)),
          };
          if (when != null) {
            const List<String> duhaAssets = <String>[
              '',
              'assets/duha/sad_18.mp3',
              'assets/duha/duha_1_3.mp3',
            ];
            final int idx =
                _int(settings, 'duhaSound', 1).clamp(0, 2);
            addGeneral(
              time: when,
              kind: 'duha',
              titleAr: 'تذكير بصلاة الضحى',
              titleEn: 'Duha prayer reminder',
              asset: duhaAssets[idx],
            );
          }
        }

        // تذكير قيام الليل: الليل من المغرب لفجر اليوم التالي،
        // والثلث المختار يحدد الميعاد، والأخير هو الافتراضي.
        if (_bool(settings, 'qiyamEnabled', false) && day + 1 < dayCount) {
          final DateTime nextFajr = entries[(day + 1) * 5].time;
          final Duration night = nextFajr.difference(maghrib);
          final int third = _int(settings, 'qiyamThird', 2).clamp(0, 2);
          final DateTime when =
              maghrib.add(Duration(milliseconds: night.inMilliseconds * third ~/ 3));
          final int tone = _int(settings, 'qiyamTone', 0);
          addGeneral(
            time: when,
            kind: 'qiyam',
            titleAr: 'تذكير بقيام الليل',
            titleEn: 'Qiyam al-layl reminder',
            bodyAr: 'ومن الليل فتهجد به نافلة لك',
            asset: tone == 1
                ? 'assets/adhan/minshawi.mp3'
                : 'assets/adhan/alafasy.mp3',
          );
        }

        // تنبيهات الأذكار في أوقاتها المختارة.
        final bool voiceAlert = _bool(settings, 'adhkarVoiceAlert', true);
        final String adhkarAsset = voiceAlert ||
                _bool(settings, 'adhkarAutoPlay', true)
            ? 'assets/sunrise/noor.mp3'
            : '';
        if (_bool(settings, 'adhkarMorning', true)) {
          addGeneral(
            time: atMinutes(
                date, _int(settings, 'adhkarMorningMinutes', 540)),
            kind: 'adhkar_morning',
            titleAr: 'التنبيه بأذكار الصباح',
            titleEn: 'Morning adhkar reminder',
            asset: adhkarAsset,
            fullScreen: _bool(settings, 'adhkarShowScreen', true),
          );
        }
        if (_bool(settings, 'adhkarEvening', true)) {
          addGeneral(
            time: atMinutes(
                date, _int(settings, 'adhkarEveningMinutes', 1140)),
            kind: 'adhkar_evening',
            titleAr: 'التنبيه بأذكار المساء',
            titleEn: 'Evening adhkar reminder',
            asset: adhkarAsset,
            fullScreen: _bool(settings, 'adhkarShowScreen', true),
          );
        }
        if (_bool(settings, 'adhkarSleep', true)) {
          addGeneral(
            time: atMinutes(
                date, _int(settings, 'adhkarSleepMinutes', 1350)),
            kind: 'adhkar_sleep',
            titleAr: 'التنبيه بأذكار النوم',
            titleEn: 'Sleep adhkar reminder',
            asset: adhkarAsset,
            fullScreen: _bool(settings, 'adhkarShowScreen', true),
          );
        }

        // الأذكار العائمة: تنبيهات موزعة على اليوم حسب المعدل،
        // لأول يومين بس وتتجدد مع فتح التطبيق.
        if (day < 2 && _bool(settings, 'floatingAdhkar', false)) {
          final int rate = _int(settings, 'floatingRate', 3).clamp(0, 3);
          final int perDay = switch (rate) {
            0 => 20,
            1 => 14,
            2 => 7,
            _ => 2,
          };
          const List<String> phrases = <String>[
            'سبحان الله وبحمده',
            'لا إله إلا الله',
            'الله أكبر',
            'الحمد لله',
            'أستغفر الله',
            'اللهم صلِّ على محمد',
          ];
          for (int i = 0; i < perDay; i++) {
            final int minutes = 420 + (900 * i ~/ perDay);
            addGeneral(
              time: atMinutes(date, minutes),
              kind: 'floating_adhkar',
              titleAr: phrases[i % phrases.length],
              titleEn: 'Adhkar reminder',
              asset: '',
            );
          }
        }

        // ===== رمضان: مدفع الإفطار والمسحراتي =====
        final bool isRamadan = HijriCalendar.fromDate(date).hMonth == 9;
        if (isRamadan) {
          // مدفع رمضان عند أذان المغرب بالصوت المختار:
          // عشوائي بين صوتي المدفع، صوت فقط مدفع رمضان الفعلي،
          // موسيقى لسه من غير ملف موسيقي موثق فبيشتغل صوت المدفع.
          if (_bool(settings, 'ramadanCannonEnabled', false)) {
            final int mode =
                _int(settings, 'ramadanCannonMode', 1).clamp(0, 2);
            final String asset = switch (mode) {
              0 => date.day.isEven
                  ? 'assets/ramadan/cannon.mp3'
                  : 'assets/ramadan/cannon2.mp3',
              _ => 'assets/ramadan/cannon.mp3',
            };
            addGeneral(
              time: maghrib,
              kind: 'ramadan_cannon',
              titleAr: 'مدفع رمضان - وقت الإفطار',
              titleEn: 'Ramadan cannon - iftar time',
              bodyAr: 'اللهم لك صمت وعلى رزقك أفطرت',
              asset: asset,
            );
          }

          // المسحراتي في التوقيت المختار وبتكراره، بالصوت العام
          // المرخص المختار والمدمج في التطبيق. العشوائي يبدل بين
          // الصوتين حسب اليوم، وأي اختيار قديم محفوظ من قائمة
          // سابقة يرجع لعشوائي بأمان. التكرار: مرة، مرتين،
          // لا نهائي (كل 10 دقائق لحد الفجر).
          if (_bool(settings, 'ramadanMesaharatyEnabled', false)) {
            final int minutes =
                _int(settings, 'ramadanMesaharatyMinutes', 90);
            final int repeat =
                _int(settings, 'ramadanMesaharatyRepeat', 0).clamp(0, 2);
            final int sound =
                _int(settings, 'ramadanMesaharatySound', 0);
            final String mesaharatyAsset = switch (sound) {
              1 => 'assets/ramadan/mesaharaty_minia.mp3',
              2 => 'assets/ramadan/mesaharaty_tabla.mp3',
              _ => date.day.isEven
                  ? 'assets/ramadan/mesaharaty_minia.mp3'
                  : 'assets/ramadan/mesaharaty_tabla.mp3',
            };
            final DateTime first = atMinutes(date, minutes);
            final int count = switch (repeat) {
              1 => 2,
              2 => 12,
              _ => 1,
            };
            for (int i = 0; i < count; i++) {
              addGeneral(
                time: first.add(Duration(minutes: 10 * i)),
                kind: 'ramadan_mesaharaty',
                titleAr: 'المسحراتي - اصحى يا نايم',
                titleEn: 'Mesaharaty - wake up for suhoor',
                bodyAr: 'اصحى يا نايم وحد الدايم، وقت السحور',
                asset: mesaharatyAsset,
              );
            }
          }
        }
      }
    }

    // ===== تذكير مناسبات التقويم الهجري =====
    // كل مناسبة فعّل المستخدم جرسها في التقويم تتجدول لأقرب
    // موعد جاي لها، قبلها بيوم أو في يومها الساعة ٩ صباحًا،
    // حتى لو الموعد بعد أفق السبعة أيام؛ الحدث يتخزن أصليًا
    // ويعاد جدولته بعد إعادة تشغيل الهاتف، ويتجدد مع فتح
    // التطبيق. الإشعار بنفس شكل إشعارات التطبيق المميز.
    const List<(int, int, String, String)> hijriOccasions =
        <(int, int, String, String)>[
      (1, 1, 'رأس السنة الهجرية', 'Islamic New Year'),
      (1, 10, 'يوم عاشوراء', 'Day of Ashura'),
      (3, 12, 'ذكرى المولد النبوي الشريف', "Prophet Muhammad's Birthday"),
      (7, 27, 'ذكرى الإسراء والمعراج', "Isra and Mi'raj"),
      (8, 15, 'ليلة النصف من شعبان', "Mid-Sha'ban Night"),
      (9, 1, 'بداية شهر رمضان المبارك', 'Start of Ramadan'),
      (9, 27, 'ليلة السابع والعشرين من رمضان', '27th Night of Ramadan'),
      (10, 1, 'عيد الفطر المبارك', 'Eid al-Fitr'),
      (12, 9, 'يوم عرفة', 'Day of Arafah'),
      (12, 10, 'عيد الأضحى المبارك', 'Eid al-Adha'),
      (12, 11, 'أيام التشريق', 'Days of Tashreeq'),
    ];
    const List<String> hijriMonthsAr = <String>[
      'محرم', 'صفر', 'ربيع الأول', 'ربيع الآخر', 'جمادى الأولى',
      'جمادى الآخرة', 'رجب', 'شعبان', 'رمضان', 'شوال',
      'ذو القعدة', 'ذو الحجة',
    ];
    String arabicNum(int value) {
      const List<String> digits = <String>[
        '٠', '١', '٢', '٣', '٤', '٥', '٦', '٧', '٨', '٩',
      ];
      return '$value'.split('').map((String c) {
        final int? d = int.tryParse(c);
        return d == null ? c : digits[d];
      }).join();
    }

    final int currentHijriYear = HijriCalendar.fromDate(now).hYear;
    for (final (int month, int day, String nameAr, String nameEn)
        in hijriOccasions) {
      final int mode =
          _int(settings, 'occasionReminder_${month}_$day', -1);
      if (mode < 0) {
        continue;
      }
      DateTime? reminderTime;
      for (final int year in <int>[currentHijriYear, currentHijriYear + 1]) {
        final DateTime occasionDate =
            HijriCalendar().hijriToGregorian(year, month, day);
        final DateTime at = DateTime(
          occasionDate.year,
          occasionDate.month,
          occasionDate.day,
          9,
        ).subtract(Duration(days: mode == 1 ? 1 : 0));
        if (at.isAfter(now)) {
          reminderTime = at;
          break;
        }
      }
      if (reminderTime == null) {
        continue;
      }
      events.add(<String, dynamic>{
        'id': 740000 + month * 100 + day,
        'timeMillis': reminderTime.millisecondsSinceEpoch,
        'kind': 'hijri_occasion',
        'prayer': '',
        'titleAr': mode == 1 ? 'غدًا $nameAr' : 'اليوم $nameAr',
        'titleEn': mode == 1
            ? 'Tomorrow: $nameEn'
            : 'Today: $nameEn',
        'bodyAr':
            '${arabicNum(day)} ${hijriMonthsAr[month - 1]}، على تقويم أم القرى',
        'asset': 'assets/sunrise/noor.mp3',
        'secondAsset': null,
        'volume': 0.8,
        'overrideVolume': false,
        'fullScreen': false,
        'stopByFlip': _bool(settings, 'stopByFlip', true),
        'stopByVolume': false,
        'themeAsset': 'assets/adhan_themes/default.jpg',
        'voiceNameAr': '',
        'isFajrVoice': false,
      });
    }

    try {
      await _channel.invokeMethod<void>('scheduleAdhanAlarms', events);
    } on MissingPluginException {
      // منصة غير أندرويد: لا جدولة أصلية.
    } on PlatformException {
      // فشل الجدولة لا يعطل التطبيق؛ يعاد المحاولة مع فتحه.
    }
  }

  /// الإشعار الدائم: صلاة قادمة وعد تنازلي في الستارة.
  static Future<void> updatePersistentNotification({
    required bool enabled,
    required String title,
    required int whenMillis,
  }) async {
    try {
      await _channel.invokeMethod<void>(
        'setPersistentNotification',
        <String, dynamic>{
          'enabled': enabled,
          'title': title,
          'whenMillis': whenMillis,
        },
      );
    } on MissingPluginException {
      // منصة غير أندرويد.
    } on PlatformException {
      // فشل الإشعار لا يعطل التطبيق.
    }
  }

  /// حالة أذونات الهاتف من غير فتح أي صفحة إعدادات:
  /// notifications, exactAlarm, fullScreen, battery.
  static Future<Map<String, bool>> checkPermissions() async {
    try {
      final Map<dynamic, dynamic>? result =
          await _channel.invokeMapMethod<dynamic, dynamic>(
        'checkAdhanPermissions',
      );
      if (result == null) {
        return const <String, bool>{};
      }
      return result.map(
        (dynamic k, dynamic v) =>
            MapEntry<String, bool>('$k', v == true),
      );
    } on MissingPluginException {
      return const <String, bool>{};
    } on PlatformException {
      return const <String, bool>{};
    }
  }

  static Future<Map<String, bool>> requestPermissions() =>
      checkPermissions();

  /// يفتح مكان خطوة إذن واحدة في إعدادات النظام:
  /// notifications, exactAlarm, fullScreen, notificationDisplay,
  /// lockScreenDisplay, backgroundPopup, battery, autostart.
  static Future<void> openPermissionSetting(String step) async {
    try {
      await _channel.invokeMethod<void>(
        'openAdhanPermissionSetting',
        <String, dynamic>{'step': step},
      );
    } on MissingPluginException {
      // منصة غير أندرويد.
    } on PlatformException {
      // صفحة الإعدادات مش متاحة على الجهاز.
    }
  }

  /// تنبيه تجريبي بعد دقيقة للتأكد إن المنبهات شغالة فعلًا.
  static Future<void> scheduleTest() async {
    try {
      await _channel.invokeMethod<void>('scheduleTestAdhan');
    } on MissingPluginException {
      // منصة غير أندرويد.
    } on PlatformException {
      // فشل الجدولة التجريبية.
    }
  }
}
