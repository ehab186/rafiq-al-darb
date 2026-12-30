import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// تظليل الآيات وملاحظاتها: تُحفظ محليًا بمفتاح «سورة:آية».
/// التظليل عرض فقط ولا يمس النص القرآني.
class QuranAyahMarksService {
  QuranAyahMarksService._();

  static const String _highlightsKey = 'quran_ayah_highlights';
  static const String _notesKey = 'quran_ayah_notes';

  /// ألوان التظليل الستة: أصفر، أخضر، أزرق، وردي، برتقالي، بنفسجي.
  static const List<Color> highlightColors = <Color>[
    Color(0xFFFFEB3B),
    Color(0xFF69F0AE),
    Color(0xFF82B1FF),
    Color(0xFFF48FB1),
    Color(0xFFFFB74D),
    Color(0xFFB39DDB),
  ];

  /// يتغير عند أي تعديل ليعيد المصحف رسم التظليل وعلامة القلم.
  static final ValueNotifier<int> version = ValueNotifier<int>(0);

  static Map<String, int> _highlights = <String, int>{};
  static Map<String, String> _notes = <String, String>{};
  static bool _loaded = false;

  static String _key(int surah, int ayah) => '$surah:$ayah';

  static Future<void> ensureLoaded() async {
    if (_loaded) return;
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    _highlights = _decodeIntMap(prefs.getString(_highlightsKey));
    _notes = _decodeStringMap(prefs.getString(_notesKey));
    _loaded = true;
    version.value++;
  }

  static Map<String, int> _decodeIntMap(String? raw) {
    if (raw == null || raw.isEmpty) return <String, int>{};
    try {
      final Object? decoded = jsonDecode(raw);
      if (decoded is Map) {
        return <String, int>{
          for (final MapEntry<dynamic, dynamic> e in decoded.entries)
            if (e.value is num) '${e.key}': (e.value as num).toInt(),
        };
      }
    } catch (_) {}
    return <String, int>{};
  }

  static Map<String, String> _decodeStringMap(String? raw) {
    if (raw == null || raw.isEmpty) return <String, String>{};
    try {
      final Object? decoded = jsonDecode(raw);
      if (decoded is Map) {
        return <String, String>{
          for (final MapEntry<dynamic, dynamic> e in decoded.entries)
            if (e.value is String && (e.value as String).isNotEmpty)
              '${e.key}': e.value as String,
        };
      }
    } catch (_) {}
    return <String, String>{};
  }

  /// رقم لون التظليل أو null إن لم تكن مظللة.
  static int? highlightOf(int surah, int ayah) =>
      _highlights[_key(surah, ayah)];

  static Color? highlightColorOf(int surah, int ayah) {
    final int? index = highlightOf(surah, ayah);
    if (index == null || index < 0 || index >= highlightColors.length) {
      return null;
    }
    return highlightColors[index].withAlpha(150);
  }

  static Future<void> setHighlight(int surah, int ayah, int? colorIndex) async {
    await ensureLoaded();
    if (colorIndex == null) {
      _highlights.remove(_key(surah, ayah));
    } else {
      _highlights[_key(surah, ayah)] = colorIndex;
    }
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    await prefs.setString(_highlightsKey, jsonEncode(_highlights));
    version.value++;
  }

  /// الآيات المظللة مرتبة بالسورة والآية، لقسم المفضلة.
  static List<({int surah, int ayah, int colorIndex})>
  get highlightedAyahs {
    final List<({int surah, int ayah, int colorIndex})> result =
        <({int surah, int ayah, int colorIndex})>[];
    for (final MapEntry<String, int> entry in _highlights.entries) {
      final List<String> parts = entry.key.split(':');
      if (parts.length != 2) continue;
      final int? surah = int.tryParse(parts[0]);
      final int? ayah = int.tryParse(parts[1]);
      if (surah == null || ayah == null) continue;
      result.add((surah: surah, ayah: ayah, colorIndex: entry.value));
    }
    result.sort((a, b) {
      final int bySurah = a.surah.compareTo(b.surah);
      return bySurah != 0 ? bySurah : a.ayah.compareTo(b.ayah);
    });
    return result;
  }

  static String? noteOf(int surah, int ayah) => _notes[_key(surah, ayah)];

  static bool hasNote(int surah, int ayah) =>
      (_notes[_key(surah, ayah)] ?? '').isNotEmpty;

  static Future<void> setNote(int surah, int ayah, String note) async {
    await ensureLoaded();
    final String trimmed = note.trim();
    if (trimmed.isEmpty) {
      _notes.remove(_key(surah, ayah));
    } else {
      _notes[_key(surah, ayah)] = trimmed;
    }
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    await prefs.setString(_notesKey, jsonEncode(_notes));
    version.value++;
  }
}
