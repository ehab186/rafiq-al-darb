import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart' show rootBundle;
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// التفسيران المعتمدان في رفيق الدرب.
enum QuranTafsir {
  muyassar,
  ibnKathir;

  String get key => name;

  String get nameAr => switch (this) {
    QuranTafsir.muyassar => 'التفسير الميسر',
    QuranTafsir.ibnKathir => 'تفسير ابن كثير',
  };

  String get nameEn => switch (this) {
    QuranTafsir.muyassar => 'Al-Tafsir Al-Muyassar',
    QuranTafsir.ibnKathir => 'Tafsir Ibn Kathir',
  };

  static QuranTafsir fromKey(String? key) =>
      key == QuranTafsir.ibnKathir.key
      ? QuranTafsir.ibnKathir
      : QuranTafsir.muyassar;
}

/// خدمة التفسير: الميسر من AlQuran Cloud (edition ar.muyassar، مجمع
/// الملك فهد) وابن كثير العربي من Quranpedia API (tafsirs=136)، بدون
/// مفتاح. المصدر والحقوق موثقة في assets/quran/TAFSIR_SOURCE.md.
///
/// التفسيران مدمجان في التطبيق أصلًا (assets/quran/tafsir_muyassar.json
/// وassets/quran/tafsir_ibn_kathir.json) يعملان بدون إنترنت من أول
/// مرة، فلا يحتاج المستخدم تحميل أي منهما. أي آية لا نص لها في
/// الأصل المدمج تُطلب منفردة عند توفر الإنترنت وتُحفظ في كاش.
abstract final class QuranTafsirService {
  static const String _defaultKey = 'quran_tafsir_default';
  static const String _ayahCachePrefix = 'quran_tafsir_ayah_';

  static final Map<QuranTafsir, Map<String, String>> _loaded =
      <QuranTafsir, Map<String, String>>{};

  static Future<QuranTafsir> defaultTafsir() async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    return QuranTafsir.fromKey(prefs.getString(_defaultKey));
  }

  static Future<void> setDefaultTafsir(QuranTafsir tafsir) async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    await prefs.setString(_defaultKey, tafsir.key);
  }

  static Future<File> _fileFor(QuranTafsir tafsir) async {
    final Directory dir = await getApplicationDocumentsDirectory();
    final Directory tafsirDir = Directory('${dir.path}/tafsir');
    if (!await tafsirDir.exists()) {
      await tafsirDir.create(recursive: true);
    }
    return File('${tafsirDir.path}/${tafsir.key}.json');
  }

  /// هل التفسير متاح بدون إنترنت؟ التفسيران مدمجان دائمًا.
  static Future<bool> isDownloaded(QuranTafsir tafsir) async => true;

  static String _assetPath(QuranTafsir tafsir) => switch (tafsir) {
    QuranTafsir.muyassar => 'assets/quran/tafsir_muyassar.json',
    QuranTafsir.ibnKathir => 'assets/quran/tafsir_ibn_kathir.json',
  };

  static Future<Map<String, String>?> _loadDownloaded(
    QuranTafsir tafsir,
  ) async {
    final Map<String, String>? cached = _loaded[tafsir];
    if (cached != null) return cached;
    try {
      final String raw = await rootBundle.loadString(_assetPath(tafsir));
      final Map<String, dynamic> decoded =
          jsonDecode(raw) as Map<String, dynamic>;
      final Map<String, String> map = <String, String>{
        for (final MapEntry<String, dynamic> e in decoded.entries)
          e.key: e.value as String,
      };
      _loaded[tafsir] = map;
      return map;
    } catch (_) {
      // يسقط للملف المحمّل قديمًا على الجهاز إن وُجد.
    }
    final File file = await _fileFor(tafsir);
    if (!await file.exists()) return null;
    try {
      final Map<String, dynamic> raw =
          jsonDecode(await file.readAsString()) as Map<String, dynamic>;
      final Map<String, String> map = <String, String>{
        for (final MapEntry<String, dynamic> e in raw.entries)
          e.key: e.value as String,
      };
      _loaded[tafsir] = map;
      return map;
    } catch (_) {
      return null;
    }
  }

  /// نص تفسير آية: من الملف المحمّل، ثم كاش الآية، ثم الإنترنت.
  static Future<String?> ayahTafsir(
    QuranTafsir tafsir,
    int surah,
    int ayah,
  ) async {
    final String key = '$surah:$ayah';
    final Map<String, String>? downloaded = await _loadDownloaded(tafsir);
    final String? fromFile = downloaded?[key];
    if (fromFile != null && fromFile.isNotEmpty) return fromFile;

    final SharedPreferences prefs = await SharedPreferences.getInstance();
    final String? cached = prefs.getString('$_ayahCachePrefix${tafsir.key}_$key');
    if (cached != null && cached.isNotEmpty) return cached;

    final String? fetched = await _fetchAyah(tafsir, surah, ayah);
    if (fetched != null && fetched.isNotEmpty) {
      await prefs.setString('$_ayahCachePrefix${tafsir.key}_$key', fetched);
    }
    return fetched;
  }

  static Future<String?> _fetchAyah(
    QuranTafsir tafsir,
    int surah,
    int ayah,
  ) async {
    final HttpClient client = HttpClient();
    try {
      if (tafsir == QuranTafsir.muyassar) {
        final Map<String, dynamic>? json = await _getJson(
          client,
          'https://api.alquran.cloud/v1/ayah/$surah:$ayah/ar.muyassar',
        );
        final Object? data = json?['data'];
        if (data is Map) return data['text'] as String?;
        return null;
      }
      final Map<String, dynamic>? json = await _getJson(
        client,
        'https://api.quranpedia.net/v2/ayahs/$surah:$ayah?tafsirs=136',
      );
      return _ibnKathirText(json?['data']);
    } finally {
      client.close(force: true);
    }
  }

  static String? _ibnKathirText(Object? ayahData) {
    if (ayahData is! Map) return null;
    final Object? tafsirs = ayahData['tafsirs'];
    if (tafsirs is! List || tafsirs.isEmpty) return null;
    final Object? first = tafsirs.first;
    if (first is! Map) return null;
    return first['text'] as String?;
  }

  /// التفسيران مدمجان في التطبيق، فلا تحميل مطلوبًا من المستخدم.
  /// تبقى الدالة لتوافق شاشة الاختيار وتُكمل فورًا.
  static Future<bool> downloadAll(
    QuranTafsir tafsir, {
    void Function(double progress)? onProgress,
  }) async {
    onProgress?.call(1);
    return true;
  }

  static Future<Map<String, dynamic>?> _getJson(
    HttpClient client,
    String url,
  ) async {
    try {
      final HttpClientRequest request = await client.getUrl(Uri.parse(url));
      request.headers.set(HttpHeaders.acceptHeader, 'application/json');
      final HttpClientResponse response = await request.close();
      if (response.statusCode != 200) return null;
      final String body = await response.transform(utf8.decoder).join();
      final Object? decoded = jsonDecode(body);
      return decoded is Map<String, dynamic> ? decoded : null;
    } catch (_) {
      return null;
    }
  }
}
