import 'dart:async';
import 'dart:convert';

import 'package:material_ui/material_ui.dart';

import '../l10n/app_strings.dart';
import '../models/prayer_times.dart';
import '../models/quran_index.dart';
import '../models/reading_mode.dart';
import '../models/user_profile.dart';
import '../services/adhan_scheduler.dart';
import '../services/location_service.dart';
import '../services/preferences_service.dart';
import '../services/prayer_times_calculator.dart';

/// حالة التطبيق المشتركة: الإعدادات، الملف الشخصي، الموقع، مواقيت الصلاة،
/// وإعدادات قراءة المصحف. تُحفظ القيم محليًا عبر [PreferencesService].
class AppState extends ChangeNotifier with WidgetsBindingObserver {
  AppState({
    PreferencesService? preferences,
    LocationService? locationService,
  }) : _prefs = preferences ?? PreferencesService(),
       _locationService = locationService ?? const LocationService();

  final PreferencesService _prefs;
  final LocationService _locationService;

  bool _ready = false;
  bool _welcomeSeen = false;
  Locale _locale = const Locale('ar');

  /// لغة اختارها المستخدم في شاشات التثبيت الأولى؛ زرار اللغة
  /// على الرئيسية افتراضيًا عربي وإنجليزي بس، إلا لو اختار
  /// لغة تانية من البداية فتظهر لغته في الزرار وتدخل التبديل.
  String? _onboardingLanguage;

  static const Set<String> _supportedLanguageCodes = <String>{
    'ar', 'en', 'fr', 'id', 'tr', 'ur',
  };

  String? get onboardingLanguage => _onboardingLanguage;
  ThemeMode _themeMode = ThemeMode.dark;
  UserProfile _profile = UserProfile.initial;
  int _lastPage = 1;
  Set<int> _bookmarks = <int>{};
  int _fontSize = 24;
  ReadingMode _readingMode = ReadingMode.vertical;
  int _verticalSpeed = 3;
  int _horizontalSpeed = 2;
  int _quranPageColor = 1; // المظهر الأوسط هو الافتراضي.
  double? _latitude;
  double? _longitude;
  String? _city;
  String? _country;
  String _locationNameLocaleCode = 'ar';
  String? _localizedCity;
  String? _localizedCountry;
  String? _localizedNameLocaleCode;
  int _locationNameRequestId = 0;
  bool _locationBusy = false;
  CalculationMethod _calculationMethod = CalculationMethod.egyptian;
  AsrMadhab _asrMadhab = AsrMadhab.shafiiMalikiHanbali;
  Map<Prayer, int> _prayerAdjustments = <Prayer, int>{};
  int? _utcOffsetMinutes;
  bool _dstEnabled = false;
  double _customFajrAngle = 18.0;
  double _customIshaAngle = 18.0;
  Map<String, dynamic> _adhanSettings = <String, dynamic>{};
  PrayerSchedule? _schedule;
  bool _disposed = false;
  bool _retryLocationOnResume = false;

  bool get ready => _ready;

  bool get welcomeSeen => _welcomeSeen;

  Locale get locale => _locale;

  ThemeMode get themeMode => _themeMode;

  bool get isDark => _themeMode == ThemeMode.dark;

  UserProfile get profile => _profile;

  int get lastPage => _lastPage;

  Set<int> get bookmarks => Set<int>.unmodifiable(_bookmarks);

  int get fontSize => _fontSize;

  ReadingMode get readingMode => _readingMode;

  int get verticalSpeed => _verticalSpeed;

  int get horizontalSpeed => _horizontalSpeed;

  int get quranPageColor => _quranPageColor;

  double? get latitude => _latitude;

  double? get longitude => _longitude;

  String? get city => _city;

  String? get country => _country;

  bool get locationBusy => _locationBusy;

  bool get hasLocation => _latitude != null && _longitude != null;

  CalculationMethod get calculationMethod => _calculationMethod;

  AsrMadhab get asrMadhab => _asrMadhab;

  int prayerAdjustment(Prayer prayer) => _prayerAdjustments[prayer] ?? 0;

  /// النطاق الزمني المختار يدويًا بالدقائق، أو null لاستخدام توقيت الجهاز.
  int? get utcOffsetMinutes => _utcOffsetMinutes;

