import 'package:flutter/widgets.dart';

import '../models/adhkar_models.dart';

/// نصوص الواجهة بالعربية والإنجليزية والفرنسية والإندونيسية
/// والتركية والأردو دون حزم i18n خارجية. النصوص الدينية
/// والقرآنية لا تُترجم هنا؛ ترجمة الواجهة فقط.
class AppStrings {
  const AppStrings._(this.languageCode);

  final String languageCode;

  bool get isArabic => languageCode == 'ar';

  /// العربية والأردو من اليمين، وباقي اللغات من الشمال.
  bool get isRtl => languageCode == 'ar' || languageCode == 'ur';

  static const List<Locale> supportedLocales = <Locale>[
    Locale('ar'),
    Locale('en'),
    Locale('fr'),
    Locale('id'),
    Locale('tr'),
    Locale('ur'),
  ];

  /// نص شاشة الترحيب المعتمد حرفيًا دون أي تعديل.
  static const String welcomeMessageArabic =
      'رفيق الدرب تطبيق مجانى خالص لوجه الله تعالى وخالى تماماً من الاعلانات نسألكم الدعاء بظهر الغيب.';

  static const String welcomeMessageEnglish =
      'Rafiq Al Darb is an app purely for the sake of Allah, completely free '
      'of advertisements. We ask you to remember us in your prayers.';

  static const String developerName = 'ايهاب الدسوقى';

  String get localizedDeveloperName =>
      _t(developerName, 'Ehab El-Desouky');

  /// البسملة بالرسم العثماني المعتمد.
  static const String basmala =
      'بِسْمِ اللَّهِ الرَّحْمَٰنِ الرَّحِيمِ';

  static AppStrings of(BuildContext context) {
    return fromLocale(Localizations.localeOf(context));
  }

  static AppStrings fromLocale(Locale locale) {
    const Set<String> supported = <String>{
      'ar', 'en', 'fr', 'id', 'tr', 'ur',
    };
    return AppStrings._(
      supported.contains(locale.languageCode) ? locale.languageCode : 'ar',
    );
  }

  /// ترجمة نص واجهة إنجليزي للغة المطلوبة، والإنجليزية نفسها
  /// هي البديل الصريح لأي نص لسه ما اتترجمش.
  static String translate(String languageCode, String en) {
    if (languageCode == 'en') return en;
    final Map<String, String>? table = _translations[languageCode];
    if (table == null) return en;
    final String? direct = table[en];
    if (direct != null) return direct;
    // نصوص فيها قيم متغيرة (عدد، صفحة، درجة): القالب في الجدول
    // فيه $count ونحوها، فنطابقه ونحط القيم الحقيقية مكانها.
    for (final MapEntry<String, String> entry in table.entries) {
      if (!entry.key.contains(r'$')) continue;
      final List<String> names = <String>[];
      final StringBuffer pattern = StringBuffer('^');
      int last = 0;
      for (final RegExpMatch m
          in RegExp(r'\$\{?(\w+)\}?').allMatches(entry.key)) {
        pattern.write(RegExp.escape(entry.key.substring(last, m.start)));
        pattern.write(r'(.+?)');
        names.add(m.group(1)!);
        last = m.end;
      }
      pattern.write(RegExp.escape(entry.key.substring(last)));
      pattern.write(r'$');
      final RegExpMatch? match = RegExp(pattern.toString()).firstMatch(en);
      if (match == null) continue;
      String result = entry.value;
      for (int i = 0; i < names.length; i++) {
        result = result
            .replaceAll('\${${names[i]}}', match.group(i + 1)!)
            .replaceAll('\$${names[i]}', match.group(i + 1)!);
      }
      return result;
    }
    return en;
  }

  String _t(String ar, String en) =>
      isArabic ? ar : translate(languageCode, en);

  // ===== الهوية =====

  String get appName => isArabic ? arabicName : latinName;

  String get arabicName => 'رفيق الدرب';

  String get latinName => 'RAFIQ AL DARB';

  /// الاسم بالكتابة الأخرى، ويظهر فوق اسم التطبيق الأساسي.
  String get secondaryName => isArabic ? latinName : arabicName;

  String get slogan => _t(
        'كل ما يحتاجه المسلم في تطبيق واحد.',
        'Everything a Muslim needs, in one app.',
      );

  String get freeBadge => _t('مجاني تمامًا', 'Completely free');

  String get noAdsBadge => _t('بلا إعلانات', 'No ads');

  String get noTrackingBadge => _t('بلا تتبع', 'No tracking');

  String get languageButtonLabel => isArabic ? 'English' : 'العربية';

  /// رمز اللغة الحالية داخل زر تبديل اللغة على الرئيسية؛
  /// لغة التثبيت التانية تظهر هنا برمزها.
  String get languageCodeLabel => languageCode.toUpperCase();

  String get languageTooltip =>
      isArabic ? 'التبديل إلى الإنجليزية' : 'Switch to Arabic';

  String themeTooltip({required bool isDark}) => isDark
      ? _t('التبديل إلى الوضع الفاتح', 'Switch to light mode')
      : _t('التبديل إلى الوضع الداكن', 'Switch to dark mode');

  String get logoLabel =>
      _t('شعار تطبيق رفيق الدرب', 'Rafiq Al Darb app logo');

  String get appDescription => _t(
    'تطبيق إسلامي مجاني بالكامل لوجه الله تعالى، يعمل دون إنترنت للوظائف المتاحة محليًا.',
    'A completely free Islamic app for the sake of Allah, working offline for features available locally.',
  );

  String get freeNote => _t(
    'مجاني تمامًا لوجه الله تعالى — بلا إعلانات ولا مشتريات ولا اشتراكات ولا تتبع.',
    'Completely free for the sake of Allah — no ads, purchases, subscriptions, or tracking.',
  );

  // ===== الترحيب و«حول التطبيق» =====

  String get welcomeMessage => welcomeMessageArabic;

  String get welcomeTranslation => welcomeMessageEnglish;

  String get welcomeTranslationLabel => _t('الترجمة', 'Translation');

  String get close => _t('إغلاق', 'Close');

  String get back => _t('رجوع', 'Back');

  String get aboutApp => _t('حول التطبيق', 'About');

  String get developerLabel => _t('المطور', 'Developer');

  String get versionLabel => _t('الإصدار', 'Version');

  String get versionUnavailable => _t('غير متاح', 'Unavailable');

  String get versionSourceNote => _t(
    'يُقرأ رقم الإصدار من إعدادات البناء الفعلية للتطبيق.',
    'The version number is read from the actual build settings of the app.',
  );

  // ===== أوامر عامة =====

  String get save => _t('حفظ', 'Save');

  String get cancel => _t('إلغاء', 'Cancel');

  String get ok => _t('حسنًا', 'OK');

  String get retry => _t('إعادة المحاولة', 'Retry');

  String get go => _t('انتقال', 'Go');

  // ===== الشاشة الرئيسية =====

  String get editProfile => _t('تعديل الملف الشخصي', 'Edit profile');

  String get prayerTimesSection => _t('مواقيت الصلاة', 'Prayer times');

  String get quickAccess =>
      _t('الأقسام والخدمات الإسلامية', 'Islamic Sections & Services');

  String get viewAll => _t('عرض الكل', 'View all');

  String get nextPrayer => _t('الصلاة القادمة', 'Next prayer');

  String get home => _t('الرئيسية', 'Home');

  String get more => _t('المزيد', 'More');

  String get quranTabLabel => _t('القرآن', 'Quran');

  String get sunrise => _t('الشروق', 'Sunrise');

  String remainingTimeForPrayer(String prayerName) => isArabic
      ? 'الوقت المتبقي على صلاة $prayerName'
      : translate(languageCode, 'Time remaining for \$prayerName prayer')
          .replaceAll('\$prayerName', prayerName);

  String get remainingTime => _t('الوقت المتبقي', 'Time remaining');

  String get hoursLabel => _t('ساعة', 'Hours');

  String get minutesLabel => _t('دقيقة', 'Minutes');

  String get secondsLabel => _t('ثانية', 'Seconds');

  String get today => _t('اليوم', 'Today');

  String get tomorrow => _t('غدًا', 'Tomorrow');

  String get locationNotSet => _t('لم يُحدد الموقع', 'Location not set');

  String get locationUnknown =>
      _t('موقع محدد (اسم المدينة غير متاح)', 'Location detected (city name unavailable)');

  String get setLocation => _t('تحديد الموقع', 'Set location');

  String get refreshLocation => _t('تحديث الموقع', 'Refresh location');

  String get updateLocation => _t('تحديث الموقع', 'Update location');

  String get manualLocationName =>
      _t('إدخال اسم الموقع يدويًا', 'Enter location name manually');

  String get manualLocationHint => _t(
    'يمكنك إدخال المدينة والدولة يدويًا بعد تحديد الإحداثيات.',
    'You can enter the city and country manually after coordinates are detected.',
  );

  String get locationHint => _t(
    'اضغط على تحديث الموقع لتحديد المدينة والمواقيت.',
    'Tap refresh location to detect your city and prayer times.',
  );

  String get locationBusy => _t('جارٍ تحديد الموقع...', 'Detecting location...');

  String get locationUpdated =>
      _t('تم تحديث الموقع والمواقيت.', 'Location and prayer times updated.');

  String get locationNameUnavailable => _t(
    'تم تحديد الإحداثيات، لكن تعذر معرفة اسم المدينة. يمكنك إدخال الاسم يدويًا.',
    'Coordinates were detected, but the city name could not be resolved. You can enter it manually.',
  );

  String get locationServiceDisabled => _t(
    'خدمة الموقع مغلقة. فعّلها من إعدادات أندرويد ثم أعد المحاولة.',
    'Location service is off. Enable it from Android settings, then try again.',
  );

  String get locationPermissionDenied => _t(
    'تم رفض إذن الموقع. لا يمكن تحديد المواقيت بدون موقع.',
    'Location permission was denied. Prayer times cannot be set without a location.',
  );

  String get locationPermissionDeniedForever => _t(
    'إذن الموقع مرفوض نهائيًا. افتح إعدادات التطبيق لمنح الإذن ثم أعد المحاولة.',
    'Location permission is permanently denied. Open app settings, grant permission, then try again.',
  );

  String get locationFailed => _t(
    'تعذر تحديد الموقع. حاول مرة أخرى.',
    'Could not determine the location. Please try again.',
  );

  String get cityLabel => _t('المدينة', 'City');

  String get countryLabel => _t('الدولة', 'Country');

  String get prayerTimesNotAvailable => _t(
    'حدّد موقعك لعرض مواقيت الصلاة.',
    'Set your location to show prayer times.',
  );

  String get prayerMethodNote => _t(
    'المواقيت محسوبة محليًا بالمعادلات الفلكية وفق طريقة الهيئة المصرية العامة للمساحة (الفجر 19.5° والعشاء 17.5°). راجع تقويم مسجدك عند الحاجة.',
    'Prayer times are calculated locally using astronomical equations with the Egyptian General Authority of Survey method (Fajr 19.5°, Isha 17.5°). Check your local mosque timetable if needed.',
  );

  // ===== أسماء الأقسام =====

  String get quran => _t('المصحف', 'Quran');

  String get adhkar => _t('الأذكار', 'Adhkar');

  String get adhkarTitle => _t('أذكار المسلم', 'Muslim Adhkar');

  String get adhkarDoorsTitle => _t('رواتب الذكر اليومي', 'Daily dhikr routines');

  String get adhkarBannerTitle => _t(
    'ألا بذكر الله تطمئن القلوب',
    'Verily, in the remembrance of Allah do hearts find rest',
  );

  String get adhkarBannerBody => _t(
    'حصنك الحصين ووردك اليومي من هدى خير المرسلين ﷺ',
    'Your fortified fortress and daily portion from the guidance of the best of messengers ﷺ',
  );

  String get adhkarContinueTitle =>
      _t('متابعة قراءة الأذكار', 'Continue reading Adhkar');

  String get adhkarContinueButton =>
      _t('متابعة الذكر الآن', 'Continue now');

  String get adhkarPreviewTitle =>
      _t('معاينة الهيكل', 'Structure preview');

  String get adhkarPreviewBody => _t(
    'هذه معاينة للتصميم والتفاعلات فقط. لم يُضف أي محتوى شرعي قبل مراجعته واعتماده.',
    'This preview is for layout and interactions only. No religious content has been added before review and approval.',
  );

  String get adhkarPreviewItemTitle =>
      _t('عنصر تجريبي', 'Preview item');

  String get adhkarPreviewItemBody => _t(
    'البيانات الظاهرة هنا محايدة وتجريبية ولا تمثل ذكرًا معتمدًا.',
    'The data shown here is neutral test data and does not represent approved Adhkar content.',
  );

  String adhkarSectionName(AdhkarSectionId id) {
    return switch (id) {
      AdhkarSectionId.morning => _t('أذكار الصباح', 'Morning Adhkar'),
      AdhkarSectionId.evening => _t('أذكار المساء', 'Evening Adhkar'),
      AdhkarSectionId.sleep => _t('أذكار النوم', 'Adhkar before sleep'),
      AdhkarSectionId.waking => _t(
        'أذكار الاستيقاظ من النوم',
        'Adhkar after waking',
      ),
      AdhkarSectionId.afterPrayer => _t(
        'أذكار ما بعد السلام من الصلاة',
        'Adhkar after prayer',
      ),
      AdhkarSectionId.selected => _t('أذكار مختارة', 'Selected Adhkar'),
    };
  }

  String adhkarPrayerSessionName(AdhkarPrayerSession session) {
    return switch (session) {
      AdhkarPrayerSession.fajr => _t('الفجر', 'Fajr'),
      AdhkarPrayerSession.dhuhr => _t('الظهر', 'Dhuhr'),
      AdhkarPrayerSession.asr => _t('العصر', 'Asr'),
      AdhkarPrayerSession.maghrib => _t('المغرب', 'Maghrib'),
      AdhkarPrayerSession.isha => _t('العشاء', 'Isha'),
    };
  }

  String get adhkarFullscreen => _t('ملء الشاشة', 'Fullscreen');

  String get adhkarDiacritics =>
      _t('إظهار أو إخفاء التشكيل', 'Show or hide diacritics');

  String get adhkarDecreaseFont => _t('تصغير الخط', 'Decrease font');

  String get adhkarIncreaseFont => _t('تكبير الخط', 'Increase font');

  String get adhkarResetTitle => _t('إعادة ضبط العدادات', 'Reset counters');

  String get adhkarResetBody => _t(
    'سيتم تصفير عدادات هذا الباب لهذا اليوم. هل تريد المتابعة؟',
    'The counters for this section will be reset for today. Do you want to continue?',
  );

  String get adhkarResetConfirm => _t('نعم، إعادة ضبط', 'Yes, reset');

  String get adhkarFavorite => _t('المفضلة', 'Favorite');

  String get adhkarCopy => _t('نسخ', 'Copy');

  String get adhkarShare => _t('مشاركة', 'Share');

  String get adhkarCopied => _t('تم النسخ.', 'Copied.');

  String get adhkarShareUnavailable => _t(
    'تعذرت المشاركة من الجهاز الحالي.',
    'Sharing is unavailable on this device.',
  );

  String get adhkarNoVirtuePreview => _t(
    'لا توجد بيانات فضل في المعاينة.',
    'No virtue data is included in the preview.',
  );

  String get adhkarSourcePending => _t(
    'المصدر والتخريج ينتظران اعتماد المحتوى.',
    'Source and verification details await approved content.',
  );

  String get adhkarTapToCount => _t('اضغط للتسبيح', 'Tap to count');

  String adhkarTapToCountWithRemaining(String count) => _t(
    'اضغط للتسبيح (متبقي $count)',
    'Tap to count ($count remaining)',
  );

  String get adhkarDhikrCompletedBlessed =>
      _t('اكتمل الذكر المبارك', 'Dhikr completed');

  String get adhkarPreviewComplete =>
      _t('اكتمل الذكر', 'Dhikr completed');

  String adhkarItemsCount(int count) =>
      _t('$count ذكرًا', '$count adhkar');

  String get adhkarLoadingContent =>
      _t('جارٍ تحميل الأذكار…', 'Loading adhkar…');

  String adhkarContentLoadError(String details) => _t(
    'تعذر تحميل محتوى هذا الباب. $details',
    'Could not load this section. $details',
  );

  String adhkarRemaining(int count) => _t('متبقي $count', '$count remaining');

  String adhkarCounter(int done, int total) =>
      _t('$done من $total', '$done of $total');

  String get tasbih => _t('التسبيح', 'Tasbih');

  String get prayerTimes => _t('مواقيت الصلاة', 'Prayer times');

  String get qibla => _t('القبلة', 'Qibla');

  String get hijriCalendar => _t('التقويم الهجري', 'Hijri Calendar');

  String get hadith => _t('الأحاديث', 'Hadith');

  String get library => _t('المكتبة الإسلامية', 'Islamic Library');

  String get recitations => _t('إذاعات القرآن', 'Quran Radio');

  String get favorites => _t('المفضلة', 'Favorites');

  String get search => _t('البحث', 'Search');

  String get namesOfAllah => _t('أسماء الله الحسنى', '99 Names of Allah');

  String get settings => _t('الإعدادات', 'Settings');

  String get profile => _t('الملف الشخصي', 'Profile');

