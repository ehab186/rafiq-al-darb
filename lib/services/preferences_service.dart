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

  int get horizontalSpeed => _store?.getInt(_horizontalSpeedKey) ?? 3;

  Future<void> setHorizontalSpeed(int value) async {
    final SharedPreferences? store = _store;
    if (store == null) {
      return;
    }
    await store.setInt(_horizontalSpeedKey, value);
  }

  int get pageColor => _store?.getInt(_pageColorKey) ?? 0;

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