  /// النطاق الفعّال المعروض: المختار، وإلا توقيت الجهاز الحالي.
  int get effectiveUtcOffsetMinutes =>
      _utcOffsetMinutes ?? DateTime.now().timeZoneOffset.inMinutes;

  bool get dstEnabled => _dstEnabled;

  double get customFajrAngle => _customFajrAngle;

  double get customIshaAngle => _customIshaAngle;

  PrayerSchedule? get schedule => _schedule;

  /// إعدادات الأذان المحفوظة (مظاهر ومفاتيح وإعدادات كل صلاة).
  Map<String, dynamic> get adhanSettings =>
      Map<String, dynamic>.unmodifiable(_adhanSettings);

  void updateAdhanSetting(String key, dynamic value) {
    if (key == 'onboardingLanguage' &&
        value is String &&
        _supportedLanguageCodes.contains(value)) {
      _onboardingLanguage = value;
    }
    _adhanSettings = <String, dynamic>{..._adhanSettings, key: value};
    _prefs.setAdhanSettingsJson(jsonEncode(_adhanSettings));
    _scheduleAdhanAlarms();
    _notify();
  }

  /// تحديث مجموعة إعدادات أذان مرة واحدة: حفظ وجدولة وإشعار
  /// واحد، زي تطبيق إعدادات فرض على باقي الصلوات الخمس.
  void updateAdhanSettings(Map<String, dynamic> values) {
    if (values.isEmpty) {
      return;
    }
    _adhanSettings = <String, dynamic>{..._adhanSettings, ...values};
    _prefs.setAdhanSettingsJson(jsonEncode(_adhanSettings));
    _scheduleAdhanAlarms();
    _notify();
  }

  /// إعادة ضبط كل إعدادات التطبيق للوضع الافتراضي، من غير ما
  /// تمس بيانات المستخدم: الاسم والصورة، العلامات المرجعية وآخر
  /// صفحة، التظليل والملاحظات، مفضلة الأذكار، والموقع المحفوظ.
  Future<void> resetSettingsToDefaults() async {
    await _prefs.resetSettingsToDefaults();
    // المعالج يرجع من الأول بعد إعادة الضبط عشان يتجرب تاني.
    _welcomeSeen = false;
    _locale = const Locale('ar');
    _onboardingLanguage = null;
    _themeMode = ThemeMode.dark; // الخلفية الداكنة هي الافتراضية.
    _fontSize = 24;
    _readingMode = ReadingMode.vertical;
    _verticalSpeed = 3;
    _horizontalSpeed = 2;
    _quranPageColor = 1; // إعادة الضبط ترجع للمظهر الأوسط الافتراضي.
    _calculationMethod = CalculationMethod.egyptian;
    _asrMadhab = AsrMadhab.shafiiMalikiHanbali;
    _prayerAdjustments = <Prayer, int>{
      for (final Prayer prayer in Prayer.values) prayer: 0,
    };
    _utcOffsetMinutes = null;
    _dstEnabled = false;
    _customFajrAngle = 18.0;
    _customIshaAngle = 18.0;
    _adhanSettings = <String, dynamic>{};
    // إعادة بناء المواقيت وجدولة الأذان بالإعدادات الافتراضية.
    _rebuildSchedule();
    _notify();
  }