  String get notifications => _t('الإشعارات', 'Notifications');

  // ===== المصحف: الفهرس =====

  String get quranIndexTitle => _t('فهرس القرآن الكريم', 'Quran Index');

  String get surahsTab => _t('السور', 'Surahs');

  String get juzsTab => _t('الأجزاء', 'Juzs');

  String get pageTab => _t('الانتقال إلى صفحة', 'Go to page');

  String get searchSurahHint =>
      _t('ابحث عن سورة بالاسم أو الرقم...', 'Search surah by name or number...');

  String get meccan => _t('مكية', 'Meccan');

  String get medinan => _t('مدنية', 'Medinan');

  String surahType(bool isMeccan) => isMeccan ? meccan : medinan;

  String verses(int count) => _t('$count آيات', '$count verses');

  String surahSubtitle({
    required bool isMeccan,
    required int ayahs,
    required int page,
  }) {
    if (isArabic) {
      return '${surahType(isMeccan)} • $ayahs آيات • صفحة $page';
    }
    return translate(
      languageCode,
      '${surahType(isMeccan)} • $ayahs verses • page $page',
    );
  }

  String juzTitle(int juz) => _t('الجزء $juz', 'Juz $juz');

  String pageOf(int page) => _t('صفحة $page', 'Page $page');

  String pageNumberLabel(int page) => _t('صفحة $page', 'Page $page');

  String get enterPageHint =>
      _t('أدخل رقم الصفحة من 1 إلى 604', 'Enter a page number from 1 to 604');

  String get invalidPage => _t(
    'أدخل رقم صفحة صحيحًا بين 1 و604.',
    'Enter a valid page number between 1 and 604.',
  );

  String get quickPages => _t('انتقال سريع', 'Quick jump');

  String get noResults => _t('لا توجد نتائج مطابقة.', 'No matching results.');

  String get quranIndexLoadError =>
      _t('تعذر تحميل فهرس القرآن.', 'Could not load the Quran index.');

  // ===== المصحف: الصفحة والنص =====

  String juzLabel(int juz) => _t('الجزء $juz', 'Juz $juz');

  String hizbLabel(int hizb) => _t('الحزب $hizb', 'Hizb $hizb');

  String get quranContentUnavailableTitle =>
      _t('النص القرآني غير مضمّن بعد', 'Quran text is not bundled yet');

  String get quranContentUnavailableBody => _t(
    'لم يُضف نص المصحف في هذه المرحلة لأن إضافته تتطلب مصدرًا موثقًا وترخيصًا واضحًا. الواجهة والتنقل والتمرير جاهزة، وسيُربط النص عند اعتماد المصدر.',
    'The Quran text has not been added in this phase because it requires a verified source and a clear license. The interface, navigation, and scrolling are ready; the text will be connected once the source is approved.',
  );

  // ===== المصحف: أدوات القراءة =====

  String get readingToolsTitle => _t('أدوات المصحف', 'Reading tools');

  String get readingMode => _t('وضع القراءة', 'Reading mode');

  String get vertical => _t('رأسي', 'Vertical');

  String get horizontal => _t('أفقي', 'Horizontal');

  String get fontSize => _t('حجم الخط', 'Font size');

  String get appearance => _t('المظاهر', 'Appearance');

  String get nightMode => _t('الوضع الليلي', 'Night mode');

  String get pageColor => _t('لون المصحف', 'Page color');

  String get audio => _t('الصوتيات', 'Audio');

  String get reciter => _t('اختيار القارئ', 'Choose reciter');

  String get downloadRecitations =>
      _t('تنزيل التلاوات للاستماع دون إنترنت', 'Download recitations for offline listening');

  String get tafsir => _t('التفسير', 'Tafsir');

  String get translation => _t('الترجمة', 'Translation');

  String get searchQuran => _t('البحث في آيات القرآن', 'Search Quran verses');

  String get help => _t('مساعدة المصحف', 'Quran help');

  String get bookmarks => _t('العلامات المرجعية', 'Bookmarks');

  String get notAvailableYet =>
      _t('غير مكتمل في هذه المرحلة', 'Not completed in this phase');

  String get audioNote => _t(
    'اختيار القارئ وتنزيل التلاوات غير مكتمل: يتطلب ملفات صوتية مرخصة ومصدرًا موثوقًا.',
    'Reciter selection and downloading recitations are not complete: they require licensed audio files and a trusted source.',
  );

  String get tafsirNote => _t(
    'اختيار التفسير غير مكتمل: يتطلب التحقق من المصدر والترخيص.',
    'Choosing a Tafsir is not complete: it requires source and license verification.',
  );

  String get translationNote => _t(
    'اختيار الترجمة غير مكتمل: يتطلب ترجمة معتمدة ومرخصة.',
    'Choosing a translation is not complete: it requires an approved, licensed translation.',
  );

  String get searchNote => _t(
    'البحث في الآيات غير مكتمل: يتطلب تضمين النص القرآني الموثق أولًا.',
    'Verse search is not complete: it requires bundling the verified Quran text first.',
  );

  String get helpBody => _t(
        'التمرير الرأسي: اضغط زر السهمين في الشريط العلوي لبدء التمرير التلقائي، ثم استخدم (+) و(−) لتغيير السرعة، وزر الإيقاف/التشغيل لإيقاف الحركة أو استئنافها من الموضع نفسه.\n\nالوضع الأفقي: يقلب الصفحات أفقيًا وله سرعة مستقلة تمامًا عن سرعة الوضع الرأسي وعن حجم الخط.\n\nحجم الخط: من 18 إلى 36.\n\nالعلامة المرجعية: تحفظ الصفحة الحالية في قائمة العلامات.\n\nملاحظة: النص القرآني الموثق غير مضمّن بعد؛ الواجهة والتنقل والتمرير جاهزة لربطه.',
        'Vertical mode: tap the double-down-arrow button in the top bar to start auto-scroll, then use (+) and (−) to change speed, and Stop/Play to pause or resume from the same position.\n\nHorizontal mode: flips pages horizontally with a speed fully independent of vertical speed and font size.\n\nFont size: 18 to 36.\n\nBookmark: saves the current page in the bookmarks list.\n\nNote: the verified Quran text is not bundled yet; the interface, navigation, and scrolling are ready to connect it.',
      );

  // ===== التمرير التلقائي =====

  String get autoScroll => _t('التمرير التلقائي', 'Auto-scroll');

  String get stop => _t('إيقاف', 'Stop');

  String get play => _t('تشغيل', 'Play');

  String get speed => _t('السرعة', 'Speed');

  // ===== العلامات المرجعية =====

  String get addBookmark => _t('إضافة علامة مرجعية', 'Add bookmark');

  String get removeBookmark => _t('إزالة العلامة المرجعية', 'Remove bookmark');

  String get bookmarkAdded =>
      _t('تمت إضافة العلامة المرجعية.', 'Bookmark added.');

  String get bookmarkRemoved =>
      _t('تمت إزالة العلامة المرجعية.', 'Bookmark removed.');

  String get noBookmarks =>
      _t('لا توجد علامات مرجعية بعد.', 'No bookmarks yet.');

  String bookmarkPage(int page) => _t('صفحة $page', 'Page $page');

  // ===== الإعدادات =====

  String get theme => _t('المظهر', 'Appearance');

  String get darkMode => _t('الوضع الداكن', 'Dark mode');

  String get lightMode => _t('الوضع الفاتح', 'Light mode');

  String get language => _t('اللغة', 'Language');

  String get arabic => 'العربية';

  String get english => 'English';

  // ===== الملف الشخصي =====

  String get nameLabel => _t('الاسم', 'Name');

  /// اسم إرشادي يظهر عندما لا يكون هناك اسم محفوظ.
  String get userNamePlaceholder =>
      _t('مستخدم رفيق الدرب', 'Rafiq Al Darb User');

  String get nameHint => userNamePlaceholder;

  String get saveName => _t('حفظ الاسم', 'Save name');

  String get profileSaved =>
      _t('تم حفظ الملف الشخصي.', 'Profile saved.');

  String get chooseFromGallery =>
      _t('اختيار صورة من المعرض', 'Choose an image from gallery');

  String get presetAvatar => _t('أشكال رمزية', 'Preset avatars');

  String get imagePickFailed =>
      _t('تعذر اختيار الصورة.', 'Could not pick the image.');

  // ===== الإشعارات والأذان =====

  String get notificationsTitle =>
      _t('الإشعارات والأذان', 'Notifications and Adhan');

  String get notificationsPhaseNote => _t(
    'لم يُنفذ نظام الأذان والإشعارات في هذه المرحلة، ولن يطلب التطبيق إذن الإشعارات الآن.',
    'The Adhan and notifications system has not been implemented in this phase, and the app will not request notification permission now.',
  );

  String get adhanToggleTitle =>
      _t('تفعيل الأذان أو تعطيله', 'Enable or disable Adhan');

  String get perPrayerNotificationsTitle =>
      _t('التحكم في كل صلاة بصورة مستقلة', 'Per-prayer control');

  String get prePrayerAlertTitle => _t('التنبيه قبل الصلاة', 'Pre-prayer alert');

  String get soundVibrationTitle =>
      _t('الصوت والاهتزاز', 'Sound and vibration');

  String get adhanSoundOptionsTitle => _t(
    'خيارات صوت الأذان بعد التحقق من التراخيص',
    'Adhan sound options after license verification',
  );

  String get flipSilenceTitle => _t(
    'إسكات الأذان عند قلب الهاتف على وجهه (يحتاج مستشعرًا)',
    'Silence Adhan when the phone is face down (requires a sensor)',
  );

  String get notImplementedLabel =>
      _t('غير منفذ في هذه المرحلة', 'Not implemented in this phase');

  // ===== القبلة =====

  String get qiblaTitle => _t('القبلة', 'Qibla');

  String get qiblaNeedLocation => _t(
    'حدّد موقعك أولًا لعرض اتجاه القبلة.',
    'Set your location first to show the Qibla direction.',
  );

  String get qiblaCompassNote => _t(
    'الدرجة محسوبة من الشمال الحقيقي. البوصلة الحية غير منفذة في هذه المرحلة.',
    'The degree is calculated from true north. A live compass is not implemented in this phase.',
  );

  String get qiblaNorth => _t('الشمال', 'North');

  String qiblaBearing(int degrees) => _t(
    'اتجاه القبلة: $degrees° من الشمال',
    'Qibla direction: $degrees° from north',
  );

  String get qiblaAlignInstruction => _t(
    'حرّك الهاتف حتى تصل علامة الكعبة إلى النقطة.',
    'Move the phone until the Kaaba mark reaches the dot.',
  );

  String get qiblaAligned => _t(
    'الهاتف مقابل الكعبة الآن',
    'The phone is facing the Kaaba now',
  );

  String get qiblaFromNorth => _t('من الشمال', 'from north');

  String get qiblaCalibrate => _t('معايرة البوصلة', 'Calibrate compass');

  String get qiblaTiltWarning => _t(
    'ابق الهاتف في وضع أفقي لتحصل على قراءة أدق.',
    'Keep your phone level for a more accurate reading.',
  );

  // ===== مواقيت الصلاة =====

  String get prayerTimesTitle => _t('مواقيت الصلاة', 'Prayer times');

  String get methodLabel => _t('طريقة الحساب', 'Calculation method');

  String get methodEgypt =>
      _t('الهيئة المصرية العامة للمساحة', 'Egyptian General Authority of Survey');

  String get prayerSettings => _t('الصلاة ومواقيتها', 'Prayer and its times');

  String get asrMadhabLabel => _t('مذهب العصر', 'Asr madhab');

  String get asrStandard =>
      _t('الشافعي - المالكي - الحنبلي', 'Shafii - Maliki - Hanbali');

  String get asrHanafi => _t('الحنفي', 'Hanafi');

  String get manualAdjustmentLabel =>
      _t('تصحيح يدوي بالدقائق لكل صلاة', 'Manual adjustment in minutes per prayer');

  String get minutesShort => _t('دقيقة', 'min');

  String get placeAndMethodTitle =>
      _t('المكان وطريقة حساب الصلاة', 'Place and prayer calculation method');

  String get placeLabel => _t('المكان', 'Place');

  String get timeZoneLabel => _t('النطاق الزمني', 'Time zone');

  String get dstLabel => _t('التوقيت الصيفي', 'Daylight saving time');

  String get dstNote => _t(
    'إعدادات حفظ الطاقة أو التوقيت الصيفي: في حال كان هناك تأخير أو تقديم ساعة في جميع مواقيت الصلاة، يمكنك إصلاح ذلك عن طريق تفعيل أو تعطيل وضع التوقيت الصيفي. يستخدم ذلك الوضع في بعض الدول للتقليل من استهلاك الطاقة في الدولة في بعض فصول السنة.',
    'Energy saving or daylight saving settings: if all prayer times are one hour early or late, fix that by enabling or disabling daylight saving time. Some countries use it in some seasons to reduce energy consumption.',
  );

  String get changeRegion => _t('تغيير المنطقة', 'Change region');

  String get methodSubtitle => _t(
    'طريقة حساب مواقيت الصلاة المتبعة في بلدك',
    'The prayer time calculation method used in your country',
  );

  String get madhabLabel => _t('المذهب', 'Madhab');

  String get madhabSubtitle => _t(
    'المذهب المستخدم يعتمد على بلدك وهو يساهم في ضبط صلاة العصر',
    'The madhab used depends on your country and helps set the Asr prayer',
  );

  String get customAnglesTitle => _t('إعدادات خاصة', 'Custom settings');

  String get fajrAngleLabel => _t('زاوية الفجر', 'Fajr angle');

  String get ishaAngleLabel => _t('زاوية العشاء', 'Isha angle');

  String get degreesLabel => _t('درجة', 'degrees');

  String get editCustomAngles => _t('تعديل الزاويتين', 'Edit angles');

  String get placeHelpTitle =>
      _t('مواقيت الصلاة والأذان', 'Prayer times and adhan');

  String get placeHelpBody => _t(
    'المكان الحالي هو المدينة والبلد اللذان حُسبت لهما المواقيت. غيّر المنطقة من زر «تغيير المنطقة» لتحديث الموقع أو إدخال اسمه يدويًا، واضبط النطاق الزمني والتوقيت الصيفي وطريقة الحساب والمذهب من هذا القسم.',
    'The current place is the city and country the times are calculated for. Use Change region to update the location or enter its name manually, and set the time zone, daylight saving, calculation method and madhab in this section.',
  );

  String get settingsSaved => _t('تم الحفظ.', 'Saved.');

  String get prayerMethodNoteGeneral => _t(
    'المواقيت محسوبة محليًا بالمعادلات الفلكية وفق طريقة الحساب المختارة. راجع تقويم مسجدك عند الحاجة.',
    'Prayer times are calculated locally using astronomical equations with the selected method. Check your local mosque timetable if needed.',
  );

  // ===== الأقسام قيد التطوير =====

  String get comingSoon => _t('قيد التطوير', 'In progress');

  String get placeholderBody => _t(
    'تم تجهيز مكان هذا القسم، لكن محتواه لم يُضف بعد، ولن يُعرض محتوى غير موثق.',
    'This section is prepared, but its content has not been added yet; unverified content will not be shown.',
  );

  String get contentLicenseNote => _t(
    'سيُضاف المحتوى فقط بعد التحقق من المصدر والترخيص.',
    'Content will be added only after verifying its source and license.',
  );

  String get adhkarDescription => _t(
    'سيُضاف قسم الأذكار بمحتوى موثق من مصادر معتمدة.',
    'The Adhkar section will be added with content verified from trusted sources.',
  );

  String get tasbihDescription => _t(
    'سيُضاف عدّاد التسبيح مع حفظ العدد محليًا.',
    'The Tasbih counter will be added with local count saving.',
  );

  String get hijriCalendarDescription => _t(
    'ستُضاف صفحة التقويم الهجري الشهري.',
    'The monthly Hijri calendar page will be added.',
  );

  String get hadithDescription => _t(
    'ستُضاف الأحاديث النبوية بعد التحقق من المصادر والترخيص.',
    'Prophetic hadiths will be added after verifying sources and licensing.',
  );

  String get libraryDescription => _t(
    'ستُضاف المكتبة الإسلامية بعد التحقق من حقوق النشر.',
    'The Islamic library will be added after verifying copyright.',
  );

  String get recitationsDescription => _t(
    'ستُضاف التلاوات والراديو الإسلامي بمصادر وتراخيص موثوقة.',
    'Recitations and Islamic radio will be added with trusted sources and licenses.',
  );

  String get favoritesDescription => _t(
    'ستُضاف المفضلة بعد توفر المحتوى الموثق.',
    'Favorites will be added once verified content is available.',
  );

  String get searchDescription => _t(
    'سيتطلب البحث في المحتوى توفر النص الموثق أولًا.',
    'Content search requires the verified text to be available first.',
  );

