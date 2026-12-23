import 'package:flutter/widgets.dart';

import '../models/adhkar_models.dart';

/// نصوص الواجهة بالعربية والإنجليزية دون حزم i18n خارجية.
class AppStrings {
  const AppStrings._(this.isArabic);

  final bool isArabic;

  static const List<Locale> supportedLocales = <Locale>[
    Locale('ar'),
    Locale('en'),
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
    return AppStrings._(locale.languageCode == 'ar');
  }

  String _t(String ar, String en) => isArabic ? ar : en;

  // ===== الهوية =====

  String get appName => isArabic ? arabicName : latinName;

  String get arabicName => 'رفيق الدرب';

  String get latinName => 'RAFIQ AL DARB';

  /// الاسم بالكتابة الأخرى، ويظهر فوق اسم التطبيق الأساسي.
  String get secondaryName => isArabic ? latinName : arabicName;

  String get slogan => isArabic
      ? 'كل ما يحتاجه المسلم في تطبيق واحد.'
      : 'Everything a Muslim needs, in one app.';

  String get freeBadge => isArabic ? 'مجاني تمامًا' : 'Completely free';

  String get noAdsBadge => isArabic ? 'بلا إعلانات' : 'No ads';

  String get noTrackingBadge => isArabic ? 'بلا تتبع' : 'No tracking';

  String get languageButtonLabel => isArabic ? 'English' : 'العربية';

  /// رمز اللغة الحالية داخل زر تبديل اللغة.
  String get languageCodeLabel => isArabic ? 'AR' : 'EN';

  String get languageTooltip =>
      isArabic ? 'التبديل إلى الإنجليزية' : 'Switch to Arabic';

  String themeTooltip({required bool isDark}) {
    if (isArabic) {
      return isDark ? 'التبديل إلى الوضع الفاتح' : 'التبديل إلى الوضع الداكن';
    }
    return isDark ? 'Switch to light mode' : 'Switch to dark mode';
  }

  String get logoLabel =>
      isArabic ? 'شعار تطبيق رفيق الدرب' : 'Rafiq Al Darb app logo';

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
      : 'Time remaining for $prayerName prayer';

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

  String get recitations => _t('التلاوات والراديو', 'Recitations & Radio');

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
    return '${surahType(isMeccan)} • $ayahs verses • page $page';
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

  String get helpBody => isArabic
      ? 'التمرير الرأسي: اضغط زر السهمين في الشريط العلوي لبدء التمرير التلقائي، ثم استخدم (+) و(−) لتغيير السرعة، وزر الإيقاف/التشغيل لإيقاف الحركة أو استئنافها من الموضع نفسه.\n\nالوضع الأفقي: يقلب الصفحات أفقيًا وله سرعة مستقلة تمامًا عن سرعة الوضع الرأسي وعن حجم الخط.\n\nحجم الخط: من 18 إلى 36.\n\nالعلامة المرجعية: تحفظ الصفحة الحالية في قائمة العلامات.\n\nملاحظة: النص القرآني الموثق غير مضمّن بعد؛ الواجهة والتنقل والتمرير جاهزة لربطه.'
      : 'Vertical mode: tap the double-down-arrow button in the top bar to start auto-scroll, then use (+) and (−) to change speed, and Stop/Play to pause or resume from the same position.\n\nHorizontal mode: flips pages horizontally with a speed fully independent of vertical speed and font size.\n\nFont size: 18 to 36.\n\nBookmark: saves the current page in the bookmarks list.\n\nNote: the verified Quran text is not bundled yet; the interface, navigation, and scrolling are ready to connect it.';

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
}