  Future<void> load() async {
    try {
      await _prefs.init();
      _welcomeSeen = _prefs.welcomeSeen;
      _locale = Locale(
        _supportedLanguageCodes.contains(_prefs.localeCode)
            ? _prefs.localeCode
            : 'ar',
      );
      _themeMode = _prefs.themeMode == 'light'
          ? ThemeMode.light
          : ThemeMode.dark;

      final String storedName = _prefs.userName.trim();
      _profile = UserProfile(
        name: storedName == UserProfile.defaultName ? '' : storedName,
        preset: UserProfile.presetFromName(_prefs.avatarPreset),
        imageBase64: _prefs.avatarImage,
      );

      _lastPage = _clampInt(_prefs.lastPage, 1, QuranIndex.pageCount);
      _bookmarks = _prefs.bookmarks
          .where((int page) => page >= 1 && page <= QuranIndex.pageCount)
          .toSet();
      _fontSize = _clampInt(_prefs.fontSize, 18, 36);
      _readingMode = _prefs.readingMode == 'horizontal'
          ? ReadingMode.horizontal
          : ReadingMode.vertical;
      _verticalSpeed = _clampInt(_prefs.verticalSpeed, 1, 10);
      _horizontalSpeed = _clampInt(_prefs.horizontalSpeed, 1, 10);
      _quranPageColor = _clampInt(_prefs.pageColor, 0, 2);

      _latitude = _prefs.latitude;
      _longitude = _prefs.longitude;
      _city = _prefs.city;
      _country = _prefs.country;
      _locationNameLocaleCode = _prefs.locationNameLocaleCode;
      _calculationMethod = CalculationMethodInfo.fromName(
        _prefs.calculationMethod,
      );
      _asrMadhab = AsrMadhabInfo.fromName(_prefs.asrMadhab);
      _prayerAdjustments = <Prayer, int>{
        for (final Prayer prayer in Prayer.values)
          prayer: _clampInt(_prefs.prayerAdjustment(prayer.name), -60, 60),
      };
      _utcOffsetMinutes = _prefs.utcOffsetMinutes;
      _dstEnabled = _prefs.dstEnabled;
      _customFajrAngle = _prefs.customFajrAngle.clamp(0.0, 30.0);
      _customIshaAngle = _prefs.customIshaAngle.clamp(0.0, 30.0);
      final String? adhanJson = _prefs.adhanSettingsJson;
      if (adhanJson != null && adhanJson.isNotEmpty) {
        final dynamic decoded = jsonDecode(adhanJson);
        if (decoded is Map<String, dynamic>) {
          _adhanSettings = decoded;
        }
      }

      final dynamic onboarding = _adhanSettings['onboardingLanguage'];
      if (onboarding is String &&
          _supportedLanguageCodes.contains(onboarding)) {
        _onboardingLanguage = onboarding;
        // اللي اختار لغة تانية في التثبيت قبل ما تترجم الواجهة
        // يلاقي التطبيق بلغته أول ما يفتح بعد التحديث.
        if (_welcomeSeen &&
            onboarding != 'ar' &&
            onboarding != 'en' &&
            _locale.languageCode == 'ar') {
          _locale = Locale(onboarding);
          _prefs.setLocaleCode(onboarding);
        }
      }

      _rebuildSchedule();
    } catch (_) {
      // في حال تعذر التخزين نكمل بالقيم الافتراضية.
    } finally {
      WidgetsBinding.instance.addObserver(this);
      _ready = true;
      _notify();
      // أذونات الأذان بتتفحص وتتطلب من بطاقة التنبيه في قسم
      // الأذان خطوة خطوة، مش بفتح صفحات إعدادات تلقائيًا.
      if (hasLocation) {
        unawaited(_resolveLocationNameForLocale(_locale));
      }
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      // الرجوع من إعدادات الأذونات أو فتح التطبيق من جديد:
      // إعادة جدولة الأذان عشان أي إذن اكتمل يشتغل فورًا.
      _scheduleAdhanAlarms();
    }
    if (state == AppLifecycleState.resumed && _retryLocationOnResume) {
      _retryLocationOnResume = false;
      refreshLocation();
    }
  }

  static int _clampInt(int value, int min, int max) {
    if (value < min) {
      return min;
    }
    if (value > max) {
      return max;
    }
    return value;
  }

  void _notify() {
    if (!_disposed) {
      notifyListeners();
    }
  }

  @override
  void dispose() {
    if (_ready) {
      WidgetsBinding.instance.removeObserver(this);
    }
    _disposed = true;
    super.dispose();
  }

  void markWelcomeSeen() {
    if (_welcomeSeen) {
      return;
    }
    _welcomeSeen = true;
    _prefs.setWelcomeSeen(true);
    _notify();
  }

  void toggleLocale() {
    // الافتراضي عربي وإنجليزي بس؛ لغة التثبيت التانية تدخل
    // التبديل وتظهر في زرار اللغة على الرئيسية.
    final String? onboarding = _onboardingLanguage;
    final List<String> cycle = <String>[
      if (onboarding != null && onboarding != 'ar' && onboarding != 'en')
        onboarding,
      'ar',
      'en',
    ];
    final int index = cycle.indexOf(_locale.languageCode);
    setLocale(Locale(cycle[(index + 1) % cycle.length]));
  }

