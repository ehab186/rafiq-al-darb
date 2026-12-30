import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart' show rootBundle;
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// لغات ترجمة معاني القرآن الكريم في رفيق الدرب، وفي أولها العربية
/// النص الأصلي، وتشمل كل لغات شاشة التثبيت الأولى.
enum QuranTranslation {
  arabic,
  english,
  french,
  urdu,
  indonesian,
  turkish,
  russian;

  String get key => name;

  /// معرّف الطبعة في AlQuran Cloud. العربية نص أصلي مدمج
  /// (uthmani.txt) لا تُجلب من الإنترنت أبدًا.
  String get edition => switch (this) {
    QuranTranslation.arabic => 'quran-uthmani',
    QuranTranslation.english => 'en.sahih',
    QuranTranslation.french => 'fr.hamidullah',
    QuranTranslation.urdu => 'ur.jalandhry',
    QuranTranslation.indonesian => 'id.indonesian',
    QuranTranslation.turkish => 'tr.ates',
    QuranTranslation.russian => 'ru.kuliev',
  };

  String get nameAr => switch (this) {
    QuranTranslation.arabic => 'العربية (النص الأصلي)',
    QuranTranslation.english => 'الإنجليزية (صحيح إنترناشونال)',
    QuranTranslation.french => 'الفرنسية (حميد الله)',
    QuranTranslation.urdu => 'الأردية (جالندهري)',
    QuranTranslation.indonesian => 'الإندونيسية (وزارة الشؤون الإسلامية)',
    QuranTranslation.turkish => 'التركية (سليمان أتيش)',
    QuranTranslation.russian => 'الروسية (كولييف)',
  };

  /// الاسم بلغة الترجمة نفسها كما في صورة المستخدم.
  String get nameNative => switch (this) {
    QuranTranslation.arabic => 'Arabic (Original text)',
    QuranTranslation.english => 'English (Saheeh Int.)',
    QuranTranslation.french => 'French (Hamidullah)',
    QuranTranslation.urdu => 'Urdu (Jalandhry)',
    QuranTranslation.indonesian => 'Indonesian (Bahasa)',
    QuranTranslation.turkish => 'Turkish (Ates)',
    QuranTranslation.russian => 'Russian (Kuliev)',
  };

  bool get isRtl =>
      this == QuranTranslation.arabic || this == QuranTranslation.urdu;

  /// أصل الترجمة المدمج في التطبيق نفسه (6236 آية).
  String get assetPath => 'assets/quran/translation_$key.json';

  static QuranTranslation fromKey(String? key) => QuranTranslation.values
      .firstWhere(
        (QuranTranslation t) => t.key == key,
        orElse: () => QuranTranslation.english,
      );
}

/// خدمة الترجمة: طبعات AlQuran Cloud بدون مفتاح، والمصدر والحقوق
/// موثقة في assets/quran/TRANSLATION_SOURCE.md. الترجمات الست
/// والعربية النص الأصلي مدمجة في التطبيق نفسه (6236 آية لكل
/// واحدة) فتعمل بدون إنترنت من أول مرة ولا يحتاج المستخدم تحميلها.
abstract final class QuranTranslationService {
  static const String _defaultKey = 'quran_translation_default';
  static const String _ayahCachePrefix = 'quran_translation_ayah_';

  static final Map<QuranTranslation, Map<String, String>> _loaded =
      <QuranTranslation, Map<String, String>>{};

