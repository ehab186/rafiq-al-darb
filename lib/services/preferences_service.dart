import 'package:shared_preferences/shared_preferences.dart';

/// غلاف بسيط فوق SharedPreferences لحفظ إعدادات التطبيق محليًا.
class PreferencesService {
  SharedPreferences? _prefs;

  Future<void> init() async {
    _prefs = await SharedPreferences.getInstance();
  }

  SharedPreferences? get _store => _prefs;

  static const String _welcomeSeenKey = 'welcome_seen';
  static const String _localeKey = 'locale_code';
  static const String _themeKey = 'theme_mode';
  static const String _userNameKey = 'user_name';
  static const String _avatarPresetKey = 'avatar_preset';
  static const String _avatarImageKey = 'avatar_image';
  static const String _lastPageKey = 'last_page';
  static const String _bookmarksKey = 'bookmarks';
  static const String _fontSizeKey = 'font_size';
  static const String _readingModeKey = 'reading_mode';
  static const String _verticalSpeedKey = 'vertical_speed';
  static const String _horizontalSpeedKey = 'horizontal_speed';
  static const String _pageColorKey = 'quran_page_color';
  static const String _latitudeKey = 'location_lat';
  static const String _longitudeKey = 'location_lng';
  static const String _cityKey = 'location_city';
  static const String _countryKey = 'location_country';
  static const String _locationNameLocaleKey = 'location_name_locale';
  static const String _calculationMethodKey = 'calculation_method';
  static const String _asrMadhabKey = 'asr_madhab';
  static const String _prayerAdjustmentPrefix = 'prayer_adjust_';
  static const String _utcOffsetMinutesKey = 'utc_offset_minutes';
  static const String _dstEnabledKey = 'dst_enabled';
  static const String _customFajrAngleKey = 'custom_fajr_angle';
  static const String _customIshaAngleKey = 'custom_isha_angle';
  static const String _adhanSettingsKey = 'adhan_settings_json';

  bool get welcomeSeen => _store?.getBool(_welcomeSeenKey) ?? false;

  Future<void> setWelcomeSeen(bool value) async {
    final SharedPreferences? store = _store;
    if (store == null) {
      return;
    }
    await store.setBool(_welcomeSeenKey, value);
  }

  String get localeCode => _store?.getString(_localeKey) ?? 'ar';

  Future<void> setLocaleCode(String value) async {
    final SharedPreferences? store = _store;
    if (store == null) {
      return;
    }
    await store.setString(_localeKey, value);
  }

  String get themeMode => _store?.getString(_themeKey) ?? 'dark';

  Future<void> setThemeMode(String value) async {
    final SharedPreferences? store = _store;
    if (store == null) {
      return;
    }
    await store.setString(_themeKey, value);
  }

  String get userName => _store?.getString(_userNameKey) ?? '';

  Future<void> setUserName(String value) async {
    final SharedPreferences? store = _store;
    if (store == null) {
      return;
    }
    await store.setString(_userNameKey, value);
  }

  String get avatarPreset => _store?.getString(_avatarPresetKey) ?? 'person';

  Future<void> setAvatarPreset(String value) async {
    final SharedPreferences? store = _store;
    if (store == null) {
      return;
    }
    await store.setString(_avatarPresetKey, value);
  }

  String? get avatarImage => _store?.getString(_avatarImageKey);

  Future<void> setAvatarImage(String? value) async {
    final SharedPreferences? store = _store;
    if (store == null) {
      return;
    }
    if (value == null || value.isEmpty) {
      await store.remove(_avatarImageKey);
    } else {
      await store.setString(_avatarImageKey, value);
    }
  }

  int get lastPage => _store?.getInt(_lastPageKey) ?? 1;

  Future<void> setLastPage(int value) async {
    final SharedPreferences? store = _store;
    if (store == null) {
      return;
    }
    await store.setInt(_lastPageKey, value);
  }

  List<int> get bookmarks {
    final List<String> raw =
        _store?.getStringList(_bookmarksKey) ?? const <String>[];
    final List<int> result = <int>[];
    for (final String value in raw) {
      final int? parsed = int.tryParse(value);
      if (parsed != null) {
        result.add(parsed);
      }
    }
    return result;
  }

  Future<void> setBookmarks(Iterable<int> pages) async {
    final SharedPreferences? store = _store;
    if (store == null) {
      return;
    }
    await store.setStringList(_bookmarksKey, <String>[
      for (final int page in pages) '$page',
    ]);
  }

  int get fontSize => _store?.getInt(_fontSizeKey) ?? 24;

  Future<void> setFontSize(int value) async {
    final SharedPreferences? store = _store;
    if (store == null) {
      return;
    }
    await store.setInt(_fontSizeKey, value);
  }

  String get readingMode => _store?.getString(_readingModeKey) ?? 'vertical';

  Future<void> setReadingMode(String value) async {
    final SharedPreferences? store = _store;
    if (store == null) {
      return;
    }
    await store.setString(_readingModeKey, value);
  }

  int get verticalSpeed => _store?.getInt(_verticalSpeedKey) ?? 3;

  Future<void> setVerticalSpeed(int value) async {
    final SharedPreferences? store = _store;
    if (store == null) {
      return;
    }
    await store.setInt(_verticalSpeedKey, value);
  }

  int get horizontalSpeed => _store?.getInt(_horizontalSpeedKey) ?? 2;

  Future<void> setHorizontalSpeed(int value) async {
    final SharedPreferences? store = _store;
    if (store == null) {
      return;
    }
    await store.setInt(_horizontalSpeedKey, value);
  }