  void setLocale(Locale locale) {
    final String code = _supportedLanguageCodes.contains(locale.languageCode)
        ? locale.languageCode
        : 'ar';
    if (code == _locale.languageCode) {
      return;
    }
    _locale = Locale(code);
    _prefs.setLocaleCode(code);
    _notify();
    if (hasLocation) {
      unawaited(_resolveLocationNameForLocale(_locale));
    }
  }

  void toggleTheme() {
    setThemeMode(isDark ? ThemeMode.light : ThemeMode.dark);
  }

  void setThemeMode(ThemeMode mode) {
    final ThemeMode target = mode == ThemeMode.light
        ? ThemeMode.light
        : ThemeMode.dark;
    if (target == _themeMode) {
      return;
    }
    _themeMode = target;
    _prefs.setThemeMode(target == ThemeMode.light ? 'light' : 'dark');
    _notify();
  }

  Future<void> updateProfile({
    String? name,
    AvatarPreset? preset,
    String? imageBase64,
    bool clearImage = false,
  }) async {
    String nextName = name?.trim() ?? _profile.name.trim();
    if (nextName == UserProfile.defaultName) {
      nextName = '';
    }
    if (nextName.length > 40) {
      nextName = nextName.substring(0, 40);
    }

    final UserProfile next = _profile.copyWith(
      name: nextName,
      preset: preset,
      imageBase64: imageBase64,
      clearImage: clearImage,
    );
    _profile = next;
    _notify();

    await _prefs.setUserName(next.name);
    await _prefs.setAvatarPreset(next.preset.name);
    await _prefs.setAvatarImage(next.imageBase64);
  }

  void setLastPage(int page) {
    final int target = _clampInt(page, 1, QuranIndex.pageCount);
    _lastPage = target;
    _prefs.setLastPage(target);
  }

  bool isBookmarked(int page) => _bookmarks.contains(page);

  void toggleBookmark(int page) {
    if (_bookmarks.contains(page)) {
      _bookmarks.remove(page);
    } else {
      _bookmarks.add(page);
    }
    _prefs.setBookmarks(_bookmarks);
    _notify();
  }

  void setFontSize(int size) {
    final int target = _clampInt(size, 18, 36);
    if (target == _fontSize) {
      return;
    }
    _fontSize = target;
    _prefs.setFontSize(target);
    _notify();
  }

  void setReadingMode(ReadingMode mode) {
    if (mode == _readingMode) {
      return;
    }
    _readingMode = mode;
    _prefs.setReadingMode(
      mode == ReadingMode.horizontal ? 'horizontal' : 'vertical',
    );
    _notify();
  }

  void setVerticalSpeed(int speed) {
    final int target = _clampInt(speed, 1, 10);
    if (target == _verticalSpeed) {
      return;
    }
    _verticalSpeed = target;
    _prefs.setVerticalSpeed(target);
    _notify();
  }

  void setHorizontalSpeed(int speed) {
    final int target = _clampInt(speed, 1, 10);
    if (target == _horizontalSpeed) {
      return;
    }
    _horizontalSpeed = target;
    _prefs.setHorizontalSpeed(target);
    _notify();
  }

  void setQuranPageColor(int index) {
    final int target = _clampInt(index, 0, 2);
    if (target == _quranPageColor) {
      return;
    }
    _quranPageColor = target;
    _prefs.setPageColor(target);
    _notify();
  }

  String locationLabel(AppStrings strings) {
    // نفس تسمية الرئيسية: الاسم المعاد تسميته بلغة التطبيق أولًا،
    // حتى لا يبقى اسم منطقة قديم محفوظ ظاهرًا في صفحة المواقيت.
    return homeLocationLabel(strings);
  }