  /// جداول ترجمة الواجهة: المفتاح النص الإنجليزي، والقيمة
  /// ترجمته. أي نص مش موجود يظهر بالإنجليزية صراحة.
  static const Map<String, Map<String, String>> _translations =
      <String, Map<String, String>>{
    'fr': <String, String>{
      '\$count adhkar': '\$count adhkar',
      '\$count remaining': '\$count restant',
      '\$count verses': '\$count versets',
      '\$done of \$total': '\$done sur \$total',
      '\${surahType(isMeccan)} • \$ayahs verses • page \$page': '\${surahType(isMeccan)} • \$ayahs versets • page \$page',
      '99 Names of Allah': '99 noms d\'Allah',
      'A completely free Islamic app for the sake of Allah, working offline for features available locally.': 'Une application islamique entièrement gratuite pour l\'amour d\'Allah, fonctionnant hors ligne pour les fonctionnalités disponibles localement.',
      'AR': 'AR',
      'About': 'À propos',
      'Add bookmark': 'Ajouter un signet',
      'Adhan alert settings': 'Paramètres d\'alerte de l\'adhan',
      'Adhan sound options after license verification': 'Options de son de l\'Adhan après vérification de la licence',
      'Adhkar': 'Adhkar',
      'Adhkar after prayer': 'Adhkar après la prière',
      'Adhkar after waking': 'Adhkar après le réveil',
      'Adhkar before sleep': 'Adhkar avant de dormir',
      'App themes': 'Thèmes de l\'application',
      'Appearance': 'Apparence',
      'Asr': 'Asr',
      'Asr madhab': 'Madhab pour l\'Asr',
      'Audio': 'Audio',
      'Auto-scroll': 'Défilement automatique',
      'Automatic': 'Automatique',
      'Automatic location': 'Localisation automatique',
      'Autostart': 'Démarrage automatique',
      'Back': 'Retour',
      'Bookmark added.': 'Signet ajouté.',
      'Bookmark removed.': 'Signet supprimé.',
      'Bookmarks': 'Signets',
      'Calculation method': 'Méthode de calcul',
      'Calculation: Egyptian General Authority of Survey': 'Calcul : Egyptian General Authority of Survey',
      'Calibrate compass': 'Calibrer la boussole',
      'Cancel': 'Annuler',
      'Change region': 'Changer de région',
      'Choose an image from gallery': 'Choisir une image dans la galerie',
      'Choose reciter': 'Choisir le récitant',
      'Choosing a Tafsir is not complete: it requires source and license verification.': 'Le choix d\'un Tafsir n\'est pas terminé : il nécessite la vérification de la source et de la licence.',
      'Choosing a translation is not complete: it requires an approved, licensed translation.': 'Le choix d\'une traduction n\'est pas terminé : il nécessite une traduction approuvée et sous licence.',
      'City': 'Ville',
      'City name, e.g. Alexandria, Egypt': 'Nom de la ville, par ex. Alexandria, Egypt',
      'City not found, check the name and retry': 'Ville introuvable, vérifiez le nom et réessayez',
      'Close': 'Fermer',
      'Completely free': 'Entièrement gratuit',
      'Completely free for the sake of Allah — no ads, purchases, subscriptions, or tracking.': 'Entièrement gratuit pour Allah — sans publicité, achats, abonnements ni suivi.',
      'Content search requires the verified text to be available first.': 'La recherche de contenu nécessite d\'abord que le texte vérifié soit disponible.',
      'Content will be added only after verifying its source and license.': 'Le contenu ne sera ajouté qu\'après vérification de sa source et de sa licence.',
      'Continue now': 'Continuer maintenant',
      'Continue reading Adhkar': 'Continuer la lecture des Adhkar',
      'Coordinates were detected, but the city name could not be resolved. You can enter it manually.': 'Les coordonnées ont été détectées, mais le nom de la ville n\'a pas pu être déterminé. Vous pouvez le saisir manuellement.',
      'Copied.': 'Copié.',
      'Copy': 'Copier',
      'Could not determine the location. Please try again.': 'Impossible de déterminer l\'emplacement. Veuillez réessayer.',
      'Could not load the Quran index.': 'Impossible de charger l\'index du Coran.',
      'Could not load this section. \$details': 'Impossible de charger cette section. \$details',
      'Could not pick the image.': 'Impossible de choisir l\'image.',
      'Country': 'Pays',
      'Custom settings': 'Paramètres personnalisés',
      'Daily dhikr routines': 'Routines quotidiennes de dhikr',
      'Dark background': 'Fond sombre',
      'Dark mode': 'Mode sombre',
      'Daylight saving is off': 'L\'heure d\'été est désactivée',
      'Daylight saving time': 'Heure d\'été',
      'Decrease font': 'Réduire la police',
      'Details': 'Détails',
      'Detecting location...': 'Détection de l\'emplacement...',
      'Developer': 'Développeur',
      'Dhikr completed': 'Dhikr terminé',
      'Dhuhr': 'Dhuhr',
      'Display pop-up windows while running in the background': 'Afficher les fenêtres contextuelles pendant l\'exécution en arrière-plan',
      'Download recitations for offline listening': 'Télécharger les récitations pour une écoute hors ligne',
      'EN': 'EN',
      'Edit angles': 'Modifier les angles',
      'Edit profile': 'Modifier le profil',
      'Egyptian General Authority of Survey': 'Egyptian General Authority of Survey',
      'Ehab El-Desouky': 'Ehab El-Desouky',
      'Enable': 'Activer',
      'Enable autostart for Rafiq Al Darb, then come back': 'Activez le démarrage automatique pour Rafiq Al Darb, puis revenez',
      'Enable floating notifications and lock-screen display, then come back': 'Activez les notifications flottantes et l\'affichage sur l\'écran de verrouillage, puis revenez',
      'Enable or disable Adhan': 'Activer ou désactiver l\'Adhan',
      'Energy saving or daylight saving settings: if all prayer times are one hour early or late, fix that by enabling or disabling daylight saving time. Some countries use it in some seasons to reduce energy consumption.': 'Paramètres d\'économie d\'énergie ou d\'heure d\'été : si tous les horaires de prière sont en avance ou en retard d\'une heure, corrigez cela en activant ou en désactivant l\'heure d\'été. Certains pays l\'utilisent à certaines saisons pour réduire la consommation d\'énergie.',
      'English': 'Anglais',
      'Enter a page number from 1 to 604': 'Entrez un numéro de page de 1 à 604',
      'Enter a valid page number between 1 and 604.': 'Entrez un numéro de page valide entre 1 et 604.',
      'Enter location name manually': 'Saisissez le nom du lieu manuellement',
      'Evening Adhkar': 'Adhkar du soir',
      'Everything a Muslim needs, in one app.': 'Tout ce dont un musulman a besoin, dans une seule application.',
      'Exact alarms': 'Alarmes exactes',
      'Fajr': 'Fajr',
      'Fajr angle': 'Angle du Fajr',
      'Favorite': 'Favori',
      'Favorites': 'Favoris',
      'Favorites will be added once verified content is available.': 'Les favoris seront ajoutés une fois le contenu vérifié disponible.',
      'Finish': 'Terminer',
      'First third of the night': 'Premier tiers de la nuit',
      'Floating and lock-screen notifications': 'Notifications flottantes et sur l\'écran de verrouillage',
      'Font size': 'Taille de police',
      'Full-screen display': 'Affichage plein écran',
      'Fullscreen': 'Plein écran',
      'Go': 'Aller',
      'Go to page': 'Aller à la page',
      'Hadith': 'Hadith',
      'Hajj and Umrah': 'Hajj et Omra',
      'Hanafi': 'Hanafi',
      'Hijri Calendar': 'Calendrier hégirien',
      'Hizb \$hizb': 'Hizb \$hizb',
      'Home': 'Accueil',
      'Horizontal': 'Horizontal',
      'Hours': 'Heures',
      'I agree': 'J\'accepte',
      'In app permissions enable Display pop-up windows while running in the background so the adhan screen opens by itself on time, then come back': 'Dans les autorisations de l\'application, activez Afficher les fenêtres contextuelles pendant l\'exécution en arrière-plan pour que l\'écran de l\'adhan s\'ouvre tout seul à l\'heure, puis revenez',
      'In app permissions enable Show on lock screen so the adhan scene appears over the lock, then come back': 'Dans les autorisations de l\'application, activez Afficher sur l\'écran de verrouillage pour que la scène de l\'adhan apparaisse par-dessus le verrouillage, puis revenez',
      'In progress': 'En cours',
      'Increase font': 'Agrandir la police',
      'Interactive adhan screen with natural scenery': 'Écran d\'adhan interactif avec paysage naturel',
      'Isha': 'Isha',
      'Isha angle': 'Angle de l\'Isha',
      'Islamic Library': 'Bibliothèque islamique',
      'Islamic Sections & Services': 'Sections et services islamiques',
      'Juz \$juz': 'Juz \$juz',
      'Juzs': 'Juz',
      'Keep your phone level for a more accurate reading.': 'Gardez votre téléphone à niveau pour une lecture plus précise.',
      'Language': 'Langue',
      'Last third of the night': 'Dernier tiers de la nuit',
      'Light background': 'Fond clair',
      'Light mode': 'Mode clair',
      'Loading adhkar…': 'Chargement des adhkar…',
      'Locating...': 'Localisation en cours...',
      'Location and prayer times updated.': 'Localisation et heures de prière mises à jour.',
      'Location detected (city name unavailable)': 'Localisation détectée (nom de la ville indisponible)',
      'Location not set': 'Emplacement non défini',
      'Location permission is permanently denied. Open app settings, grant permission, then try again.': 'L\'autorisation de localisation est refusée définitivement. Ouvrez les paramètres de l\'application, accordez l\'autorisation, puis réessayez.',
      'Location permission was denied. Prayer times cannot be set without a location.': 'L\'autorisation d\'accès à l\'emplacement a été refusée. Les horaires de prière ne peuvent pas être définis sans emplacement.',
      'Location service is off. Enable it from Android settings, then try again.': 'Le service de localisation est désactivé. Activez-le dans les paramètres Android, puis réessayez.',
      'Location settings': 'Paramètres de localisation',
      'Location was not determined, try manual search': 'La localisation n\'a pas pu être déterminée, essayez la recherche manuelle',
      'Madhab': 'Madhab',
      'Madhab: Shafi\\\'i - Maliki - Hanbali': 'Madhab : Shafi\'i - Maliki - Hanbali',
      'Maghrib': 'Maghrib',
      'Manual': 'Manuel',
      'Manual adjustment in minutes per prayer': 'Ajustement manuel en minutes par prière',
      'Manual city search': 'Recherche manuelle de ville',
      'Meccan': 'Mecquoise',
      'Medinan': 'Médinois',
      'Minutes': 'Minutes',
      'More': 'Plus',
      'Morning Adhkar': 'Adhkar du matin',
      'Move the phone until the Kaaba mark reaches the dot.': 'Déplacez le téléphone jusqu\'à ce que le repère de la Kaaba atteigne le point.',
      'Muslim Adhkar': 'Adhkar du musulman',
      'Name': 'Nom',
      'Next': 'Suivant',
      'Next prayer': 'Prochaine prière',
      'Night mode': 'Mode nuit',
      'No ads': 'Sans publicité',
      'No battery restrictions': 'Choisissez sans restriction pour que le système ne retarde jamais l\'adhan',
      'No bookmarks yet.': 'Aucun signet pour le moment.',
      'No matching results.': 'Aucun résultat correspondant.',
      'No tracking': 'Aucun suivi',
      'No virtue data is included in the preview.': 'Aucune donnée sur les mérites n\'est incluse dans l\'aperçu.',
      'North': 'Nord',
      'Not completed in this phase': 'Non terminé à cette étape',
      'Not implemented in this phase': 'Non implémenté dans cette phase',
      'Notification settings': 'Paramètres de notification',
      'Notifications': 'Notifications',
      'Notifications and Adhan': 'Notifications et Adhan',
      'Notifications permission': 'Autorisation des notifications',
      'OK': 'OK',
      'Or use manual search': 'Ou utilisez la recherche manuelle',
      'Page \$page': 'Page \$page',
      'Page color': 'Couleur de la page',
      'Per-prayer control': 'Contrôle par prière',
      'Persistent notification': 'Notification persistante',
      'Phone permissions': 'Autorisations du téléphone',
      'Place': 'Lieu',
      'Place and prayer calculation method': 'Lieu et méthode de calcul des prières',
      'Play': 'Lire',
      'Please agree to the terms and conditions first': 'Veuillez d\'abord accepter les conditions générales',
      'Prayer and its times': 'La prière et ses horaires',
      'Prayer settings': 'Paramètres de prière',
      'Prayer times': 'Heures de prière',
      'Prayer times and adhan': 'Horaires de prière et Adhan',
      'Prayer times are calculated locally using astronomical equations with the Egyptian General Authority of Survey method (Fajr 19.5°, Isha 17.5°). Check your local mosque timetable if needed.': 'Les horaires de prière sont calculés localement à l\'aide d\'équations astronomiques selon la méthode de l\'Egyptian General Authority of Survey (Fajr 19.5°, Isha 17.5°). Consultez l\'horaire de votre mosquée locale si nécessaire.',
      'Prayer times are calculated locally using astronomical equations with the selected method. Check your local mosque timetable if needed.': 'Les heures de prière sont calculées localement à l\'aide d\'équations astronomiques selon la méthode sélectionnée. Vérifiez l\'horaire de votre mosquée locale si nécessaire.',
      'Pre-prayer alert': 'Alerte avant la prière',
      'Preset avatars': 'Avatars prédéfinis',
      'Preview item': 'Aperçu de l\'élément',
      'Previous': 'Précédent',
      'Profile': 'Profil',
      'Profile saved.': 'Profil enregistré.',
      'Prophetic hadiths will be added after verifying sources and licensing.': 'Les hadiths prophétiques seront ajoutés après vérification des sources et des licences.',
      'Qibla': 'Qibla',
      'Qibla direction: \$degrees° from north': 'Direction de la Qibla : \$degrees° depuis le nord',
      'Qiyam al-layl reminder': 'Rappel de Qiyam al-layl',
      'Quick jump': 'Accès rapide',
      'Quran': 'Coran',
      'Quran Index': 'Index du Coran',
      'Quran Radio': 'Radio du Coran',
      'Quran help': 'Aide sur le Coran',
      'Quran text is not bundled yet': 'Le texte du Coran n\'est pas encore inclus',
      'Rafiq Al Darb User': 'Utilisateur de Rafiq Al Darb',
      'Rafiq Al Darb app logo': 'Logo de l\'application Rafiq Al Darb',
      'Ramadan': 'Ramadan',
      'Reading mode': 'Mode de lecture',
      'Reading tools': 'Outils de lecture',
      'Recitations and Islamic radio will be added with trusted sources and licenses.': 'Les récitations et la radio islamique seront ajoutées avec des sources fiables et des licences.',
      'Reciter selection and downloading recitations are not complete: they require licensed audio files and a trusted source.': 'La sélection du récitateur et le téléchargement des récitations ne sont pas terminés : ils nécessitent des fichiers audio sous licence et une source fiable.',
      'Refresh location': 'Actualiser la localisation',
      'Remove bookmark': 'Supprimer le signet',
      'Reset counters': 'Réinitialiser les compteurs',
      'Retry': 'Réessayer',
      'Save': 'Enregistrer',
      'Save changes': 'Enregistrer les modifications',
      'Save name': 'Enregistrer le nom',
      'Saved.': 'Enregistré.',
      'Search': 'Rechercher',
      'Search Quran verses': 'Rechercher des versets du Coran',
      'Search and save': 'Rechercher et enregistrer',
      'Search surah by name or number...': 'Rechercher une sourate par nom ou numéro...',
      'Searching...': 'Recherche en cours...',
      'Second third of the night': 'Deuxième tiers de la nuit',
      'Seconds': 'Secondes',
      'Selected Adhkar': 'Adhkar sélectionnés',
      'Set location': 'Définir l\'emplacement',
      'Set your location first to show the Qibla direction.': 'Définissez d\'abord votre localisation pour afficher la direction de la Qibla.',
      'Set your location to show prayer times.': 'Définissez votre localisation pour afficher les heures de prière.',
      'Settings': 'Paramètres',
      'Shafii - Maliki - Hanbali': 'Shafi\'i - Maliki - Hanbali',
      'Share': 'Partager',
      'Sharing is unavailable on this device.': 'Le partage n\'est pas disponible sur cet appareil.',
      'Show on lock screen': 'Afficher sur l\'écran de verrouillage',
      'Show or hide diacritics': 'Afficher ou masquer les signes diacritiques',
      'Silence Adhan when the phone is face down (requires a sensor)': 'Couper l\'Adhan lorsque le téléphone est face contre le bas (nécessite un capteur)',
      'Silent mode during prayer': 'Mode silencieux pendant la prière',
      'Skip': 'Ignorer',
      'So adhan and reminder notifications appear': 'Pour que les notifications d\'adhan et de rappel s\'affichent',
      'So the adhan calls exactly on time': 'Pour que l\'adhan retentisse exactement à l\'heure',
      'So the adhan scene lights the locked screen': 'Pour que la scène de l\'adhan illumine l\'écran verrouillé',
      'Sound and vibration': 'Son et vibration',
      'Source and verification details await approved content.': 'Les détails de la source et de la vérification attendent un contenu approuvé.',
      'Speed': 'Vitesse',
      'Stop': 'Arrêter',
      'Stop adhan by flipping the phone': 'Arrêter l\'adhan en retournant le téléphone',
      'Stop adhan with the volume buttons': 'Arrêter l\'adhan avec les boutons de volume',
      'Stories': 'Histoires',
      'Structure preview': 'Aperçu de la structure',
      'Sunrise': 'Lever du soleil',
      'Surahs': 'Sourates',
      'Switch to Arabic': 'Passer à l\'arabe',
      'Switch to dark mode': 'Passer au mode sombre',
      'Switch to light mode': 'Passer au mode clair',
      'Tafsir': 'Tafsir',
      'Tap refresh location to detect your city and prayer times.': 'Appuyez sur Actualiser la localisation pour détecter votre ville et les heures de prière.',
      'Tap to count': 'Appuyez pour compter',
      'Tap to count (\$count remaining)': 'Touchez pour compter (reste \$count)',
      'Tasbih': 'Tasbih',
      'Terms and conditions': 'Conditions générales',
      'The Adhan and notifications system has not been implemented in this phase, and the app will not request notification permission now.': 'Le système d\'Adhan et de notifications n\'a pas été implémenté dans cette phase, et l\'application ne demandera pas l\'autorisation de notification pour le moment.',
      'The Adhkar section will be added with content verified from trusted sources.': 'La section Adhkar sera ajoutée avec un contenu vérifié provenant de sources fiables.',
      'The Islamic library will be added after verifying copyright.': 'La bibliothèque islamique sera ajoutée après vérification des droits d\'auteur.',
      'The Quran text has not been added in this phase because it requires a verified source and a clear license. The interface, navigation, and scrolling are ready; the text will be connected once the source is approved.': 'Le texte du Coran n\'a pas été ajouté à cette étape car il nécessite une source vérifiée et une licence claire. L\'interface, la navigation et le défilement sont prêts ; le texte sera connecté une fois la source approuvée.',
      'The Tasbih counter will be added with local count saving.': 'Le compteur de Tasbih sera ajouté avec l\'enregistrement local du comptage.',
      'The counters for this section will be reset for today. Do you want to continue?': 'Les compteurs de cette section seront réinitialisés pour aujourd\'hui. Voulez-vous continuer ?',
      'The current place is the city and country the times are calculated for. Use Change region to update the location or enter its name manually, and set the time zone, daylight saving, calculation method and madhab in this section.': 'Le lieu actuel est la ville et le pays pour lesquels les horaires sont calculés. Utilisez Changer de région pour mettre à jour la localisation ou entrez son nom manuellement, et définissez le fuseau horaire, l\'heure d\'été, la méthode de calcul et le madhab dans cette section.',
      'The data shown here is neutral test data and does not represent approved Adhkar content.': 'Les données affichées ici sont des données de test neutres et ne représentent pas un contenu d\'Adhkar approuvé.',
      'The degree is calculated from true north. A live compass is not implemented in this phase.': 'Le degré est calculé à partir du nord vrai. Une boussole en direct n\'est pas mise en œuvre dans cette phase.',
      'The madhab used depends on your country and helps set the Asr prayer': 'Le madhab utilisé dépend de votre pays et aide à définir la prière d\'Asr',
      'The monthly Hijri calendar page will be added.': 'La page du calendrier hijri mensuel sera ajoutée.',
      'The phone is facing the Kaaba now': 'Le téléphone fait maintenant face à la Kaaba',
      'The prayer time calculation method used in your country': 'La méthode de calcul des horaires de prière utilisée dans votre pays',
      'The version number is read from the actual build settings of the app.': 'Le numéro de version est lu depuis les paramètres de build réels de l\'application.',
      'These are simple one-time steps so the adhan and reminders reach you on time. Tap Enable beside each step, set it in the phone settings, and come back to see the check mark. You can also finish them later from Settings.': 'Ce sont des étapes simples et uniques pour que l\'adhan et les rappels vous parviennent à l\'heure. Touchez Activer à côté de chaque étape, réglez-la dans les paramètres du téléphone, puis revenez pour voir la coche. Vous pouvez aussi les terminer plus tard depuis les Paramètres.',
      'This preview is for layout and interactions only. No religious content has been added before review and approval.': 'Cet aperçu sert uniquement à la mise en page et aux interactions. Aucun contenu religieux n\'a été ajouté avant examen et approbation.',
      'This section is prepared, but its content has not been added yet; unverified content will not be shown.': 'Cette section est préparée, mais son contenu n\'a pas encore été ajouté ; le contenu non vérifié ne sera pas affiché.',
      'Time remaining': 'Temps restant',
      'Time remaining for \$prayerName prayer': 'Temps restant pour la prière de \$prayerName',
      'Time remaining to the next prayer': 'Temps restant avant la prochaine prière',
      'Time zone': 'Fuseau horaire',
      'To use Rafiq Al Darb you must first agree to the terms and conditions.': 'Pour utiliser Rafiq Al Darb, vous devez d\'abord accepter les conditions générales.',
      'Today': 'Aujourd\'hui',
      'Tomorrow': 'Demain',
      'Translation': 'Traduction',
      'Unavailable': 'Indisponible',
      'Update location': 'Mettre à jour l\'emplacement',
      'Verily, in the remembrance of Allah do hearts find rest': 'Certes, c\'est dans le rappel d\'Allah que les cœurs trouvent le repos',
      'Verse search is not complete: it requires bundling the verified Quran text first.': 'La recherche de versets n\'est pas terminée : elle nécessite d\'abord l\'intégration du texte vérifié du Coran.',
      'Version': 'Version',
      'Vertical': 'Vertical',
      'Vertical mode: tap the double-down-arrow button in the top bar to start auto-scroll, then use (+) and (−) to change speed, and Stop/Play to pause or resume from the same position.\\n\\nHorizontal mode: flips pages horizontally with a speed fully independent of vertical speed and font size.\\n\\nFont size: 18 to 36.\\n\\nBookmark: saves the current page in the bookmarks list.\\n\\nNote: the verified Quran text is not bundled yet; the interface, navigation, and scrolling are ready to connect it.': 'Mode vertical : appuyez sur le bouton double flèche vers le bas dans la barre supérieure pour démarrer le défilement automatique, puis utilisez (+) et (−) pour modifier la vitesse, et Stop/Play pour mettre en pause ou reprendre à la même position.\\n\\nMode horizontal : fait défiler les pages horizontalement avec une vitesse totalement indépendante de la vitesse verticale et de la taille de police.\\n\\nTaille de police : 18 à 36.\\n\\nSignet : enregistre la page actuelle dans la liste des signets.\\n\\nRemarque : le texte vérifié du Coran n\'est pas encore intégré ; l\'interface, la navigation et le défilement sont prêts à le connecter.',
      'View all': 'Tout afficher',
      'Yes, reset': 'Oui, réinitialiser',
      'You can enter the city and country manually after coordinates are detected.': 'Vous pouvez saisir manuellement la ville et le pays après la détection des coordonnées.',
      'Your current place': 'Votre lieu actuel',
      'Your fortified fortress and daily portion from the guidance of the best of messengers ﷺ': 'Votre forteresse fortifiée et votre part quotidienne de la guidance du meilleur des messagers ﷺ',
      'battery': 'Aucune restriction de batterie',
      'degrees': 'degrés',
      'from north': 'depuis le nord',
      'min': 'min',
    },
    'id': <String, String>{
      '\$count adhkar': '\$count dzikir',
      '\$count remaining': '\$count tersisa',
      '\$count verses': '\$count ayat',
      '\$done of \$total': '\$done dari \$total',
      '\${surahType(isMeccan)} • \$ayahs verses • page \$page': '\${surahType(isMeccan)} • \$ayahs ayat • halaman \$page',
      '99 Names of Allah': '99 Nama Allah',
      'A completely free Islamic app for the sake of Allah, working offline for features available locally.': 'Aplikasi Islam yang sepenuhnya gratis karena Allah, berfungsi offline untuk fitur yang tersedia secara lokal.',
      'AR': 'AR',
      'About': 'Tentang',
      'Add bookmark': 'Tambah penanda',
      'Adhan alert settings': 'Pengaturan peringatan azan',
      'Adhan sound options after license verification': 'Opsi suara Adzan setelah verifikasi lisensi',
      'Adhkar': 'Dzikir',
      'Adhkar after prayer': 'Dzikir setelah salat',
      'Adhkar after waking': 'Zikir setelah bangun tidur',
      'Adhkar before sleep': 'Dzikir sebelum tidur',
      'App themes': 'Tema aplikasi',
      'Appearance': 'Tampilan',
      'Asr': 'Asar',
      'Asr madhab': 'Mazhab Asar',
      'Audio': 'Audio',
      'Auto-scroll': 'Gulir otomatis',
      'Automatic': 'Otomatis',
      'Automatic location': 'Lokasi otomatis',
      'Autostart': 'Mulai otomatis',
      'Back': 'Kembali',
      'Bookmark added.': 'Penanda ditambahkan.',
      'Bookmark removed.': 'Markah dihapus.',
      'Bookmarks': 'Penanda',
      'Calculation method': 'Metode perhitungan',
      'Calculation: Egyptian General Authority of Survey': 'Perhitungan: Egyptian General Authority of Survey',
      'Calibrate compass': 'Kalibrasi kompas',
      'Cancel': 'Batal',
      'Change region': 'Ubah wilayah',
      'Choose an image from gallery': 'Pilih gambar dari galeri',
      'Choose reciter': 'Pilih qari',
      'Choosing a Tafsir is not complete: it requires source and license verification.': 'Pemilihan Tafsir belum selesai: memerlukan verifikasi sumber dan lisensi.',
      'Choosing a translation is not complete: it requires an approved, licensed translation.': 'Pemilihan terjemahan belum selesai: memerlukan terjemahan yang disetujui dan berlisensi.',
      'City': 'Kota',
      'City name, e.g. Alexandria, Egypt': 'Nama kota, mis. Alexandria, Egypt',
      'City not found, check the name and retry': 'Kota tidak ditemukan, periksa namanya dan coba lagi',
      'Close': 'Tutup',
      'Completely free': 'Sepenuhnya gratis',
      'Completely free for the sake of Allah — no ads, purchases, subscriptions, or tracking.': 'Sepenuhnya gratis karena Allah — tanpa iklan, pembelian, langganan, atau pelacakan.',
      'Content search requires the verified text to be available first.': 'Pencarian konten memerlukan teks terverifikasi tersedia terlebih dahulu.',
      'Content will be added only after verifying its source and license.': 'Konten hanya akan ditambahkan setelah sumber dan lisensinya diverifikasi.',
      'Continue now': 'Lanjutkan sekarang',
      'Continue reading Adhkar': 'Lanjutkan membaca Dzikir',
      'Coordinates were detected, but the city name could not be resolved. You can enter it manually.': 'Koordinat terdeteksi, tetapi nama kota tidak dapat ditentukan. Anda dapat memasukkannya secara manual.',
      'Copied.': 'Disalin.',
      'Copy': 'Salin',
      'Could not determine the location. Please try again.': 'Tidak dapat menentukan lokasi. Silakan coba lagi.',
      'Could not load the Quran index.': 'Tidak dapat memuat indeks Al-Qur\'an.',
      'Could not load this section. \$details': 'Tidak dapat memuat bagian ini. \$details',
      'Could not pick the image.': 'Tidak dapat memilih gambar.',
      'Country': 'Negara',
      'Custom settings': 'Pengaturan khusus',
      'Daily dhikr routines': 'Rutinitas zikir harian',
      'Dark background': 'Latar belakang gelap',
      'Dark mode': 'Mode gelap',
      'Daylight saving is off': 'Waktu musim panas nonaktif',
      'Daylight saving time': 'Waktu musim panas',
      'Decrease font': 'Perkecil huruf',
      'Details': 'Detail',
      'Detecting location...': 'Mendeteksi lokasi...',
      'Developer': 'Pengembang',
      'Dhikr completed': 'Zikir selesai',
      'Dhuhr': 'Zuhur',
      'Display pop-up windows while running in the background': 'Tampilkan jendela pop-up saat berjalan di latar belakang',
      'Download recitations for offline listening': 'Unduh bacaan untuk didengarkan secara offline',
      'EN': 'EN',
      'Edit angles': 'Edit sudut',
      'Edit profile': 'Edit profil',
      'Egyptian General Authority of Survey': 'Egyptian General Authority of Survey',
      'Ehab El-Desouky': 'Ehab El-Desouky',
      'Enable': 'Aktifkan',
      'Enable autostart for Rafiq Al Darb, then come back': 'Aktifkan mulai otomatis untuk Rafiq Al Darb, lalu kembali',
      'Enable floating notifications and lock-screen display, then come back': 'Aktifkan notifikasi melayang dan tampilan layar kunci, lalu kembali',
      'Enable or disable Adhan': 'Aktifkan atau nonaktifkan Adzan',
      'Energy saving or daylight saving settings: if all prayer times are one hour early or late, fix that by enabling or disabling daylight saving time. Some countries use it in some seasons to reduce energy consumption.': 'Pengaturan penghematan energi atau waktu musim panas: jika semua waktu sholat satu jam lebih awal atau lebih lambat, perbaiki dengan mengaktifkan atau menonaktifkan waktu musim panas. Beberapa negara menggunakannya pada musim tertentu untuk mengurangi konsumsi energi.',
      'English': 'Inggris',
      'Enter a page number from 1 to 604': 'Masukkan nomor halaman dari 1 hingga 604',
      'Enter a valid page number between 1 and 604.': 'Masukkan nomor halaman yang valid antara 1 dan 604.',
      'Enter location name manually': 'Masukkan nama lokasi secara manual',
      'Evening Adhkar': 'Dzikir Petang',
      'Everything a Muslim needs, in one app.': 'Semua yang dibutuhkan seorang Muslim, dalam satu aplikasi.',
      'Exact alarms': 'Alarm tepat waktu',
      'Fajr': 'Subuh',
      'Fajr angle': 'Sudut Fajr',
      'Favorite': 'Favorit',
      'Favorites': 'Favorit',
      'Favorites will be added once verified content is available.': 'Favorit akan ditambahkan setelah konten terverifikasi tersedia.',
      'Finish': 'Selesai',
      'First third of the night': 'Sepertiga malam pertama',
      'Floating and lock-screen notifications': 'Notifikasi melayang dan layar kunci',
      'Font size': 'Ukuran huruf',
      'Full-screen display': 'Tampilan layar penuh',
      'Fullscreen': 'Layar penuh',
      'Go': 'Pergi',
      'Go to page': 'Ke halaman',
      'Hadith': 'Hadis',
      'Hajj and Umrah': 'Haji dan Umrah',
      'Hanafi': 'Hanafi',
      'Hijri Calendar': 'Kalender Hijriah',
      'Hizb \$hizb': 'Hizb \$hizb',
      'Home': 'Beranda',
      'Horizontal': 'Horizontal',
      'Hours': 'Jam',
      'I agree': 'Saya setuju',
      'In app permissions enable Display pop-up windows while running in the background so the adhan screen opens by itself on time, then come back': 'Di izin aplikasi, aktifkan Tampilkan jendela pop-up saat berjalan di latar belakang agar layar azan terbuka sendiri tepat waktu, lalu kembali',
      'In app permissions enable Show on lock screen so the adhan scene appears over the lock, then come back': 'Di izin aplikasi, aktifkan Tampilkan di layar kunci agar tampilan azan muncul di atas kunci, lalu kembali',
      'In progress': 'Sedang berlangsung',
      'Increase font': 'Perbesar huruf',
      'Interactive adhan screen with natural scenery': 'Layar azan interaktif dengan pemandangan alam',
      'Isha': 'Isya',
      'Isha angle': 'Sudut Isya',
      'Islamic Library': 'Perpustakaan Islam',
      'Islamic Sections & Services': 'Bagian & Layanan Islami',
      'Juz \$juz': 'Juz \$juz',
      'Juzs': 'Juz',
      'Keep your phone level for a more accurate reading.': 'Jaga ponsel Anda tetap rata untuk pembacaan yang lebih akurat.',
      'Language': 'Bahasa',
      'Last third of the night': 'Sepertiga malam terakhir',
      'Light background': 'Latar belakang terang',
      'Light mode': 'Mode terang',
      'Loading adhkar…': 'Memuat dzikir…',
      'Locating...': 'Menentukan lokasi...',
      'Location and prayer times updated.': 'Lokasi dan waktu salat diperbarui.',
      'Location detected (city name unavailable)': 'Lokasi terdeteksi (nama kota tidak tersedia)',
      'Location not set': 'Lokasi belum diatur',
      'Location permission is permanently denied. Open app settings, grant permission, then try again.': 'Izin lokasi ditolak secara permanen. Buka pengaturan aplikasi, berikan izin, lalu coba lagi.',
      'Location permission was denied. Prayer times cannot be set without a location.': 'Izin lokasi ditolak. Waktu sholat tidak dapat diatur tanpa lokasi.',
      'Location service is off. Enable it from Android settings, then try again.': 'Layanan lokasi mati. Aktifkan dari pengaturan Android, lalu coba lagi.',
      'Location settings': 'Pengaturan lokasi',
      'Location was not determined, try manual search': 'Lokasi tidak dapat ditentukan, coba pencarian manual',
      'Madhab': 'Mazhab',
      'Madhab: Shafi\\\'i - Maliki - Hanbali': 'Mazhab: Shafi\'i - Maliki - Hanbali',
      'Maghrib': 'Magrib',
      'Manual': 'Manual',
      'Manual adjustment in minutes per prayer': 'Penyesuaian manual dalam menit per salat',
      'Manual city search': 'Pencarian kota manual',
      'Meccan': 'Makkiyah',
      'Medinan': 'Madaniyah',
      'Minutes': 'Menit',
      'More': 'Lainnya',
      'Morning Adhkar': 'Dzikir pagi',
      'Move the phone until the Kaaba mark reaches the dot.': 'Gerakkan ponsel hingga tanda Ka\'bah mencapai titik.',
      'Muslim Adhkar': 'Dzikir Muslim',
      'Name': 'Nama',
      'Next': 'Berikutnya',
      'Next prayer': 'Sholat berikutnya',
      'Night mode': 'Mode malam',
      'No ads': 'Tanpa iklan',
      'No battery restrictions': 'Pilih tanpa batasan agar sistem tidak pernah menunda azan',
      'No bookmarks yet.': 'Belum ada penanda.',
      'No matching results.': 'Tidak ada hasil yang cocok.',
      'No tracking': 'Tanpa pelacakan',
      'No virtue data is included in the preview.': 'Tidak ada data keutamaan yang disertakan dalam pratinjau.',
      'North': 'Utara',
      'Not completed in this phase': 'Belum selesai pada tahap ini',
      'Not implemented in this phase': 'Belum diterapkan pada tahap ini',
      'Notification settings': 'Pengaturan notifikasi',
      'Notifications': 'Notifikasi',
      'Notifications and Adhan': 'Notifikasi dan Azan',
      'Notifications permission': 'Izin notifikasi',
      'OK': 'OK',
      'Or use manual search': 'Atau gunakan pencarian manual',
      'Page \$page': 'Halaman \$page',
      'Page color': 'Warna halaman',
      'Per-prayer control': 'Kontrol per salat',
      'Persistent notification': 'Notifikasi persisten',
      'Phone permissions': 'Izin ponsel',
      'Place': 'Tempat',
      'Place and prayer calculation method': 'Tempat dan metode perhitungan sholat',
      'Play': 'Putar',
      'Please agree to the terms and conditions first': 'Harap setujui syarat dan ketentuan terlebih dahulu',
      'Prayer and its times': 'Salat dan waktunya',
      'Prayer settings': 'Pengaturan salat',
      'Prayer times': 'Waktu salat',
      'Prayer times and adhan': 'Waktu salat dan azan',
      'Prayer times are calculated locally using astronomical equations with the Egyptian General Authority of Survey method (Fajr 19.5°, Isha 17.5°). Check your local mosque timetable if needed.': 'Waktu salat dihitung secara lokal menggunakan persamaan astronomi dengan metode Egyptian General Authority of Survey (Fajr 19.5°, Isha 17.5°). Periksa jadwal masjid setempat jika diperlukan.',
      'Prayer times are calculated locally using astronomical equations with the selected method. Check your local mosque timetable if needed.': 'Waktu salat dihitung secara lokal menggunakan persamaan astronomi dengan metode yang dipilih. Periksa jadwal masjid setempat jika diperlukan.',
      'Pre-prayer alert': 'Peringatan sebelum salat',
      'Preset avatars': 'Avatar bawaan',
      'Preview item': 'Pratinjau item',
      'Previous': 'Sebelumnya',
      'Profile': 'Profil',
      'Profile saved.': 'Profil disimpan.',
      'Prophetic hadiths will be added after verifying sources and licensing.': 'Hadis Nabi akan ditambahkan setelah sumber dan lisensi diverifikasi.',
      'Qibla': 'Kiblat',
      'Qibla direction: \$degrees° from north': 'Arah kiblat: \$degrees° dari utara',
      'Qiyam al-layl reminder': 'Pengingat Qiyam al-layl',
      'Quick jump': 'Lompat cepat',
      'Quran': 'Al-Qur\'an',
      'Quran Index': 'Indeks Al-Qur\'an',
      'Quran Radio': 'Radio Al-Qur\'an',
      'Quran help': 'Bantuan Al-Qur\'an',
      'Quran text is not bundled yet': 'Teks Al-Qur\'an belum disertakan',
      'Rafiq Al Darb User': 'Pengguna Rafiq Al Darb',
      'Rafiq Al Darb app logo': 'Logo aplikasi Rafiq Al Darb',
      'Ramadan': 'Ramadan',
      'Reading mode': 'Mode baca',
      'Reading tools': 'Alat baca',
      'Recitations and Islamic radio will be added with trusted sources and licenses.': 'Tilawah dan radio Islami akan ditambahkan dengan sumber tepercaya dan lisensi.',
      'Reciter selection and downloading recitations are not complete: they require licensed audio files and a trusted source.': 'Pemilihan qari dan pengunduhan tilawah belum selesai: keduanya memerlukan file audio berlisensi dan sumber tepercaya.',
      'Refresh location': 'Perbarui lokasi',
      'Remove bookmark': 'Hapus penanda',
      'Reset counters': 'Atur ulang penghitung',
      'Retry': 'Coba lagi',
      'Save': 'Simpan',
      'Save changes': 'Simpan perubahan',
      'Save name': 'Simpan nama',
      'Saved.': 'Tersimpan.',
      'Search': 'Cari',
      'Search Quran verses': 'Cari ayat Al-Qur\'an',
      'Search and save': 'Cari dan simpan',
      'Search surah by name or number...': 'Cari surah berdasarkan nama atau nomor...',
      'Searching...': 'Mencari...',
      'Second third of the night': 'Sepertiga malam kedua',
      'Seconds': 'Detik',
      'Selected Adhkar': 'Dzikir Pilihan',
      'Set location': 'Atur lokasi',
      'Set your location first to show the Qibla direction.': 'Tetapkan lokasi Anda terlebih dahulu untuk menampilkan arah Kiblat.',
      'Set your location to show prayer times.': 'Atur lokasi Anda untuk menampilkan waktu salat.',
      'Settings': 'Pengaturan',
      'Shafii - Maliki - Hanbali': 'Syafi\'i - Maliki - Hanbali',
      'Share': 'Bagikan',
      'Sharing is unavailable on this device.': 'Berbagi tidak tersedia di perangkat ini.',
      'Show on lock screen': 'Tampilkan di layar kunci',
      'Show or hide diacritics': 'Tampilkan atau sembunyikan harakat',
      'Silence Adhan when the phone is face down (requires a sensor)': 'Senyapkan Adzan saat ponsel menghadap ke bawah (memerlukan sensor)',
      'Silent mode during prayer': 'Mode senyap saat salat',
      'Skip': 'Lewati',
      'So adhan and reminder notifications appear': 'Agar notifikasi azan dan pengingat muncul',
      'So the adhan calls exactly on time': 'Agar azan berkumandang tepat waktu',
      'So the adhan scene lights the locked screen': 'Agar tampilan azan menyalakan layar terkunci',
      'Sound and vibration': 'Suara dan getaran',
      'Source and verification details await approved content.': 'Detail sumber dan verifikasi menunggu konten yang disetujui.',
      'Speed': 'Kecepatan',
      'Stop': 'Berhenti',
      'Stop adhan by flipping the phone': 'Hentikan azan dengan membalik ponsel',
      'Stop adhan with the volume buttons': 'Hentikan azan dengan tombol volume',
      'Stories': 'Kisah',
      'Structure preview': 'Pratinjau struktur',
      'Sunrise': 'Terbit matahari',
      'Surahs': 'Surah',
      'Switch to Arabic': 'Beralih ke bahasa Arab',
      'Switch to dark mode': 'Beralih ke mode gelap',
      'Switch to light mode': 'Beralih ke mode terang',
      'Tafsir': 'Tafsir',
      'Tap refresh location to detect your city and prayer times.': 'Ketuk perbarui lokasi untuk mendeteksi kota dan waktu salat Anda.',
      'Tap to count': 'Ketuk untuk menghitung',
      'Tap to count (\$count remaining)': 'Ketuk untuk menghitung (tersisa \$count)',
      'Tasbih': 'Tasbih',
      'Terms and conditions': 'Syarat dan ketentuan',
      'The Adhan and notifications system has not been implemented in this phase, and the app will not request notification permission now.': 'Sistem Adzan dan notifikasi belum diterapkan pada tahap ini, dan aplikasi tidak akan meminta izin notifikasi sekarang.',
      'The Adhkar section will be added with content verified from trusted sources.': 'Bagian Adhkar akan ditambahkan dengan konten yang terverifikasi dari sumber tepercaya.',
      'The Islamic library will be added after verifying copyright.': 'Perpustakaan Islam akan ditambahkan setelah memverifikasi hak cipta.',
      'The Quran text has not been added in this phase because it requires a verified source and a clear license. The interface, navigation, and scrolling are ready; the text will be connected once the source is approved.': 'Teks Al-Qur\'an belum ditambahkan pada tahap ini karena memerlukan sumber yang terverifikasi dan lisensi yang jelas. Antarmuka, navigasi, dan pengguliran sudah siap; teks akan dihubungkan setelah sumber disetujui.',
      'The Tasbih counter will be added with local count saving.': 'Penghitung tasbih akan ditambahkan dengan penyimpanan hitungan lokal.',
      'The counters for this section will be reset for today. Do you want to continue?': 'Penghitung untuk bagian ini akan diatur ulang untuk hari ini. Apakah Anda ingin melanjutkan?',
      'The current place is the city and country the times are calculated for. Use Change region to update the location or enter its name manually, and set the time zone, daylight saving, calculation method and madhab in this section.': 'Tempat saat ini adalah kota dan negara tempat waktu dihitung. Gunakan Ubah wilayah untuk memperbarui lokasi atau masukkan namanya secara manual, dan atur zona waktu, waktu musim panas, metode perhitungan, dan mazhab di bagian ini.',
      'The data shown here is neutral test data and does not represent approved Adhkar content.': 'Data yang ditampilkan di sini adalah data uji netral dan tidak mewakili konten Adhkar yang disetujui.',
      'The degree is calculated from true north. A live compass is not implemented in this phase.': 'Derajat dihitung dari utara sejati. Kompas langsung belum diterapkan pada tahap ini.',
      'The madhab used depends on your country and helps set the Asr prayer': 'Mazhab yang digunakan bergantung pada negara Anda dan membantu mengatur sholat Asar',
      'The monthly Hijri calendar page will be added.': 'Halaman kalender Hijriah bulanan akan ditambahkan.',
      'The phone is facing the Kaaba now': 'Ponsel sekarang menghadap Ka\'bah',
      'The prayer time calculation method used in your country': 'Metode perhitungan waktu salat yang digunakan di negara Anda',
      'The version number is read from the actual build settings of the app.': 'Nomor versi dibaca dari pengaturan build aplikasi yang sebenarnya.',
      'These are simple one-time steps so the adhan and reminders reach you on time. Tap Enable beside each step, set it in the phone settings, and come back to see the check mark. You can also finish them later from Settings.': 'Ini adalah langkah sederhana satu kali agar azan dan pengingat sampai kepada Anda tepat waktu. Ketuk Aktifkan di samping setiap langkah, atur di pengaturan ponsel, lalu kembali untuk melihat tanda centang. Anda juga dapat menyelesaikannya nanti dari Pengaturan.',
      'This preview is for layout and interactions only. No religious content has been added before review and approval.': 'Pratinjau ini hanya untuk tata letak dan interaksi. Belum ada konten keagamaan yang ditambahkan sebelum peninjauan dan persetujuan.',
      'This section is prepared, but its content has not been added yet; unverified content will not be shown.': 'Bagian ini telah disiapkan, tetapi kontennya belum ditambahkan; konten yang belum terverifikasi tidak akan ditampilkan.',
      'Time remaining': 'Waktu tersisa',
      'Time remaining for \$prayerName prayer': 'Waktu tersisa untuk salat \$prayerName',
      'Time remaining to the next prayer': 'Waktu tersisa hingga salat berikutnya',
      'Time zone': 'Zona waktu',
      'To use Rafiq Al Darb you must first agree to the terms and conditions.': 'Untuk menggunakan Rafiq Al Darb, Anda harus menyetujui syarat dan ketentuan terlebih dahulu.',
      'Today': 'Hari ini',
      'Tomorrow': 'Besok',
      'Translation': 'Terjemahan',
      'Unavailable': 'Tidak tersedia',
      'Update location': 'Perbarui lokasi',
      'Verily, in the remembrance of Allah do hearts find rest': 'Sesungguhnya, hanya dengan mengingat Allah hati menjadi tenteram',
      'Verse search is not complete: it requires bundling the verified Quran text first.': 'Pencarian ayat belum selesai: ini memerlukan penyertaan teks Al-Qur\'an yang terverifikasi terlebih dahulu.',
      'Version': 'Versi',
      'Vertical': 'Vertikal',
      'Vertical mode: tap the double-down-arrow button in the top bar to start auto-scroll, then use (+) and (−) to change speed, and Stop/Play to pause or resume from the same position.\\n\\nHorizontal mode: flips pages horizontally with a speed fully independent of vertical speed and font size.\\n\\nFont size: 18 to 36.\\n\\nBookmark: saves the current page in the bookmarks list.\\n\\nNote: the verified Quran text is not bundled yet; the interface, navigation, and scrolling are ready to connect it.': 'Mode vertikal: ketuk tombol panah ganda ke bawah di bilah atas untuk memulai gulir otomatis, lalu gunakan (+) dan (−) untuk mengubah kecepatan, dan Stop/Play untuk menjeda atau melanjutkan dari posisi yang sama.\\n\\nMode horizontal: membalik halaman secara horizontal dengan kecepatan yang sepenuhnya independen dari kecepatan vertikal dan ukuran huruf.\\n\\nUkuran huruf: 18 hingga 36.\\n\\nMarkah: menyimpan halaman saat ini dalam daftar markah.\\n\\nCatatan: teks Al-Qur\'an yang terverifikasi belum disertakan; antarmuka, navigasi, dan pengguliran siap untuk menghubungkannya.',
      'View all': 'Lihat semua',
      'Yes, reset': 'Ya, atur ulang',
      'You can enter the city and country manually after coordinates are detected.': 'Anda dapat memasukkan kota dan negara secara manual setelah koordinat terdeteksi.',
      'Your current place': 'Tempat Anda saat ini',
      'Your fortified fortress and daily portion from the guidance of the best of messengers ﷺ': 'Benteng kokoh Anda dan bagian harian Anda dari petunjuk sebaik-baik rasul ﷺ',
      'battery': 'Tanpa batasan baterai',
      'degrees': 'derajat',
      'from north': 'dari utara',
      'min': 'mnt',
    },
    'tr': <String, String>{
      '\$count adhkar': '\$count zikir',
      '\$count remaining': '\$count kaldı',
      '\$count verses': '\$count ayet',
      '\$done of \$total': '\$done / \$total',
      '\${surahType(isMeccan)} • \$ayahs verses • page \$page': '\${surahType(isMeccan)} • \$ayahs ayet • sayfa \$page',
      '99 Names of Allah': 'Allah\'ın 99 İsmi',
      'A completely free Islamic app for the sake of Allah, working offline for features available locally.': 'Allah rızası için tamamen ücretsiz bir İslami uygulama, yerel olarak kullanılabilen özellikler için çevrimdışı çalışır.',
      'AR': 'AR',
      'About': 'Hakkında',
      'Add bookmark': 'Yer işareti ekle',
      'Adhan alert settings': 'Ezan uyarısı ayarları',
      'Adhan sound options after license verification': 'Lisans doğrulamasından sonra Ezan sesi seçenekleri',
      'Adhkar': 'Zikirler',
      'Adhkar after prayer': 'Namazdan sonra zikirler',
      'Adhkar after waking': 'Uyandıktan sonra Adhkar',
      'Adhkar before sleep': 'Uyumadan önce zikirler',
      'App themes': 'Uygulama temaları',
      'Appearance': 'Görünüm',
      'Asr': 'İkindi',
      'Asr madhab': 'İkindi mezhebi',
      'Audio': 'Ses',
      'Auto-scroll': 'Otomatik kaydırma',
      'Automatic': 'Otomatik',
      'Automatic location': 'Otomatik konum',
      'Autostart': 'Otomatik başlatma',
      'Back': 'Geri',
      'Bookmark added.': 'Yer işareti eklendi.',
      'Bookmark removed.': 'Yer imi kaldırıldı.',
      'Bookmarks': 'Yer işaretleri',
      'Calculation method': 'Hesaplama yöntemi',
      'Calculation: Egyptian General Authority of Survey': 'Hesaplama: Egyptian General Authority of Survey',
      'Calibrate compass': 'Pusulayı kalibre et',
      'Cancel': 'İptal',
      'Change region': 'Bölgeyi değiştir',
      'Choose an image from gallery': 'Galeriden bir resim seç',
      'Choose reciter': 'Okuyucu seç',
      'Choosing a Tafsir is not complete: it requires source and license verification.': 'Tefsir seçimi tamamlanmadı: kaynak ve lisans doğrulaması gerektirir.',
      'Choosing a translation is not complete: it requires an approved, licensed translation.': 'Çeviri seçimi tamamlanmadı: onaylı ve lisanslı bir çeviri gerektirir.',
      'City': 'Şehir',
      'City name, e.g. Alexandria, Egypt': 'Şehir adı, örn. Alexandria, Egypt',
      'City not found, check the name and retry': 'Şehir bulunamadı, adı kontrol edip tekrar deneyin',
      'Close': 'Kapat',
      'Completely free': 'Tamamen ücretsiz',
      'Completely free for the sake of Allah — no ads, purchases, subscriptions, or tracking.': 'Allah rızası için tamamen ücretsiz — reklam, satın alma, abonelik veya takip yok.',
      'Content search requires the verified text to be available first.': 'İçerik araması, önce doğrulanmış metnin mevcut olmasını gerektirir.',
      'Content will be added only after verifying its source and license.': 'İçerik yalnızca kaynağı ve lisansı doğrulandıktan sonra eklenecektir.',
      'Continue now': 'Şimdi devam et',
      'Continue reading Adhkar': 'Zikirleri okumaya devam et',
      'Coordinates were detected, but the city name could not be resolved. You can enter it manually.': 'Koordinatlar algılandı, ancak şehir adı belirlenemedi. Manuel olarak girebilirsiniz.',
      'Copied.': 'Kopyalandı.',
      'Copy': 'Kopyala',
      'Could not determine the location. Please try again.': 'Konum belirlenemedi. Lütfen tekrar deneyin.',
      'Could not load the Quran index.': 'Kur\'an dizini yüklenemedi.',
      'Could not load this section. \$details': 'Bu bölüm yüklenemedi. \$details',
      'Could not pick the image.': 'Görsel seçilemedi.',
      'Country': 'Ülke',
      'Custom settings': 'Özel ayarlar',
      'Daily dhikr routines': 'Günlük zikir rutinleri',
      'Dark background': 'Koyu arka plan',
      'Dark mode': 'Koyu mod',
      'Daylight saving is off': 'Yaz saati kapalı',
      'Daylight saving time': 'Yaz saati uygulaması',
      'Decrease font': 'Yazı tipini küçült',
      'Details': 'Ayrıntılar',
      'Detecting location...': 'Konum algılanıyor...',
      'Developer': 'Geliştirici',
      'Dhikr completed': 'Zikir tamamlandı',
      'Dhuhr': 'Öğle',
      'Display pop-up windows while running in the background': 'Arka planda çalışırken açılır pencereleri göster',
      'Download recitations for offline listening': 'Çevrimdışı dinlemek için tilavetleri indir',
      'EN': 'EN',
      'Edit angles': 'Açıları düzenle',
      'Edit profile': 'Profili düzenle',
      'Egyptian General Authority of Survey': 'Egyptian General Authority of Survey',
      'Ehab El-Desouky': 'Ehab El-Desouky',
      'Enable': 'Etkinleştir',
      'Enable autostart for Rafiq Al Darb, then come back': 'Rafiq Al Darb için otomatik başlatmayı etkinleştirip geri dönün',
      'Enable floating notifications and lock-screen display, then come back': 'Yüzen bildirimleri ve kilit ekranı görüntülemeyi etkinleştirip geri dönün',
      'Enable or disable Adhan': 'Ezanı etkinleştir veya devre dışı bırak',
      'Energy saving or daylight saving settings: if all prayer times are one hour early or late, fix that by enabling or disabling daylight saving time. Some countries use it in some seasons to reduce energy consumption.': 'Enerji tasarrufu veya yaz saati ayarları: tüm namaz vakitleri bir saat erken veya geçse, bunu yaz saatini etkinleştirerek veya devre dışı bırakarak düzeltin. Bazı ülkeler enerji tüketimini azaltmak için belirli mevsimlerde bunu kullanır.',
      'English': 'İngilizce',
      'Enter a page number from 1 to 604': '1 ile 604 arasında bir sayfa numarası girin',
      'Enter a valid page number between 1 and 604.': '1 ile 604 arasında geçerli bir sayfa numarası girin.',
      'Enter location name manually': 'Konum adını manuel olarak girin',
      'Evening Adhkar': 'Akşam Zikirleri',
      'Everything a Muslim needs, in one app.': 'Bir Müslümanın ihtiyaç duyduğu her şey, tek bir uygulamada.',
      'Exact alarms': 'Tam zamanlı alarmlar',
      'Fajr': 'Sabah',
      'Fajr angle': 'İmsak açısı',
      'Favorite': 'Favori',
      'Favorites': 'Favoriler',
      'Favorites will be added once verified content is available.': 'Doğrulanmış içerik kullanılabilir olduğunda favoriler eklenecek.',
      'Finish': 'Bitir',
      'First third of the night': 'Gecenin ilk üçte biri',
      'Floating and lock-screen notifications': 'Yüzen ve kilit ekranı bildirimleri',
      'Font size': 'Yazı tipi boyutu',
      'Full-screen display': 'Tam ekran görüntüleme',
      'Fullscreen': 'Tam ekran',
      'Go': 'Git',
      'Go to page': 'Sayfaya git',
      'Hadith': 'Hadis',
      'Hajj and Umrah': 'Hac ve Umre',
      'Hanafi': 'Hanefi',
      'Hijri Calendar': 'Hicri Takvim',
      'Hizb \$hizb': 'Hizb \$hizb',
      'Home': 'Ana sayfa',
      'Horizontal': 'Yatay',
      'Hours': 'Saat',
      'I agree': 'Kabul ediyorum',
      'In app permissions enable Display pop-up windows while running in the background so the adhan screen opens by itself on time, then come back': 'Uygulama izinlerinde, ezan ekranının zamanında kendiliğinden açılması için Arka planda çalışırken açılır pencereleri göster seçeneğini etkinleştirip geri dönün',
      'In app permissions enable Show on lock screen so the adhan scene appears over the lock, then come back': 'Uygulama izinlerinde, ezan sahnesinin kilidin üzerinde görünmesi için Kilit ekranında göster seçeneğini etkinleştirip geri dönün',
      'In progress': 'Devam ediyor',
      'Increase font': 'Yazı tipini büyüt',
      'Interactive adhan screen with natural scenery': 'Doğal manzaralı etkileşimli ezan ekranı',
      'Isha': 'Yatsı',
      'Isha angle': 'Yatsı açısı',
      'Islamic Library': 'İslami Kütüphane',
      'Islamic Sections & Services': 'İslami Bölümler ve Hizmetler',
      'Juz \$juz': 'Cüz \$juz',
      'Juzs': 'Cüzler',
      'Keep your phone level for a more accurate reading.': 'Daha doğru bir okuma için telefonunuzu düz tutun.',
      'Language': 'Dil',
      'Last third of the night': 'Gecenin son üçte biri',
      'Light background': 'Açık arka plan',
      'Light mode': 'Açık mod',
      'Loading adhkar…': 'Zikirler yükleniyor…',
      'Locating...': 'Konum belirleniyor...',
      'Location and prayer times updated.': 'Konum ve namaz vakitleri güncellendi.',
      'Location detected (city name unavailable)': 'Konum algılandı (şehir adı kullanılamıyor)',
      'Location not set': 'Konum ayarlanmadı',
      'Location permission is permanently denied. Open app settings, grant permission, then try again.': 'Konum izni kalıcı olarak reddedildi. Uygulama ayarlarını açın, izin verin, ardından tekrar deneyin.',
      'Location permission was denied. Prayer times cannot be set without a location.': 'Konum izni reddedildi. Konum olmadan namaz vakitleri ayarlanamaz.',
      'Location service is off. Enable it from Android settings, then try again.': 'Konum hizmeti kapalı. Android ayarlarından etkinleştirin, ardından tekrar deneyin.',
      'Location settings': 'Konum ayarları',
      'Location was not determined, try manual search': 'Konum belirlenemedi, manuel aramayı deneyin',
      'Madhab': 'Mezhep',
      'Madhab: Shafi\\\'i - Maliki - Hanbali': 'Mezhep: Shafi\'i - Maliki - Hanbali',
      'Maghrib': 'Akşam',
      'Manual': 'Manuel',
      'Manual adjustment in minutes per prayer': 'Namaz başına dakika cinsinden manuel ayarlama',
      'Manual city search': 'Manuel şehir arama',
      'Meccan': 'Mekkî',
      'Medinan': 'Medeni',
      'Minutes': 'Dakika',
      'More': 'Daha Fazla',
      'Morning Adhkar': 'Sabah zikirleri',
      'Move the phone until the Kaaba mark reaches the dot.': 'Kâbe işareti noktaya ulaşana kadar telefonu hareket ettirin.',
      'Muslim Adhkar': 'Müslüman Zikirleri',
      'Name': 'Ad',
      'Next': 'Sonraki',
      'Next prayer': 'Sonraki namaz',
      'Night mode': 'Gece modu',
      'No ads': 'Reklamsız',
      'No battery restrictions': 'Sistemin ezanı asla geciktirmemesi için kısıtlamasızı seçin',
      'No bookmarks yet.': 'Henüz yer işareti yok.',
      'No matching results.': 'Eşleşen sonuç yok.',
      'No tracking': 'Takip yok',
      'No virtue data is included in the preview.': 'Önizlemede fazilet verisi bulunmuyor.',
      'North': 'Kuzey',
      'Not completed in this phase': 'Bu aşamada tamamlanmadı',
      'Not implemented in this phase': 'Bu aşamada uygulanmadı',
      'Notification settings': 'Bildirim ayarları',
      'Notifications': 'Bildirimler',
      'Notifications and Adhan': 'Bildirimler ve Ezan',
      'Notifications permission': 'Bildirim izni',
      'OK': 'OK',
      'Or use manual search': 'Veya manuel aramayı kullanın',
      'Page \$page': 'Sayfa \$page',
      'Page color': 'Sayfa rengi',
      'Per-prayer control': 'Namaza göre kontrol',
      'Persistent notification': 'Kalıcı bildirim',
      'Phone permissions': 'Telefon izinleri',
      'Place': 'Yer',
      'Place and prayer calculation method': 'Yer ve namaz hesaplama yöntemi',
      'Play': 'Oynat',
      'Please agree to the terms and conditions first': 'Lütfen önce şartlar ve koşulları kabul edin',
      'Prayer and its times': 'Namaz ve vakitleri',
      'Prayer settings': 'Namaz ayarları',
      'Prayer times': 'Namaz vakitleri',
      'Prayer times and adhan': 'Namaz vakitleri ve ezan',
      'Prayer times are calculated locally using astronomical equations with the Egyptian General Authority of Survey method (Fajr 19.5°, Isha 17.5°). Check your local mosque timetable if needed.': 'Namaz vakitleri, Egyptian General Authority of Survey yöntemiyle (Fajr 19.5°, Isha 17.5°) astronomik denklemler kullanılarak yerel olarak hesaplanır. Gerekirse yerel caminizin takvimini kontrol edin.',
      'Prayer times are calculated locally using astronomical equations with the selected method. Check your local mosque timetable if needed.': 'Namaz vakitleri, seçilen yöntemle astronomik denklemler kullanılarak yerel olarak hesaplanır. Gerekirse yerel caminizin takvimini kontrol edin.',
      'Pre-prayer alert': 'Namaz öncesi uyarı',
      'Preset avatars': 'Hazır avatarlar',
      'Preview item': 'Öğe önizlemesi',
      'Previous': 'Önceki',
      'Profile': 'Profil',
      'Profile saved.': 'Profil kaydedildi.',
      'Prophetic hadiths will be added after verifying sources and licensing.': 'Peygamber hadisleri, kaynaklar ve lisanslama doğrulandıktan sonra eklenecektir.',
      'Qibla': 'Kıble',
      'Qibla direction: \$degrees° from north': 'Kıble yönü: kuzeyden \$degrees°',
      'Qiyam al-layl reminder': 'Qiyam al-layl hatırlatıcısı',
      'Quick jump': 'Hızlı geçiş',
      'Quran': 'Kur\'an',
      'Quran Index': 'Kur\'an Fihristi',
      'Quran Radio': 'Kur\'an Radyosu',
      'Quran help': 'Kur\'an yardımı',
      'Quran text is not bundled yet': 'Kur\'an metni henüz dahil edilmedi',
      'Rafiq Al Darb User': 'Rafiq Al Darb Kullanıcısı',
      'Rafiq Al Darb app logo': 'Rafiq Al Darb uygulama logosu',
      'Ramadan': 'Ramazan',
      'Reading mode': 'Okuma modu',
      'Reading tools': 'Okuma araçları',
      'Recitations and Islamic radio will be added with trusted sources and licenses.': 'Tilavetler ve İslami radyo, güvenilir kaynaklar ve lisanslarla eklenecek.',
      'Reciter selection and downloading recitations are not complete: they require licensed audio files and a trusted source.': 'Okuyucu seçimi ve tilavet indirme tamamlanmadı: lisanslı ses dosyaları ve güvenilir bir kaynak gerektirir.',
      'Refresh location': 'Konumu yenile',
      'Remove bookmark': 'Yer işaretini kaldır',
      'Reset counters': 'Sayaçları sıfırla',
      'Retry': 'Tekrar dene',
      'Save': 'Kaydet',
      'Save changes': 'Değişiklikleri kaydet',
      'Save name': 'Adı kaydet',
      'Saved.': 'Kaydedildi.',
      'Search': 'Ara',
      'Search Quran verses': 'Kur\'an ayetlerinde ara',
      'Search and save': 'Ara ve kaydet',
      'Search surah by name or number...': 'Sureyi adına veya numarasına göre ara...',
      'Searching...': 'Aranıyor...',
      'Second third of the night': 'Gecenin ikinci üçte biri',
      'Seconds': 'Saniye',
      'Selected Adhkar': 'Seçilmiş Zikirler',
      'Set location': 'Konumu ayarla',
      'Set your location first to show the Qibla direction.': 'Kıble yönünü göstermek için önce konumunuzu ayarlayın.',
      'Set your location to show prayer times.': 'Namaz vakitlerini göstermek için konumunuzu ayarlayın.',
      'Settings': 'Ayarlar',
      'Shafii - Maliki - Hanbali': 'Şafii - Maliki - Hanbeli',
      'Share': 'Paylaş',
      'Sharing is unavailable on this device.': 'Bu cihazda paylaşım kullanılamıyor.',
      'Show on lock screen': 'Kilit ekranında göster',
      'Show or hide diacritics': 'Harekeleri göster veya gizle',
      'Silence Adhan when the phone is face down (requires a sensor)': 'Telefon yüzüstü iken Ezanı sustur (sensör gerektirir)',
      'Silent mode during prayer': 'Namaz sırasında sessiz mod',
      'Skip': 'Atla',
      'So adhan and reminder notifications appear': 'Ezan ve hatırlatma bildirimlerinin görünmesi için',
      'So the adhan calls exactly on time': 'Ezanın tam zamanında okunması için',
      'So the adhan scene lights the locked screen': 'Ezan sahnesinin kilitli ekranı aydınlatması için',
      'Sound and vibration': 'Ses ve titreşim',
      'Source and verification details await approved content.': 'Kaynak ve doğrulama ayrıntıları onaylanmış içeriği bekliyor.',
      'Speed': 'Hız',
      'Stop': 'Durdur',
      'Stop adhan by flipping the phone': 'Telefonu çevirerek ezanı durdur',
      'Stop adhan with the volume buttons': 'Ses düğmeleriyle ezanı durdur',
      'Stories': 'Kıssalar',
      'Structure preview': 'Yapı önizlemesi',
      'Sunrise': 'Güneş doğumu',
      'Surahs': 'Sureler',
      'Switch to Arabic': 'Arapçaya geç',
      'Switch to dark mode': 'Koyu moda geç',
      'Switch to light mode': 'Açık moda geç',
      'Tafsir': 'Tefsir',
      'Tap refresh location to detect your city and prayer times.': 'Şehrinizi ve namaz vakitlerini algılamak için konumu yenileye dokunun.',
      'Tap to count': 'Saymak için dokun',
      'Tap to count (\$count remaining)': 'Saymak için dokunun (\$count kaldı)',
      'Tasbih': 'Tesbih',
      'Terms and conditions': 'Şartlar ve koşullar',
      'The Adhan and notifications system has not been implemented in this phase, and the app will not request notification permission now.': 'Ezan ve bildirim sistemi bu aşamada uygulanmadı ve uygulama şimdi bildirim izni istemeyecek.',
      'The Adhkar section will be added with content verified from trusted sources.': 'Adhkar bölümü, güvenilir kaynaklardan doğrulanmış içerikle eklenecektir.',
      'The Islamic library will be added after verifying copyright.': 'İslami kütüphane, telif hakkı doğrulandıktan sonra eklenecektir.',
      'The Quran text has not been added in this phase because it requires a verified source and a clear license. The interface, navigation, and scrolling are ready; the text will be connected once the source is approved.': 'Kur\'an metni, doğrulanmış bir kaynak ve açık bir lisans gerektirdiği için bu aşamada eklenmedi. Arayüz, gezinme ve kaydırma hazır; kaynak onaylandığında metin bağlanacaktır.',
      'The Tasbih counter will be added with local count saving.': 'Tesbih sayacı, yerel sayım kaydıyla birlikte eklenecek.',
      'The counters for this section will be reset for today. Do you want to continue?': 'Bu bölümün sayaçları bugün için sıfırlanacak. Devam etmek istiyor musunuz?',
      'The current place is the city and country the times are calculated for. Use Change region to update the location or enter its name manually, and set the time zone, daylight saving, calculation method and madhab in this section.': 'Mevcut yer, vakitlerin hesaplandığı şehir ve ülkedir. Konumu güncellemek için Bölgeyi değiştir\'i kullanın veya adını manuel olarak girin ve bu bölümde saat dilimini, yaz saati uygulamasını, hesaplama yöntemini ve mezhebi ayarlayın.',
      'The data shown here is neutral test data and does not represent approved Adhkar content.': 'Burada gösterilen veriler nötr test verileridir ve onaylanmış Adhkar içeriğini temsil etmez.',
      'The degree is calculated from true north. A live compass is not implemented in this phase.': 'Derece, gerçek kuzeyden hesaplanır. Bu aşamada canlı pusula uygulanmamıştır.',
      'The madhab used depends on your country and helps set the Asr prayer': 'Kullanılan mezhep ülkenize bağlıdır ve İkindi namazının ayarlanmasına yardımcı olur',
      'The monthly Hijri calendar page will be added.': 'Aylık Hicri takvim sayfası eklenecek.',
      'The phone is facing the Kaaba now': 'Telefon şu anda Kâbe\'ye dönük',
      'The prayer time calculation method used in your country': 'Ülkenizde kullanılan namaz vakti hesaplama yöntemi',
      'The version number is read from the actual build settings of the app.': 'Sürüm numarası, uygulamanın gerçek derleme ayarlarından okunur.',
      'These are simple one-time steps so the adhan and reminders reach you on time. Tap Enable beside each step, set it in the phone settings, and come back to see the check mark. You can also finish them later from Settings.': 'Bunlar, ezan ve hatırlatmaların size zamanında ulaşması için tek seferlik basit adımlardır. Her adımın yanındaki Etkinleştir\'e dokunun, telefon ayarlarında ayarlayın ve onay işaretini görmek için geri dönün. Bunları daha sonra Ayarlar\'dan da tamamlayabilirsiniz.',
      'This preview is for layout and interactions only. No religious content has been added before review and approval.': 'Bu önizleme yalnızca düzen ve etkileşimler içindir. İnceleme ve onaydan önce hiçbir dini içerik eklenmedi.',
      'This section is prepared, but its content has not been added yet; unverified content will not be shown.': 'Bu bölüm hazırlandı ancak içeriği henüz eklenmedi; doğrulanmamış içerik gösterilmeyecek.',
      'Time remaining': 'Kalan süre',
      'Time remaining for \$prayerName prayer': '\$prayerName namazına kalan süre',
      'Time remaining to the next prayer': 'Sonraki namaza kalan süre',
      'Time zone': 'Saat dilimi',
      'To use Rafiq Al Darb you must first agree to the terms and conditions.': 'Rafiq Al Darb\'ı kullanmak için önce şartlar ve koşulları kabul etmelisiniz.',
      'Today': 'Bugün',
      'Tomorrow': 'Yarın',
      'Translation': 'Çeviri',
      'Unavailable': 'Kullanılamıyor',
      'Update location': 'Konumu güncelle',
      'Verily, in the remembrance of Allah do hearts find rest': 'Şüphesiz, kalpler ancak Allah\'ı anmakla huzur bulur',
      'Verse search is not complete: it requires bundling the verified Quran text first.': 'Ayet araması tamamlanmadı: önce doğrulanmış Kur\'an metninin eklenmesi gerekiyor.',
      'Version': 'Sürüm',
      'Vertical': 'Dikey',
      'Vertical mode: tap the double-down-arrow button in the top bar to start auto-scroll, then use (+) and (−) to change speed, and Stop/Play to pause or resume from the same position.\\n\\nHorizontal mode: flips pages horizontally with a speed fully independent of vertical speed and font size.\\n\\nFont size: 18 to 36.\\n\\nBookmark: saves the current page in the bookmarks list.\\n\\nNote: the verified Quran text is not bundled yet; the interface, navigation, and scrolling are ready to connect it.': 'Dikey mod: otomatik kaydırmayı başlatmak için üst çubuktaki çift aşağı ok düğmesine dokunun, ardından hızı değiştirmek için (+) ve (−) düğmelerini, aynı konumdan duraklatmak veya devam etmek için Stop/Play düğmesini kullanın.\\n\\nYatay mod: sayfaları, dikey hızdan ve yazı tipi boyutundan tamamen bağımsız bir hızla yatay olarak çevirir.\\n\\nYazı tipi boyutu: 18 ile 36 arası.\\n\\nYer imi: geçerli sayfayı yer imleri listesine kaydeder.\\n\\nNot: doğrulanmış Kur\'an metni henüz dahil edilmedi; arayüz, gezinme ve kaydırma onu bağlamaya hazır.',
      'View all': 'Tümünü görüntüle',
      'Yes, reset': 'Evet, sıfırla',
      'You can enter the city and country manually after coordinates are detected.': 'Koordinatlar algılandıktan sonra şehir ve ülkeyi manuel olarak girebilirsiniz.',
      'Your current place': 'Mevcut konumunuz',
      'Your fortified fortress and daily portion from the guidance of the best of messengers ﷺ': 'En hayırlı peygamberin ﷺ rehberliğinden sağlam kaleniz ve günlük payınız',
      'battery': 'Pil kısıtlaması yok',
      'degrees': 'derece',
      'from north': 'kuzeyden',
      'min': 'dk',
    },
    'ur': <String, String>{
      '\$count adhkar': '\$count اذکار',
      '\$count remaining': '\$count باقی',
      '\$count verses': '\$count آیات',
      '\$done of \$total': '\$total میں سے \$done',
      '\${surahType(isMeccan)} • \$ayahs verses • page \$page': '\${surahType(isMeccan)} • \$ayahs آیات • صفحہ \$page',
      '99 Names of Allah': 'اللہ کے 99 نام',
      'A completely free Islamic app for the sake of Allah, working offline for features available locally.': 'اللہ کی رضا کے لیے مکمل طور پر مفت اسلامی ایپ، مقامی طور پر دستیاب خصوصیات کے لیے آف لائن کام کرتی ہے۔',
      'AR': 'AR',
      'About': 'بارے میں',
      'Add bookmark': 'بک مارک شامل کریں',
      'Adhan alert settings': 'اذان الرٹ کی ترتیبات',
      'Adhan sound options after license verification': 'لائسنس کی تصدیق کے بعد اذان کی آواز کے اختیارات',
      'Adhkar': 'اذکار',
      'Adhkar after prayer': 'نماز کے بعد کے اذکار',
      'Adhkar after waking': 'بیدار ہونے کے بعد کے اذکار',
      'Adhkar before sleep': 'سونے سے پہلے کے اذکار',
      'App themes': 'ایپ تھیمز',
      'Appearance': 'ظاہری شکل',
      'Asr': 'عصر',
      'Asr madhab': 'عصر کا مذہب',
      'Audio': 'آڈیو',
      'Auto-scroll': 'خودکار اسکرول',
      'Automatic': 'خودکار',
      'Automatic location': 'خودکار مقام',
      'Autostart': 'خودکار آغاز',
      'Back': 'واپس',
      'Bookmark added.': 'بک مارک شامل کر دیا گیا۔',
      'Bookmark removed.': 'بک مارک ہٹا دیا گیا۔',
      'Bookmarks': 'بک مارکس',
      'Calculation method': 'حساب کا طریقہ',
      'Calculation: Egyptian General Authority of Survey': 'حساب: Egyptian General Authority of Survey',
      'Calibrate compass': 'کمپاس کیلیبریٹ کریں',
      'Cancel': 'منسوخ کریں',
      'Change region': 'علاقہ تبدیل کریں',
      'Choose an image from gallery': 'گیلری سے تصویر منتخب کریں',
      'Choose reciter': 'قاری منتخب کریں',
      'Choosing a Tafsir is not complete: it requires source and license verification.': 'تفسیر کا انتخاب مکمل نہیں: اس کے لیے ماخذ اور لائسنس کی تصدیق ضروری ہے۔',
      'Choosing a translation is not complete: it requires an approved, licensed translation.': 'ترجمے کا انتخاب مکمل نہیں ہے: اس کے لیے منظور شدہ، لائسنس یافتہ ترجمہ درکار ہے۔',
      'City': 'شہر',
      'City name, e.g. Alexandria, Egypt': 'شہر کا نام، مثلاً Alexandria, Egypt',
      'City not found, check the name and retry': 'شہر نہیں ملا، نام جانچ کر دوبارہ کوشش کریں',
      'Close': 'بند کریں',
      'Completely free': 'بالکل مفت',
      'Completely free for the sake of Allah — no ads, purchases, subscriptions, or tracking.': 'اللہ کی رضا کے لیے مکمل طور پر مفت — کوئی اشتہارات، خریداری، رکنیت یا ٹریکنگ نہیں۔',
      'Content search requires the verified text to be available first.': 'مواد کی تلاش کے لیے پہلے تصدیق شدہ متن کا دستیاب ہونا ضروری ہے۔',
      'Content will be added only after verifying its source and license.': 'مواد صرف اس کے ماخذ اور لائسنس کی تصدیق کے بعد شامل کیا جائے گا۔',
      'Continue now': 'ابھی جاری رکھیں',
      'Continue reading Adhkar': 'اذکار پڑھنا جاری رکھیں',
      'Coordinates were detected, but the city name could not be resolved. You can enter it manually.': 'نقاط معلوم ہو گئے، لیکن شہر کا نام معلوم نہیں ہو سکا۔ آپ اسے دستی طور پر درج کر سکتے ہیں۔',
      'Copied.': 'کاپی ہو گیا۔',
      'Copy': 'نقل کریں',
      'Could not determine the location. Please try again.': 'مقام معلوم نہیں ہو سکا۔ براہ کرم دوبارہ کوشش کریں۔',
      'Could not load the Quran index.': 'قرآن کا انڈیکس لوڈ نہیں ہو سکا۔',
      'Could not load this section. \$details': 'یہ حصہ لوڈ نہیں ہو سکا۔ \$details',
      'Could not pick the image.': 'تصویر منتخب نہیں کی جا سکی۔',
      'Country': 'ملک',
      'Custom settings': 'حسب ضرورت ترتیبات',
      'Daily dhikr routines': 'روزانہ کے اذکار',
      'Dark background': 'گہرا پس منظر',
      'Dark mode': 'ڈارک موڈ',
      'Daylight saving is off': 'ڈے لائٹ سیونگ بند ہے',
      'Daylight saving time': 'ڈے لائٹ سیونگ ٹائم',
      'Decrease font': 'فونٹ چھوٹا کریں',
      'Details': 'تفصیلات',
      'Detecting location...': 'مقام معلوم کیا جا رہا ہے...',
      'Developer': 'ڈویلپر',
      'Dhikr completed': 'ذکر مکمل ہو گیا',
      'Dhuhr': 'ظہر',
      'Display pop-up windows while running in the background': 'پس منظر میں چلتے ہوئے پاپ اپ ونڈوز دکھائیں',
      'Download recitations for offline listening': 'آف لائن سننے کے لیے تلاوتیں ڈاؤن لوڈ کریں',
      'EN': 'EN',
      'Edit angles': 'زاویے تبدیل کریں',
      'Edit profile': 'پروفائل میں ترمیم کریں',
      'Egyptian General Authority of Survey': 'Egyptian General Authority of Survey',
      'Ehab El-Desouky': 'ایہاب الدسوقی',
      'Enable': 'فعال کریں',
      'Enable autostart for Rafiq Al Darb, then come back': 'Rafiq Al Darb کے لیے خودکار آغاز فعال کریں، پھر واپس آئیں',
      'Enable floating notifications and lock-screen display, then come back': 'فلوٹنگ اطلاعات اور لاک اسکرین ڈسپلے فعال کریں، پھر واپس آئیں',
      'Enable or disable Adhan': 'اذان فعال یا غیر فعال کریں',
      'Energy saving or daylight saving settings: if all prayer times are one hour early or late, fix that by enabling or disabling daylight saving time. Some countries use it in some seasons to reduce energy consumption.': 'توانائی کی بچت یا ڈے لائٹ سیونگ کی ترتیبات: اگر نماز کے تمام اوقات ایک گھنٹہ پہلے یا بعد میں ہوں تو ڈے لائٹ سیونگ کو فعال یا غیر فعال کر کے اسے درست کریں۔ کچھ ممالک توانائی کی کھپت کم کرنے کے لیے بعض موسموں میں اسے استعمال کرتے ہیں۔',
      'English': 'انگریزی',
      'Enter a page number from 1 to 604': '1 سے 604 تک صفحہ نمبر درج کریں',
      'Enter a valid page number between 1 and 604.': '1 اور 604 کے درمیان درست صفحہ نمبر درج کریں۔',
      'Enter location name manually': 'مقام کا نام دستی طور پر درج کریں',
      'Evening Adhkar': 'شام کے اذکار',
      'Everything a Muslim needs, in one app.': 'ایک مسلمان کو درکار ہر چیز، ایک ہی ایپ میں۔',
      'Exact alarms': 'درست الارم',
      'Fajr': 'فجر',
      'Fajr angle': 'فجر کا زاویہ',
      'Favorite': 'پسندیدہ',
      'Favorites': 'پسندیدہ',
      'Favorites will be added once verified content is available.': 'مصدقہ مواد دستیاب ہونے پر پسندیدہ شامل کیے جائیں گے۔',
      'Finish': 'مکمل کریں',
      'First third of the night': 'رات کا پہلا تہائی حصہ',
      'Floating and lock-screen notifications': 'فلوٹنگ اور لاک اسکرین اطلاعات',
      'Font size': 'فونٹ کا سائز',
      'Full-screen display': 'فل اسکرین ڈسپلے',
      'Fullscreen': 'فل اسکرین',
      'Go': 'جائیں',
      'Go to page': 'صفحے پر جائیں',
      'Hadith': 'حدیث',
      'Hajj and Umrah': 'حج اور عمرہ',
      'Hanafi': 'حنفی',
      'Hijri Calendar': 'ہجری تقویم',
      'Hizb \$hizb': 'حزب \$hizb',
      'Home': 'ہوم',
      'Horizontal': 'افقی',
      'Hours': 'گھنٹے',
      'I agree': 'میں متفق ہوں',
      'In app permissions enable Display pop-up windows while running in the background so the adhan screen opens by itself on time, then come back': 'ایپ کی اجازتوں میں پس منظر میں چلتے ہوئے پاپ اپ ونڈوز دکھائیں فعال کریں تاکہ اذان اسکرین وقت پر خود کھل جائے، پھر واپس آئیں',
      'In app permissions enable Show on lock screen so the adhan scene appears over the lock, then come back': 'ایپ کی اجازتوں میں لاک اسکرین پر دکھائیں فعال کریں تاکہ اذان کا منظر لاک کے اوپر ظاہر ہو، پھر واپس آئیں',
      'In progress': 'جاری ہے',
      'Increase font': 'فونٹ بڑا کریں',
      'Interactive adhan screen with natural scenery': 'قدرتی منظر کے ساتھ انٹرایکٹو اذان اسکرین',
      'Isha': 'عشاء',
      'Isha angle': 'عشاء کا زاویہ',
      'Islamic Library': 'اسلامی لائبریری',
      'Islamic Sections & Services': 'اسلامی حصے اور خدمات',
      'Juz \$juz': 'جز \$juz',
      'Juzs': 'پارے',
      'Keep your phone level for a more accurate reading.': 'زیادہ درست پیمائش کے لیے فون کو ہموار رکھیں۔',
      'Language': 'زبان',
      'Last third of the night': 'رات کا آخری تہائی حصہ',
      'Light background': 'ہلکا پس منظر',
      'Light mode': 'لائٹ موڈ',
      'Loading adhkar…': 'اذکار لوڈ ہو رہے ہیں…',
      'Locating...': 'مقام معلوم کیا جا رہا ہے...',
      'Location and prayer times updated.': 'مقام اور نماز کے اوقات اپ ڈیٹ ہو گئے۔',
      'Location detected (city name unavailable)': 'مقام معلوم ہو گیا (شہر کا نام دستیاب نہیں)',
      'Location not set': 'مقام مقرر نہیں ہے',
      'Location permission is permanently denied. Open app settings, grant permission, then try again.': 'مقام کی اجازت مستقل طور پر مسترد کر دی گئی ہے۔ ایپ کی ترتیبات کھولیں، اجازت دیں، پھر دوبارہ کوشش کریں۔',
      'Location permission was denied. Prayer times cannot be set without a location.': 'مقام کی اجازت مسترد کر دی گئی۔ مقام کے بغیر نماز کے اوقات مقرر نہیں کیے جا سکتے۔',
      'Location service is off. Enable it from Android settings, then try again.': 'مقام کی سروس بند ہے۔ اسے Android کی ترتیبات سے فعال کریں، پھر دوبارہ کوشش کریں۔',
      'Location settings': 'مقام کی ترتیبات',
      'Location was not determined, try manual search': 'مقام معلوم نہیں ہو سکا، دستی تلاش آزمائیں',
      'Madhab': 'مذہب',
      'Madhab: Shafi\\\'i - Maliki - Hanbali': 'مسلک: Shafi\'i - Maliki - Hanbali',
      'Maghrib': 'مغرب',
      'Manual': 'دستی',
      'Manual adjustment in minutes per prayer': 'فی نماز منٹوں میں دستی ایڈجسٹمنٹ',
      'Manual city search': 'دستی شہر تلاش',
      'Meccan': 'مکی',
      'Medinan': 'مدنی',
      'Minutes': 'منٹ',
      'More': 'مزید',
      'Morning Adhkar': 'صبح کے اذکار',
      'Move the phone until the Kaaba mark reaches the dot.': 'فون کو حرکت دیں جب تک کعبہ کا نشان نقطے تک نہ پہنچ جائے۔',
      'Muslim Adhkar': 'مسلمان کے اذکار',
      'Name': 'نام',
      'Next': 'اگلا',
      'Next prayer': 'اگلی نماز',
      'Night mode': 'رات کا موڈ',
      'No ads': 'کوئی اشتہار نہیں',
      'No battery restrictions': 'غیر محدود منتخب کریں تاکہ سسٹم اذان میں کبھی تاخیر نہ کرے',
      'No bookmarks yet.': 'ابھی کوئی بک مارک نہیں۔',
      'No matching results.': 'کوئی مماثل نتیجہ نہیں۔',
      'No tracking': 'کوئی ٹریکنگ نہیں',
      'No virtue data is included in the preview.': 'پیش نظارہ میں فضیلت کا کوئی ڈیٹا شامل نہیں ہے۔',
      'North': 'شمال',
      'Not completed in this phase': 'اس مرحلے میں مکمل نہیں',
      'Not implemented in this phase': 'اس مرحلے میں نافذ نہیں کیا گیا',
      'Notification settings': 'اطلاعات کی ترتیبات',
      'Notifications': 'اطلاعات',
      'Notifications and Adhan': 'اطلاعات اور اذان',
      'Notifications permission': 'اطلاعات کی اجازت',
      'OK': 'OK',
      'Or use manual search': 'یا دستی تلاش استعمال کریں',
      'Page \$page': 'صفحہ \$page',
      'Page color': 'صفحے کا رنگ',
      'Per-prayer control': 'ہر نماز کے لیے کنٹرول',
      'Persistent notification': 'مستقل اطلاع',
      'Phone permissions': 'فون کی اجازتیں',
      'Place': 'جگہ',
      'Place and prayer calculation method': 'مقام اور نماز کے حساب کا طریقہ',
      'Play': 'چلائیں',
      'Please agree to the terms and conditions first': 'براہ کرم پہلے شرائط و ضوابط سے اتفاق کریں',
      'Prayer and its times': 'نماز اور اس کے اوقات',
      'Prayer settings': 'نماز کی ترتیبات',
      'Prayer times': 'نماز کے اوقات',
      'Prayer times and adhan': 'نماز کے اوقات اور اذان',
      'Prayer times are calculated locally using astronomical equations with the Egyptian General Authority of Survey method (Fajr 19.5°, Isha 17.5°). Check your local mosque timetable if needed.': 'نماز کے اوقات Egyptian General Authority of Survey کے طریقے (Fajr 19.5°، Isha 17.5°) کے ساتھ فلکیاتی مساوات استعمال کرتے ہوئے مقامی طور پر شمار کیے جاتے ہیں۔ ضرورت ہو تو اپنی مقامی مسجد کے اوقات نامے کو دیکھیں۔',
      'Prayer times are calculated locally using astronomical equations with the selected method. Check your local mosque timetable if needed.': 'نماز کے اوقات منتخب طریقے کے ساتھ فلکیاتی مساوات کا استعمال کرتے ہوئے مقامی طور پر حساب کیے جاتے ہیں۔ ضرورت پڑنے پر اپنی مقامی مسجد کے اوقات نامے کی جانچ کریں۔',
      'Pre-prayer alert': 'نماز سے پہلے کی اطلاع',
      'Preset avatars': 'پہلے سے طے شدہ اوتار',
      'Preview item': 'آئٹم کا پیش نظارہ',
      'Previous': 'پچھلا',
      'Profile': 'پروفائل',
      'Profile saved.': 'پروفائل محفوظ ہو گیا۔',
      'Prophetic hadiths will be added after verifying sources and licensing.': 'احادیث نبوی ماخذ اور لائسنس کی تصدیق کے بعد شامل کی جائیں گی۔',
      'Qibla': 'قبلہ',
      'Qibla direction: \$degrees° from north': 'قبلے کی سمت: شمال سے \$degrees°',
      'Qiyam al-layl reminder': 'قیام اللیل کی یاد دہانی',
      'Quick jump': 'فوری منتقلی',
      'Quran': 'قرآن',
      'Quran Index': 'قرآن کا اشاریہ',
      'Quran Radio': 'قرآن ریڈیو',
      'Quran help': 'قرآن مدد',
      'Quran text is not bundled yet': 'قرآن کا متن ابھی شامل نہیں ہے',
      'Rafiq Al Darb User': 'رفیق الدرب صارف',
      'Rafiq Al Darb app logo': 'رفیق الدرب ایپ کا لوگو',
      'Ramadan': 'رمضان',
      'Reading mode': 'مطالعے کا موڈ',
      'Reading tools': 'پڑھنے کے اوزار',
      'Recitations and Islamic radio will be added with trusted sources and licenses.': 'تلاوتیں اور اسلامی ریڈیو قابل اعتماد ذرائع اور لائسنس کے ساتھ شامل کیے جائیں گے۔',
      'Reciter selection and downloading recitations are not complete: they require licensed audio files and a trusted source.': 'قاری کا انتخاب اور تلاوت ڈاؤن لوڈ کرنا مکمل نہیں ہے: اس کے لیے لائسنس یافتہ آڈیو فائلیں اور قابل اعتماد ماخذ درکار ہیں۔',
      'Refresh location': 'مقام تازہ کریں',
      'Remove bookmark': 'بک مارک ہٹائیں',
      'Reset counters': 'کاؤنٹرز ری سیٹ کریں',
      'Retry': 'دوبارہ کوشش کریں',
      'Save': 'محفوظ کریں',
      'Save changes': 'تبدیلیاں محفوظ کریں',
      'Save name': 'نام محفوظ کریں',
      'Saved.': 'محفوظ ہو گیا۔',
      'Search': 'تلاش کریں',
      'Search Quran verses': 'قرآن کی آیات تلاش کریں',
      'Search and save': 'تلاش کریں اور محفوظ کریں',
      'Search surah by name or number...': 'نام یا نمبر سے سورت تلاش کریں...',
      'Searching...': 'تلاش جاری ہے...',
      'Second third of the night': 'رات کا دوسرا تہائی حصہ',
      'Seconds': 'سیکنڈ',
      'Selected Adhkar': 'منتخب اذکار',
      'Set location': 'مقام مقرر کریں',
      'Set your location first to show the Qibla direction.': 'قبلہ کی سمت دکھانے کے لیے پہلے اپنا مقام مقرر کریں۔',
      'Set your location to show prayer times.': 'نماز کے اوقات دکھانے کے لیے اپنا مقام مقرر کریں۔',
      'Settings': 'ترتیبات',
      'Shafii - Maliki - Hanbali': 'شافعی - مالکی - حنبلی',
      'Share': 'شیئر کریں',
      'Sharing is unavailable on this device.': 'اس ڈیوائس پر شیئرنگ دستیاب نہیں ہے۔',
      'Show on lock screen': 'لاک اسکرین پر دکھائیں',
      'Show or hide diacritics': 'اعراب دکھائیں یا چھپائیں',
      'Silence Adhan when the phone is face down (requires a sensor)': 'جب فون الٹا رکھا ہو تو اذان خاموش کریں (سینسر درکار ہے)',
      'Silent mode during prayer': 'نماز کے دوران خاموش موڈ',
      'Skip': 'چھوڑیں',
      'So adhan and reminder notifications appear': 'تاکہ اذان اور یاد دہانی کی اطلاعات ظاہر ہوں',
      'So the adhan calls exactly on time': 'تاکہ اذان بالکل وقت پر ہو',
      'So the adhan scene lights the locked screen': 'تاکہ اذان کا منظر لاک اسکرین کو روشن کرے',
      'Sound and vibration': 'آواز اور ارتعاش',
      'Source and verification details await approved content.': 'ماخذ اور تصدیق کی تفصیلات منظور شدہ مواد کی منتظر ہیں۔',
      'Speed': 'رفتار',
      'Stop': 'روکیں',
      'Stop adhan by flipping the phone': 'فون الٹا کر کے اذان بند کریں',
      'Stop adhan with the volume buttons': 'والیوم بٹنوں سے اذان بند کریں',
      'Stories': 'قصے',
      'Structure preview': 'ساخت کا پیش نظارہ',
      'Sunrise': 'طلوع آفتاب',
      'Surahs': 'سورتیں',
      'Switch to Arabic': 'عربی میں تبدیل کریں',
      'Switch to dark mode': 'ڈارک موڈ پر جائیں',
      'Switch to light mode': 'لائٹ موڈ پر جائیں',
      'Tafsir': 'تفسیر',
      'Tap refresh location to detect your city and prayer times.': 'اپنے شہر اور نماز کے اوقات کا پتہ لگانے کے لیے مقام تازہ کریں پر تھپتھپائیں۔',
      'Tap to count': 'گنتی کے لیے تھپتھپائیں',
      'Tap to count (\$count remaining)': 'گنتی کے لیے تھپتھپائیں (\$count باقی)',
      'Tasbih': 'تسبیح',
      'Terms and conditions': 'شرائط و ضوابط',
      'The Adhan and notifications system has not been implemented in this phase, and the app will not request notification permission now.': 'اس مرحلے میں اذان اور اطلاعات کا نظام نافذ نہیں کیا گیا، اور ایپ ابھی اطلاع کی اجازت نہیں مانگے گی۔',
      'The Adhkar section will be added with content verified from trusted sources.': 'اذکار کا حصہ قابل اعتماد ذرائع سے تصدیق شدہ مواد کے ساتھ شامل کیا جائے گا۔',
      'The Islamic library will be added after verifying copyright.': 'اسلامی لائبریری کاپی رائٹ کی تصدیق کے بعد شامل کی جائے گی۔',
      'The Quran text has not been added in this phase because it requires a verified source and a clear license. The interface, navigation, and scrolling are ready; the text will be connected once the source is approved.': 'قرآن کا متن اس مرحلے میں شامل نہیں کیا گیا کیونکہ اس کے لیے تصدیق شدہ ماخذ اور واضح لائسنس درکار ہے۔ انٹرفیس، نیویگیشن اور اسکرولنگ تیار ہیں؛ ماخذ منظور ہونے کے بعد متن منسلک کیا جائے گا۔',
      'The Tasbih counter will be added with local count saving.': 'تسبیح کاؤنٹر مقامی گنتی محفوظ کرنے کے ساتھ شامل کیا جائے گا۔',
      'The counters for this section will be reset for today. Do you want to continue?': 'اس حصے کے کاؤنٹر آج کے لیے دوبارہ شروع کیے جائیں گے۔ کیا آپ جاری رکھنا چاہتے ہیں؟',
      'The current place is the city and country the times are calculated for. Use Change region to update the location or enter its name manually, and set the time zone, daylight saving, calculation method and madhab in this section.': 'موجودہ جگہ وہ شہر اور ملک ہے جس کے لیے اوقات کا حساب لگایا جاتا ہے۔ مقام کو اپ ڈیٹ کرنے کے لیے علاقہ تبدیل کریں استعمال کریں یا اس کا نام دستی طور پر درج کریں، اور اس حصے میں ٹائم زون، ڈے لائٹ سیونگ، حساب کا طریقہ اور مذہب مقرر کریں۔',
      'The data shown here is neutral test data and does not represent approved Adhkar content.': 'یہاں دکھایا گیا ڈیٹا غیر جانبدار ٹیسٹ ڈیٹا ہے اور منظور شدہ اذکار کے مواد کی نمائندگی نہیں کرتا۔',
      'The degree is calculated from true north. A live compass is not implemented in this phase.': 'درجہ حقیقی شمال سے شمار کیا جاتا ہے۔ اس مرحلے میں لائیو قطب نما نافذ نہیں کیا گیا ہے۔',
      'The madhab used depends on your country and helps set the Asr prayer': 'استعمال کیا جانے والا مسلک آپ کے ملک پر منحصر ہے اور عصر کی نماز مقرر کرنے میں مدد کرتا ہے',
      'The monthly Hijri calendar page will be added.': 'ماہانہ ہجری کیلنڈر کا صفحہ شامل کیا جائے گا۔',
      'The phone is facing the Kaaba now': 'فون اب کعبہ کی طرف رخ کیے ہوئے ہے',
      'The prayer time calculation method used in your country': 'آپ کے ملک میں استعمال ہونے والا نماز کے اوقات کا حسابی طریقہ',
      'The version number is read from the actual build settings of the app.': 'ورژن نمبر ایپ کی اصل بلڈ سیٹنگز سے پڑھا جاتا ہے۔',
      'These are simple one-time steps so the adhan and reminders reach you on time. Tap Enable beside each step, set it in the phone settings, and come back to see the check mark. You can also finish them later from Settings.': 'یہ سادہ ایک بار کے اقدامات ہیں تاکہ اذان اور یاد دہانیاں وقت پر آپ تک پہنچیں۔ ہر مرحلے کے ساتھ فعال کریں پر ٹیپ کریں، اسے فون کی ترتیبات میں مقرر کریں، اور نشان دیکھنے کے لیے واپس آئیں۔ آپ انہیں بعد میں ترتیبات سے بھی مکمل کر سکتے ہیں۔',
      'This preview is for layout and interactions only. No religious content has been added before review and approval.': 'یہ پیش نظارہ صرف ترتیب اور تعاملات کے لیے ہے۔ جائزے اور منظوری سے پہلے کوئی مذہبی مواد شامل نہیں کیا گیا۔',
      'This section is prepared, but its content has not been added yet; unverified content will not be shown.': 'یہ حصہ تیار ہے، لیکن اس کا مواد ابھی شامل نہیں کیا گیا؛ غیر مصدقہ مواد نہیں دکھایا جائے گا۔',
      'Time remaining': 'باقی وقت',
      'Time remaining for \$prayerName prayer': '\$prayerName کی نماز میں باقی وقت',
      'Time remaining to the next prayer': 'اگلی نماز میں باقی وقت',
      'Time zone': 'ٹائم زون',
      'To use Rafiq Al Darb you must first agree to the terms and conditions.': 'Rafiq Al Darb استعمال کرنے کے لیے آپ کو پہلے شرائط و ضوابط سے اتفاق کرنا ہوگا۔',
      'Today': 'آج',
      'Tomorrow': 'کل',
      'Translation': 'ترجمہ',
      'Unavailable': 'دستیاب نہیں',
      'Update location': 'مقام اپ ڈیٹ کریں',
      'Verily, in the remembrance of Allah do hearts find rest': 'بے شک، اللہ کے ذکر سے ہی دلوں کو اطمینان ملتا ہے',
      'Verse search is not complete: it requires bundling the verified Quran text first.': 'آیت کی تلاش مکمل نہیں ہے: اس کے لیے پہلے تصدیق شدہ قرآن کا متن شامل کرنا ضروری ہے۔',
      'Version': 'ورژن',
      'Vertical': 'عمودی',
      'Vertical mode: tap the double-down-arrow button in the top bar to start auto-scroll, then use (+) and (−) to change speed, and Stop/Play to pause or resume from the same position.\\n\\nHorizontal mode: flips pages horizontally with a speed fully independent of vertical speed and font size.\\n\\nFont size: 18 to 36.\\n\\nBookmark: saves the current page in the bookmarks list.\\n\\nNote: the verified Quran text is not bundled yet; the interface, navigation, and scrolling are ready to connect it.': 'عمودی موڈ: خودکار اسکرول شروع کرنے کے لیے اوپر والی پٹی میں دوہرے نیچے تیر والے بٹن پر ٹیپ کریں، پھر رفتار بدلنے کے لیے (+) اور (−) استعمال کریں، اور اسی مقام سے روکنے یا جاری رکھنے کے لیے Stop/Play استعمال کریں۔\\n\\nافقی موڈ: صفحات کو افقی طور پر پلٹتا ہے، جس کی رفتار عمودی رفتار اور فونٹ سائز سے مکمل طور پر آزاد ہے۔\\n\\nفونٹ کا سائز: 18 سے 36۔\\n\\nبک مارک: موجودہ صفحے کو بک مارکس کی فہرست میں محفوظ کرتا ہے۔\\n\\nنوٹ: تصدیق شدہ قرآن کا متن ابھی شامل نہیں ہے؛ انٹرفیس، نیویگیشن اور اسکرولنگ اسے منسلک کرنے کے لیے تیار ہیں۔',
      'View all': 'سب دیکھیں',
      'Yes, reset': 'جی ہاں، ری سیٹ کریں',
      'You can enter the city and country manually after coordinates are detected.': 'نقاط معلوم ہونے کے بعد آپ شہر اور ملک دستی طور پر درج کر سکتے ہیں۔',
      'Your current place': 'آپ کی موجودہ جگہ',
      'Your fortified fortress and daily portion from the guidance of the best of messengers ﷺ': 'آپ کا مضبوط قلعہ اور بہترین رسول ﷺ کی رہنمائی سے آپ کا روزانہ کا حصہ',
      'battery': 'بیٹری کی کوئی پابندی نہیں',
      'degrees': 'درجے',
      'from north': 'شمال سے',
      'min': 'منٹ',
    },
  };
}