  /// الافتراضي هو المظهر الأوسط (1)؛ اختيار المستخدم المحفوظ يُحترم.
  int get pageColor => _store?.getInt(_pageColorKey) ?? 1;

  Future<void> setPageColor(int value) async {
    final SharedPreferences? store = _store;
    if (store == null) {
      return;
    }
    await store.setInt(_pageColorKey, value);
  }

  double? get latitude => _store?.getDouble(_latitudeKey);

  double? get longitude => _store?.getDouble(_longitudeKey);

  String? get city => _store?.getString(_cityKey);

  String? get country => _store?.getString(_countryKey);

  String get locationNameLocaleCode =>
      _store?.getString(_locationNameLocaleKey) ?? 'ar';

  Future<void> setLocation({
    double? latitude,
    double? longitude,
    String? city,
    String? country,
    String nameLocaleCode = 'ar',
  }) async {
    final SharedPreferences? store = _store;
    if (store == null) {
      return;
    }
    if (latitude == null) {
      await store.remove(_latitudeKey);
    } else {
      await store.setDouble(_latitudeKey, latitude);
    }
    if (longitude == null) {
      await store.remove(_longitudeKey);
    } else {
      await store.setDouble(_longitudeKey, longitude);
    }
    await _setOptionalString(store, _cityKey, city);
    await _setOptionalString(store, _countryKey, country);
    await store.setString(_locationNameLocaleKey, nameLocaleCode);
  }

  String? get calculationMethod => _store?.getString(_calculationMethodKey);

  Future<void> setCalculationMethod(String value) async {
    final SharedPreferences? store = _store;
    if (store == null) {
      return;
    }
    await store.setString(_calculationMethodKey, value);
  }

  String? get asrMadhab => _store?.getString(_asrMadhabKey);

  Future<void> setAsrMadhab(String value) async {
    final SharedPreferences? store = _store;
    if (store == null) {
      return;
    }
    await store.setString(_asrMadhabKey, value);
  }

  int prayerAdjustment(String prayerName) {
    return _store?.getInt('$_prayerAdjustmentPrefix$prayerName') ?? 0;
  }

  Future<void> setPrayerAdjustment(String prayerName, int minutes) async {
    final SharedPreferences? store = _store;
    if (store == null) {
      return;
    }
    await store.setInt('$_prayerAdjustmentPrefix$prayerName', minutes);
  }

  int? get utcOffsetMinutes => _store?.getInt(_utcOffsetMinutesKey);

  Future<void> setUtcOffsetMinutes(int value) async {
    final SharedPreferences? store = _store;
    if (store == null) {
      return;
    }
    await store.setInt(_utcOffsetMinutesKey, value);
  }

  bool get dstEnabled => _store?.getBool(_dstEnabledKey) ?? false;

  Future<void> setDstEnabled(bool value) async {
    final SharedPreferences? store = _store;
    if (store == null) {
      return;
    }
    await store.setBool(_dstEnabledKey, value);
  }

  double get customFajrAngle => _store?.getDouble(_customFajrAngleKey) ?? 18.0;

  double get customIshaAngle => _store?.getDouble(_customIshaAngleKey) ?? 18.0;

  Future<void> setCustomAngles({
    required double fajrAngle,
    required double ishaAngle,
  }) async {
    final SharedPreferences? store = _store;
    if (store == null) {
      return;
    }
    await store.setDouble(_customFajrAngleKey, fajrAngle);
    await store.setDouble(_customIshaAngleKey, ishaAngle);
  }

  String? get adhanSettingsJson => _store?.getString(_adhanSettingsKey);

  Future<void> setAdhanSettingsJson(String value) async {
    final SharedPreferences? store = _store;
    if (store == null) {
      return;
    }
    await store.setString(_adhanSettingsKey, value);
  }

  /// إعادة ضبط الإعدادات للافتراضية: بيمسح مفاتيح الإعدادات بس،
  /// وبيسيب بيانات المستخدم زي ما هي: الاسم والصورة، العلامات
  /// المرجعية وآخر صفحة، التظليل والملاحظات، مفضلة الأذكار
  /// وتقدمها، والموقع المحفوظ.
  Future<void> resetSettingsToDefaults() async {
    final SharedPreferences? store = _store;
    if (store == null) {
      return;
    }
    const List<String> settingKeys = <String>[
      _localeKey,
      _themeKey,
      _fontSizeKey,
      _readingModeKey,
      _verticalSpeedKey,
      _horizontalSpeedKey,
      _pageColorKey,
      _calculationMethodKey,
      _asrMadhabKey,
      _utcOffsetMinutesKey,
      _dstEnabledKey,
      _customFajrAngleKey,
      _customIshaAngleKey,
      _adhanSettingsKey,
      // إعادة الضبط ترجع معالج إعداد أول مرة من الأول.
      _welcomeSeenKey,
      // إعدادات في خدمات تانية، نفس مفاتيحها بالحرف:
      'quran_audio_default_reciter',
      'adhkar_font_size',
      'adhkar_show_diacritics',
    ];
    for (final String key in settingKeys) {
      await store.remove(key);
    }
    // تصحيحات مواقيت كل صلاة اليدوية.
    for (final String key in store.getKeys().toList()) {
      if (key.startsWith(_prayerAdjustmentPrefix)) {
        await store.remove(key);
      }
    }
  }

  Future<void> _setOptionalString(
    SharedPreferences store,
    String key,
    String? value,
  ) async {
    if (value == null || value.trim().isEmpty) {
      await store.remove(key);
    } else {
      await store.setString(key, value.trim());
    }
  }
}