  String homeLocationLabel(AppStrings strings) {
    String? format(String? city, String? country) {
      if (city == null || city.trim().isEmpty) {
        return null;
      }
      final String trimmedCity = city.trim();
      if (country == null || country.trim().isEmpty) {
        return trimmedCity;
      }
      final String separator = strings.isArabic ? '، ' : ', ';
      return '$trimmedCity$separator${country.trim()}';
    }

    final String localeCode = strings.isArabic ? 'ar' : _locale.languageCode;
    if (_localizedNameLocaleCode == localeCode) {
      return format(_localizedCity, _localizedCountry) ??
          strings.locationUnknown;
    }
    if (!hasLocation) {
      return format(_city, _country) ?? strings.locationNotSet;
    }
    if (_locationNameLocaleCode == localeCode) {
      final String? savedLabel = format(_city, _country);
      if (savedLabel != null) {
        return savedLabel;
      }
    }
    return strings.locationUnknown;
  }

  Future<LocationResult> refreshLocation() async {
    if (_locationBusy) {
      return const LocationResult(status: LocationStatus.failed);
    }
    _locationNameRequestId++;
    final Locale locationLocale = _locale;
    _locationBusy = true;
    _notify();

    final LocationResult result = await _locationService.determineLocation(
      locale: locationLocale,
    );
    _locationBusy = false;
    _retryLocationOnResume =
        result.status == LocationStatus.serviceDisabled ||
        result.status == LocationStatus.permissionDeniedForever;

    if (result.status == LocationStatus.success && result.hasCoordinates) {
      _latitude = result.latitude;
      _longitude = result.longitude;
      _city = result.city;
      _country = result.country;
      _locationNameLocaleCode = locationLocale.languageCode;
      _localizedCity = result.city;
      _localizedCountry = result.country;
      _localizedNameLocaleCode = locationLocale.languageCode;
      await _prefs.setLocation(
        latitude: result.latitude,
        longitude: result.longitude,
        city: result.city,
        country: result.country,
        nameLocaleCode: locationLocale.languageCode,
      );
      _rebuildSchedule();
    }
    _notify();
    if (hasLocation && _locale.languageCode != locationLocale.languageCode) {
      unawaited(_resolveLocationNameForLocale(_locale));
    }
    return result;
  }

  Future<void> setManualLocationName({
    required String city,
    required String country,
  }) async {
    _locationNameRequestId++;
    final String nextCity = city.trim();
    final String nextCountry = country.trim();

    _city = nextCity.isEmpty ? null : nextCity;
    _country = nextCountry.isEmpty ? null : nextCountry;
    _locationNameLocaleCode = _locale.languageCode;
    _localizedCity = _city;
    _localizedCountry = _country;
    _localizedNameLocaleCode = _locale.languageCode;
    _notify();

    await _prefs.setLocation(
      latitude: _latitude,
      longitude: _longitude,
      city: _city,
      country: _country,
      nameLocaleCode: _locale.languageCode,
    );
  }

  /// حفظ مكان مختار يدويًا بالبحث عن مدينة، بإحداثياته،
  /// وإعادة بناء المواقيت وجدولة الأذان عليه فورًا.
  Future<void> setManualLocation({
    required String city,
    required String country,
    required double latitude,
    required double longitude,
  }) async {
    _locationNameRequestId++;
    _latitude = latitude;
    _longitude = longitude;
    _city = city.trim().isEmpty ? null : city.trim();
    _country = country.trim().isEmpty ? null : country.trim();
    _locationNameLocaleCode = _locale.languageCode;
    _localizedCity = _city;
    _localizedCountry = _country;
    _localizedNameLocaleCode = _locale.languageCode;
    await _prefs.setLocation(
      latitude: latitude,
      longitude: longitude,
      city: _city,
      country: _country,
      nameLocaleCode: _locale.languageCode,
    );
    _rebuildSchedule();
    _notify();
  }

  Future<void> _resolveLocationNameForLocale(Locale locale) async {
    final double? latitude = _latitude;
    final double? longitude = _longitude;
    if (latitude == null || longitude == null) {
      return;
    }

    final int requestId = ++_locationNameRequestId;
    final LocationResult result = await _locationService.resolveLocationName(
      latitude: latitude,
      longitude: longitude,
      locale: locale,
    );
    if (_disposed ||
        requestId != _locationNameRequestId ||
        locale.languageCode != _locale.languageCode ||
        latitude != _latitude ||
        longitude != _longitude ||
        result.status != LocationStatus.success) {
      return;
    }

    _localizedCity = result.city;
    _localizedCountry = result.country;
    _localizedNameLocaleCode = locale.languageCode;
    _notify();
  }

