import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/adhkar_models.dart';

/// حالة المعاينة العامة لقسم الأذكار.
///
/// تحفظ هذه الخدمة تفاعلات الهيكل التجريبي فقط إلى أن تُعتمد ملفات المحتوى
/// الشرعي. مفاتيحها معزولة عن تفضيلات المصحف وبقية التطبيق.
class AdhkarProgressController extends ChangeNotifier {
  static const String _dayKey = 'adhkar_preview_day';
  static const String _progressKey = 'adhkar_preview_progress';
  static const String _favoritesKey = 'adhkar_preview_favorites';
  static const String _fontSizeKey = 'adhkar_font_size';
  static const String _diacriticsKey = 'adhkar_show_diacritics';
  static const String _lastSectionKey = 'adhkar_last_section';
  static const String _lastItemKey = 'adhkar_last_item';
  static const String _lastSessionKey = 'adhkar_last_session';
  static const String _lastScrollKey = 'adhkar_last_scroll';

  SharedPreferences? _prefs;
  final Map<String, int> _progress = <String, int>{};
  final Set<String> _favorites = <String>{};

  bool _loaded = false;
  int _fontSize = 24;
  bool _showDiacritics = true;
  AdhkarSectionId? _lastSection;
  AdhkarPrayerSession? _lastSession;
  int _lastItem = 0;
  double _lastScrollOffset = 0;

  bool get loaded => _loaded;
  int get fontSize => _fontSize;
  bool get showDiacritics => _showDiacritics;
  AdhkarSectionId? get lastSection => _lastSection;
  AdhkarPrayerSession? get lastSession => _lastSession;
  int get lastItem => _lastItem;
  double get lastScrollOffset => _lastScrollOffset;

  Future<void> load() async {
    if (_loaded) {
      return;
    }
    _prefs = await SharedPreferences.getInstance();
    await _ensureCurrentDay();

    _fontSize = _clampFontSize(_prefs?.getInt(_fontSizeKey) ?? 24);
    _showDiacritics = _prefs?.getBool(_diacriticsKey) ?? true;
    _favorites
      ..clear()
      ..addAll(_prefs?.getStringList(_favoritesKey) ?? const <String>[]);
    _readProgress(_prefs?.getStringList(_progressKey) ?? const <String>[]);
    _lastSection = AdhkarSectionIdStorage.fromStorageKey(
      _prefs?.getString(_lastSectionKey),
    );
    _lastSession = AdhkarPrayerSessionStorage.fromStorageKey(
      _prefs?.getString(_lastSessionKey),
    );
    _lastItem = _nonNegativeInt(_prefs?.getInt(_lastItemKey) ?? 0);
    _lastScrollOffset = _nonNegativeDouble(
      _prefs?.getDouble(_lastScrollKey) ?? 0,
    );
    _loaded = true;
    notifyListeners();
  }

  Future<void> ensureCurrentDay() async {
    if (!_loaded) {
      return;
    }
    final bool reset = await _ensureCurrentDay();
    if (reset) {
      notifyListeners();
    }
  }

  int progressFor(String key) => _progress[key] ?? 0;

  bool isFavorite(String key) => _favorites.contains(key);

  /// مفاتيح الأذكار المفضلة، لقسم المفضلة.
  Set<String> get favoriteKeys => Set<String>.unmodifiable(_favorites);

  void increment({required String key, required int target}) {
    final int current = progressFor(key);
    if (current >= target) {
      return;
    }
    _progress[key] = math.min(target, current + 1);
    _persistProgress();
    notifyListeners();
  }

  void toggleFavorite(String key) {
    if (!_favorites.add(key)) {
      _favorites.remove(key);
    }
    _persistFavorites();
    notifyListeners();
  }

  void setFontSize(int size) {
    final int target = _clampFontSize(size);
    if (target == _fontSize) {
      return;
    }
    _fontSize = target;
    _prefs?.setInt(_fontSizeKey, target);
    notifyListeners();
  }

  void setShowDiacritics(bool value) {
    if (value == _showDiacritics) {
      return;
    }
    _showDiacritics = value;
    _prefs?.setBool(_diacriticsKey, value);
    notifyListeners();
  }

  void setLastPosition({
    required AdhkarSectionId section,
    required int item,
    required double scrollOffset,
    AdhkarPrayerSession? session,
  }) {
    _lastSection = section;
    _lastItem = _nonNegativeInt(item);
    _lastScrollOffset = _nonNegativeDouble(scrollOffset);
    _lastSession = session;
    _prefs?.setString(_lastSectionKey, section.storageKey);
    _prefs?.setInt(_lastItemKey, _lastItem);
    _prefs?.setDouble(_lastScrollKey, _lastScrollOffset);
    if (session == null) {
      _prefs?.remove(_lastSessionKey);
    } else {
      _prefs?.setString(_lastSessionKey, session.storageKey);
    }
  }

  void resetSection(AdhkarSectionId section) {
    final String prefix = '${section.storageKey}:';
    _progress.removeWhere((String key, int value) => key.startsWith(prefix));
    _persistProgress();
    notifyListeners();
  }

  static String progressKey({
    required AdhkarSectionId section,
    required String itemId,
    AdhkarPrayerSession? session,
  }) {
    final String sessionPart = session?.storageKey ?? 'general';
    return '${section.storageKey}:$sessionPart:$itemId';
  }

  static int _clampFontSize(int value) {
    if (value < 18) {
      return 18;
    }
    if (value > 36) {
      return 36;
    }
    return value;
  }

  Future<bool> _ensureCurrentDay() async {
    final SharedPreferences? prefs = _prefs;
    if (prefs == null) {
      return false;
    }
    final String today = _todayKey();
    if (prefs.getString(_dayKey) == today) {
      return false;
    }
    _progress.clear();
    await prefs.setString(_dayKey, today);
    await prefs.remove(_progressKey);
    return true;
  }

  static int _nonNegativeInt(int value) => value < 0 ? 0 : value;

  static double _nonNegativeDouble(double value) => value < 0 ? 0 : value;

  void _readProgress(List<String> values) {
    _progress.clear();
    for (final String value in values) {
      final int separator = value.lastIndexOf('=');
      if (separator <= 0 || separator == value.length - 1) {
        continue;
      }
      final int? count = int.tryParse(value.substring(separator + 1));
      if (count != null && count >= 0) {
        _progress[value.substring(0, separator)] = count;
      }
    }
  }

  Future<void> _persistProgress() async {
    await _prefs?.setStringList(_progressKey, <String>[
      for (final MapEntry<String, int> entry in _progress.entries)
        '${entry.key}=${entry.value}',
    ]);
  }

  Future<void> _persistFavorites() async {
    await _prefs?.setStringList(_favoritesKey, _favorites.toList());
  }

  static String _todayKey() {
    final DateTime now = DateTime.now();
    final String month = now.month.toString().padLeft(2, '0');
    final String day = now.day.toString().padLeft(2, '0');
    return '${now.year}-$month-$day';
  }
}