  static Future<QuranTranslation> defaultTranslation() async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    return QuranTranslation.fromKey(prefs.getString(_defaultKey));
  }

  static Future<void> setDefaultTranslation(
    QuranTranslation translation,
  ) async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    await prefs.setString(_defaultKey, translation.key);
  }

  static Future<File> _fileFor(QuranTranslation translation) async {
    final Directory dir = await getApplicationDocumentsDirectory();
    final Directory translationDir = Directory('${dir.path}/translation');
    if (!await translationDir.exists()) {
      await translationDir.create(recursive: true);
    }
    return File('${translationDir.path}/${translation.key}.json');
  }

  /// الترجمات والعربية النص الأصلي مدمجة في التطبيق نفسه، فهي متاحة دائمًا
  /// بدون إنترنت ولا يحتاج المستخدم تحميلها.
  static Future<bool> isDownloaded(QuranTranslation translation) async =>
      true;

  /// العربية النص الأصلي: من uthmani.txt المعتمد حرفيًا كما هو،
  /// مربوطًا بخريطة الآيات، بدون أي تعديل على النص.
  static Future<Map<String, String>?> _loadArabicOriginal() async {
    final Map<String, String>? cached =
        _loaded[QuranTranslation.arabic];
    if (cached != null) return cached;
    try {
      final String raw = await rootBundle.loadString(
        'assets/quran/uthmani.txt',
      );
      final List<String> lines = raw
          .split('\n')
          .map((String line) => line.trimRight())
          .where((String line) => line.isNotEmpty)
          .toList();
      if (lines.length != 6236) return null;
      final String mapRaw = await rootBundle.loadString(
        'assets/quran/quran_ayah_map.json',
      );
      final Map<String, dynamic> mapJson =
          jsonDecode(mapRaw) as Map<String, dynamic>;
      final List<dynamic> surahs = mapJson['surahs'] as List<dynamic>;
      final Map<String, String> map = <String, String>{};
      for (final dynamic entry in surahs) {
        final Map<String, dynamic> surah =
            entry as Map<String, dynamic>;
        final int number = (surah['number'] as num).toInt();
        final int count = (surah['ayahCount'] as num).toInt();
        final int start = (surah['startGlobalIndex'] as num).toInt();
        for (int ayah = 1; ayah <= count; ayah++) {
          map['$number:$ayah'] = lines[start + ayah - 2];
        }
      }
      if (map.length != 6236) return null;
      _loaded[QuranTranslation.arabic] = map;
      return map;
    } catch (_) {
      return null;
    }
  }

  static Future<Map<String, String>?> _loadDownloaded(
    QuranTranslation translation,
  ) async {
    if (translation == QuranTranslation.arabic) {
      return _loadArabicOriginal();
    }
    final Map<String, String>? cached = _loaded[translation];
    if (cached != null) return cached;
    // المدمج في التطبيق أولًا، بدون إنترنت.
    try {
      final String bundled = await rootBundle.loadString(
        translation.assetPath,
      );
      final Map<String, dynamic> raw =
          jsonDecode(bundled) as Map<String, dynamic>;
      final Map<String, String> map = <String, String>{
        for (final MapEntry<String, dynamic> e in raw.entries)
          e.key: e.value as String,
      };
      if (map.length >= 6000) {
        _loaded[translation] = map;
        return map;
      }
    } catch (_) {
      // يقع للملف المحمّل قديمًا إن وجد.
    }
    final File file = await _fileFor(translation);
    if (!await file.exists()) return null;
    try {
      final Map<String, dynamic> raw =
          jsonDecode(await file.readAsString()) as Map<String, dynamic>;
      final Map<String, String> map = <String, String>{
        for (final MapEntry<String, dynamic> e in raw.entries)
          e.key: e.value as String,
      };
      _loaded[translation] = map;
      return map;
    } catch (_) {
      return null;
    }
  }

  /// نص ترجمة آية: من الملف المحمّل، ثم كاش الآية، ثم الإنترنت.
  static Future<String?> ayahTranslation(
    QuranTranslation translation,
    int surah,
    int ayah,
  ) async {
    final String key = '$surah:$ayah';
    final Map<String, String>? downloaded = await _loadDownloaded(translation);
    final String? fromFile = downloaded?[key];
    if (fromFile != null && fromFile.isNotEmpty) return fromFile;

    final SharedPreferences prefs = await SharedPreferences.getInstance();
    final String? cached = prefs.getString(
      '$_ayahCachePrefix${translation.key}_$key',
    );
    if (cached != null && cached.isNotEmpty) return cached;

    final String? fetched = await _fetchAyah(translation, surah, ayah);
    if (fetched != null && fetched.isNotEmpty) {
      await prefs.setString(
        '$_ayahCachePrefix${translation.key}_$key',
        fetched,
      );
    }
    return fetched;
  }

  static Future<String?> _fetchAyah(
    QuranTranslation translation,
    int surah,
    int ayah,
  ) async {
    final HttpClient client = HttpClient();
    try {
      final Map<String, dynamic>? json = await _getJson(
        client,
        'https://api.alquran.cloud/v1/ayah/$surah:$ayah/${translation.edition}',
      );
      final Object? data = json?['data'];
      if (data is Map) return data['text'] as String?;
      return null;
    } finally {
      client.close(force: true);
    }
  }

  /// تحميل الترجمة كاملة مرة واحدة وحفظها محليًا لتعمل بدون إنترنت.
  /// [onProgress] تستقبل نسبة 0..1.
  static Future<bool> downloadAll(
    QuranTranslation translation, {
    void Function(double progress)? onProgress,
  }) async {
    if (translation == QuranTranslation.arabic) {
      onProgress?.call(1);
      return true;
    }
    final HttpClient client = HttpClient();
    try {
      onProgress?.call(0.05);
      final Map<String, dynamic>? json = await _getJson(
        client,
        'https://api.alquran.cloud/v1/quran/${translation.edition}',
      );
      final Object? data = json?['data'];
      if (data is! Map) return false;
      final Object? surahs = data['surahs'];
      if (surahs is! List) return false;
      final Map<String, String> map = <String, String>{};
      for (final Object? surah in surahs) {
        if (surah is! Map) continue;
        final int surahNumber = (surah['number'] as num).toInt();
        final Object? ayahs = surah['ayahs'];
        if (ayahs is! List) continue;
        for (final Object? ayah in ayahs) {
          if (ayah is! Map) continue;
          final int ayahNumber = (ayah['numberInSurah'] as num).toInt();
          final String? text = ayah['text'] as String?;
          if (text != null && text.isNotEmpty) {
            map['$surahNumber:$ayahNumber'] = text;
          }
        }
        onProgress?.call(0.05 + 0.85 * surahNumber / 114);
      }
      if (map.length < 6000) return false;
      final File file = await _fileFor(translation);
      await file.writeAsString(jsonEncode(map));
      _loaded[translation] = map;
      onProgress?.call(1);
      return true;
    } catch (_) {
      return false;
    } finally {
      client.close(force: true);
    }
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