  void setCalculationMethod(CalculationMethod method) {
    if (method == _calculationMethod) {
      return;
    }
    _calculationMethod = method;
    _prefs.setCalculationMethod(method.name);
    _rebuildSchedule();
    _notify();
  }

  void setAsrMadhab(AsrMadhab madhab) {
    if (madhab == _asrMadhab) {
      return;
    }
    _asrMadhab = madhab;
    _prefs.setAsrMadhab(madhab.name);
    _rebuildSchedule();
    _notify();
  }

  void setPrayerAdjustment(Prayer prayer, int minutes) {
    final int target = _clampInt(minutes, -60, 60);
    if (target == prayerAdjustment(prayer)) {
      return;
    }
    _prayerAdjustments = <Prayer, int>{
      ..._prayerAdjustments,
      prayer: target,
    };
    _prefs.setPrayerAdjustment(prayer.name, target);
    _rebuildSchedule();
    _notify();
  }

  /// حفظ النطاق الزمني والتوقيت الصيفي معًا وتطبيقهما على المواقيت.
  void setTimeZoneAndDst({required int offsetMinutes, required bool dst}) {
    _utcOffsetMinutes = _clampInt(offsetMinutes, -720, 840);
    _dstEnabled = dst;
    _prefs.setUtcOffsetMinutes(_utcOffsetMinutes!);
    _prefs.setDstEnabled(dst);
    _rebuildSchedule();
    _notify();
  }

  void setCustomAngles({required double fajrAngle, required double ishaAngle}) {
    _customFajrAngle = fajrAngle.clamp(0.0, 30.0);
    _customIshaAngle = ishaAngle.clamp(0.0, 30.0);
    _prefs.setCustomAngles(
      fajrAngle: _customFajrAngle,
      ishaAngle: _customIshaAngle,
    );
    _rebuildSchedule();
    _notify();
  }

  void ensureScheduleCurrent() {
    if (!hasLocation) {
      return;
    }
    final DateTime now = DateTime.now();
    final DateTime today = DateTime(now.year, now.month, now.day);
    final PrayerSchedule? current = _schedule;
    if (current == null || current.date != today) {
      _rebuildSchedule();
      _notify();
    }
  }

  PrayerEntry? nextPrayer(DateTime now) => _schedule?.nextAfter(now);

  /// مواقيت أي يوم بالمكان وطريقة الحساب والمذهب والتصحيحات الحالية،
  /// وتستخدمها إمساكية رمضان لأيام الشهر كله.
  List<PrayerEntry> entriesForDate(DateTime date) {
    final double? lat = _latitude;
    final double? lng = _longitude;
    if (lat == null || lng == null) {
      return const <PrayerEntry>[];
    }
    final DateTime day = DateTime(date.year, date.month, date.day);
    final int? chosenOffset = _utcOffsetMinutes;
    final int dstMinutes = _dstEnabled ? 60 : 0;
    final Duration offset = chosenOffset != null
        ? Duration(minutes: chosenOffset + dstMinutes)
        : DateTime(day.year, day.month, day.day, 12).timeZoneOffset +
              Duration(minutes: dstMinutes);
    return PrayerTimesCalculator.calculate(
      date: day,
      latitude: lat,
      longitude: lng,
      timeZoneOffset: offset,
      method: _calculationMethod,
      asrMadhab: _asrMadhab,
      adjustments: _prayerAdjustments,
      customFajrAngle: _customFajrAngle,
      customIshaAngle: _customIshaAngle,
    );
  }

