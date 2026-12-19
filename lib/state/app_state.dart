import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../l10n/app_strings.dart';
import '../models/prayer_times.dart';
import '../models/quran_index.dart';
import '../models/reading_mode.dart';
import '../models/user_profile.dart';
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
  ThemeMode _themeMode = ThemeMode.dark;
  UserProfile _profile = UserProfile.initial;
  int _lastPage = 1;
  Set<int> _bookmarks = <int>{};
  int _fontSize = 24;
  ReadingMode _readingMode = ReadingMode.vertical;
  int _verticalSpeed = 3;
  int _horizontalSpeed = 3;
  int _quranPageColor = 0;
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

  PrayerSchedule? get schedule => _schedule;

  Future<void> load() async {
    try {
      await _prefs.init();
      _welcomeSeen = _prefs.welcomeSeen;
      _locale = Locale(_prefs.localeCode == 'en' ? 'en' : 'ar');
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

      _rebuildSchedule();
    } catch (_) {
      // في حال تعذر التخزين نكمل بالقيم الافتراضية.
    } finally {
      WidgetsBinding.instance.addObserver(this);
      _ready = true;
      _notify();
      if (hasLocation) {
        unawaited(_resolveLocationNameForLocale(_locale));
      }
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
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
    setLocale(
      _locale.languageCode == 'ar' ? const Locale('en') : const Locale('ar'),
    );
  }

  void setLocale(Locale locale) {
    final String code = locale.languageCode == 'en' ? 'en' : 'ar';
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
    final String? currentCity = _city;
    final String? currentCountry = _country;
    if (currentCity != null && currentCity.trim().isNotEmpty) {
      if (currentCountry != null && currentCountry.trim().isNotEmpty) {
        return '${currentCity.trim()}، ${currentCountry.trim()}';
      }
      return currentCity.trim();
    }
    if (hasLocation) {
      return strings.locationUnknown;
    }
    return strings.locationNotSet;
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

    final String localeCode = strings.isArabic ? 'ar' : 'en';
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

    final Duration todayOffset = DateTime(
      today.year,
      today.month,
      today.day,
      12,
    ).timeZoneOffset;
    final Duration tomorrowOffset = DateTime(
      tomorrow.year,
      tomorrow.month,
      tomorrow.day,
      12,
    ).timeZoneOffset;

    _schedule = PrayerSchedule(
      date: today,
      today: PrayerTimesCalculator.calculate(
        date: today,
        latitude: lat,
        longitude: lng,
        timeZoneOffset: todayOffset,
      ),
      tomorrow: PrayerTimesCalculator.calculate(
        date: tomorrow,
        latitude: lat,
        longitude: lng,
        timeZoneOffset: tomorrowOffset,
      ),
      sunrise: PrayerTimesCalculator.calculateSunrise(
        date: today,
        latitude: lat,
        longitude: lng,
        timeZoneOffset: todayOffset,
      ),
    );
  }
}