  void _rebuildSchedule() {
    final double? lat = _latitude;
    final double? lng = _longitude;
    if (lat == null || lng == null) {
      _schedule = null;
      return;
    }
    final DateTime now = DateTime.now();
    final DateTime today = DateTime(now.year, now.month, now.day);
    final DateTime tomorrow = DateTime(today.year, today.month, today.day + 1);

    // النطاق المختار يدويًا يسبق توقيت الجهاز، والتوقيت الصيفي يزود ساعة.
    final int? chosenOffset = _utcOffsetMinutes;
    final int dstMinutes = _dstEnabled ? 60 : 0;
    final Duration todayOffset = chosenOffset != null
        ? Duration(minutes: chosenOffset + dstMinutes)
        : DateTime(today.year, today.month, today.day, 12).timeZoneOffset +
              Duration(minutes: dstMinutes);
    final Duration tomorrowOffset = chosenOffset != null
        ? Duration(minutes: chosenOffset + dstMinutes)
        : DateTime(
                tomorrow.year,
                tomorrow.month,
                tomorrow.day,
                12,
              ).timeZoneOffset +
              Duration(minutes: dstMinutes);

    _schedule = PrayerSchedule(
      date: today,
      today: PrayerTimesCalculator.calculate(
        date: today,
        latitude: lat,
        longitude: lng,
        timeZoneOffset: todayOffset,
        method: _calculationMethod,
        asrMadhab: _asrMadhab,
        adjustments: _prayerAdjustments,
        customFajrAngle: _customFajrAngle,
        customIshaAngle: _customIshaAngle,
      ),
      tomorrow: PrayerTimesCalculator.calculate(
        date: tomorrow,
        latitude: lat,
        longitude: lng,
        timeZoneOffset: tomorrowOffset,
        method: _calculationMethod,
        asrMadhab: _asrMadhab,
        adjustments: _prayerAdjustments,
        customFajrAngle: _customFajrAngle,
        customIshaAngle: _customIshaAngle,
      ),
      sunrise: PrayerTimesCalculator.calculateSunrise(
        date: today,
        latitude: lat,
        longitude: lng,
        timeZoneOffset: todayOffset,
      ),
    );
    _scheduleAdhanAlarms();
  }

  /// يبني مواقيت سبعة أيام قادمة ويجدول أذاناتها الفعلية
  /// حسب إعدادات كل فرض المحفوظة.
  void _scheduleAdhanAlarms() {
    final double? lat = _latitude;
    final double? lng = _longitude;
    if (lat == null || lng == null) {
      // من غير موقع مفيش مواقيت أذان، لكن تذكير مناسبات
      // التقويم الهجري ما يحتاجش موقع ويتجدول برضه.
      AdhanScheduler.scheduleSoon(
        entries: const <PrayerEntry>[],
        settings: _adhanSettings,
      );
      return;
    }
    final DateTime now = DateTime.now();
    final DateTime today = DateTime(now.year, now.month, now.day);
    final List<PrayerEntry> entries = <PrayerEntry>[];
    final List<DateTime?> sunriseTimes = <DateTime?>[];
    for (int day = 0; day < 7; day++) {
      final DateTime date =
          DateTime(today.year, today.month, today.day + day);
      final int? chosenOffset = _utcOffsetMinutes;
      final int dstMinutes = _dstEnabled ? 60 : 0;
      final Duration offset = chosenOffset != null
          ? Duration(minutes: chosenOffset + dstMinutes)
          : DateTime(date.year, date.month, date.day, 12).timeZoneOffset +
                Duration(minutes: dstMinutes);
      entries.addAll(
        PrayerTimesCalculator.calculate(
          date: date,
          latitude: lat,
          longitude: lng,
          timeZoneOffset: offset,
          method: _calculationMethod,
          asrMadhab: _asrMadhab,
          adjustments: _prayerAdjustments,
          customFajrAngle: _customFajrAngle,
          customIshaAngle: _customIshaAngle,
        ),
      );
      sunriseTimes.add(
        PrayerTimesCalculator.calculateSunrise(
          date: date,
          latitude: lat,
          longitude: lng,
          timeZoneOffset: offset,
        ),
      );
    }
    AdhanScheduler.scheduleSoon(
      entries: entries,
      settings: _adhanSettings,
      sunriseTimes: sunriseTimes,
    );
    // الإشعار الدائم بالصلاة القادمة وعدها التنازلي لو مفعّل.
    final DateTime now2 = DateTime.now();
    PrayerEntry? nextEntry;
    for (final PrayerEntry e in entries) {
      if (e.time.isAfter(now2)) {
        nextEntry = e;
        break;
      }
    }
    AdhanScheduler.updatePersistentNotification(
      enabled: _adhanSettings['persistentNotification'] == true &&
          nextEntry != null,
      title: nextEntry == null
          ? ''
          : 'الوقت المتبقي على صلاة ${nextEntry.prayer.nameAr}',
      whenMillis: nextEntry?.time.millisecondsSinceEpoch ?? 0,
    );
  }
}
