import 'package:flutter/services.dart';

import '../models/quran_ayah_map.dart';
import '../models/quran_content_models.dart';
import '../models/quran_index.dart';
import 'quran_text_parser.dart';

/// بيانات القرآن المحملة والمتحقق من ترابطها، جاهزة لبناء صفحات المصحف.
class QuranData {
  const QuranData({
    required this.index,
    required this.ayahMap,
    required this.text,
  });

  final QuranIndex index;
  final QuranAyahMap ayahMap;
  final QuranTextParseResult text;

  int get surahCount => ayahMap.surahCount;

  int get pageCount => ayahMap.pageCount;

  int get ayahCount => ayahMap.ayahCount;

  /// يبني محتوى الصفحة [page] من الخريطة والنص العثماني دون تعديل النص.
  QuranPageContent pageContent(int page) {
    return QuranPageContent.fromMap(
      map: ayahMap,
      page: page,
      uthmaniAyahs: text.ayahs,
    );
  }
}

/// مستودع بيانات قارئ القرآن.
///
/// يحمّل ملفات الفهرس وخريطة الآيات والنص العثماني مرة واحدة ويحتفظ بالنتيجة
/// في Cache، ويتحقق من اتساقها قبل السماح ببناء أي صفحة. تعتمد مواضع الآيات
/// والصفحات والأجزاء والأحزاب على خريطة الآيات المعتمدة فقط، ولا تُستخدم قيم
/// `pageJuzs` و`pageHizbs` و`pageSurahs` في الفهرس كمرجع مكاني.
class QuranRepository {
  QuranRepository({
    AssetBundle? bundle,
    QuranTextParser parser = const QuranTextParser(),
  }) : _bundle = bundle,
       _parser = parser;

  static const String indexAssetPath = 'assets/quran/quran_index.json';
  static const String mapAssetPath = 'assets/quran/quran_ayah_map.json';
  static const String textAssetPath = 'assets/quran/uthmani.txt';

  final AssetBundle? _bundle;
  final QuranTextParser _parser;
  final Map<int, QuranPageContent> _pageCache = <int, QuranPageContent>{};
  Future<QuranData>? _dataCache;

  /// يحمّل بيانات القرآن ويتحقق من ترابطها، مع إعادة استخدام نتيجة Cache.
  Future<QuranData> load() {
    final Future<QuranData>? cached = _dataCache;
    if (cached != null) {
      return cached;
    }

    final Future<QuranData> pending = _loadAndCache();
    _dataCache = pending;
    return pending;
  }

  /// يعيد محتوى الصفحة [page] من البيانات المحفوظة في Cache.
  Future<QuranPageContent> pageContent(int page) async {
    final QuranData data = await load();
    final QuranPageContent? cached = _pageCache[page];
    if (cached != null) {
      return cached;
    }

    final QuranPageContent content = data.pageContent(page);
    _pageCache[page] = content;
    return content;
  }

  Future<QuranData> _loadAndCache() async {
    try {
      return await _loadUncached();
    } on Object {
      _dataCache = null;
      rethrow;
    }
  }

  Future<QuranData> _loadUncached() async {
    final String indexSource = await _readAsset(indexAssetPath);
    final String mapSource = await _readAsset(mapAssetPath);
    final String textSource = await _readAsset(textAssetPath);

    final QuranIndex index;
    try {
      index = QuranIndex.fromJson(indexSource);
    } on Object catch (error) {
      throw FormatException('تعذر تحليل فهرس القرآن $indexAssetPath: $error');
    }

    final QuranAyahMap ayahMap;
    try {
      ayahMap = QuranAyahMap.fromJson(mapSource);
    } on Object catch (error) {
      throw FormatException('تعذر تحليل خريطة الآيات $mapAssetPath: $error');
    }

    final QuranTextParseResult text;
    try {
      text = _parser.parse(textSource);
    } on Object catch (error) {
      throw FormatException(
        'تعذر تحليل نص القرآن العثماني $textAssetPath: $error',
      );
    }

    _validateCrossReferences(index: index, ayahMap: ayahMap, text: text);
    return QuranData(index: index, ayahMap: ayahMap, text: text);
  }

  Future<String> _readAsset(String path) async {
    try {
      return await (_bundle ?? rootBundle).loadString(path);
    } on Object catch (error) {
      throw FormatException('تعذر تحميل أصل القرآن $path: $error');
    }
  }

  void _validateCrossReferences({
    required QuranIndex index,
    required QuranAyahMap ayahMap,
    required QuranTextParseResult text,
  }) {
    if (index.surahs.length != ayahMap.surahCount) {
      throw FormatException(
        'تعارض بيانات القرآن: فهرس القرآن $indexAssetPath يحتوي على '
        '${index.surahs.length} سورة، بينما خريطة الآيات $mapAssetPath '
        'تتطلب ${ayahMap.surahCount} سورة.',
      );
    }

    if (index.juzStartPages.length != ayahMap.juzCount) {
      throw FormatException(
        'تعارض بيانات القرآن: فهرس القرآن $indexAssetPath يحتوي على '
        '${index.juzStartPages.length} جزءًا، بينما خريطة الآيات '
        '$mapAssetPath تتطلب ${ayahMap.juzCount} جزءًا.',
      );
    }

    final Map<String, List<int>> pageLists = <String, List<int>>{
      'pageSurahs': index.pageSurahs,
      'pageJuzs': index.pageJuzs,
      'pageHizbs': index.pageHizbs,
    };
    for (final MapEntry<String, List<int>> entry in pageLists.entries) {
      if (entry.value.length != ayahMap.pageCount) {
        throw FormatException(
          'تعارض بيانات القرآن: طول ${entry.key} في فهرس القرآن '
          '$indexAssetPath هو ${entry.value.length}، بينما خريطة الآيات '
          '$mapAssetPath تتطلب ${ayahMap.pageCount} صفحة.',
        );
      }
    }

    if (text.ayahs.length != ayahMap.ayahCount) {
      throw FormatException(
        'تعارض بيانات القرآن: عدد آيات النص العثماني $textAssetPath هو '
        '${text.ayahs.length}، بينما خريطة الآيات $mapAssetPath تتطلب '
        '${ayahMap.ayahCount} آية.',
      );
    }

    for (int i = 0; i < ayahMap.surahs.length; i++) {
      final QuranSurahBoundary boundary = ayahMap.surahs[i];
      final SurahInfo surah = index.surahs[i];

      if (surah.number != boundary.number) {
        throw FormatException(
          'تعارض بيانات القرآن: السورة ${boundary.number} في فهرس القرآن '
          '$indexAssetPath تحمل الرقم ${surah.number} بدل ${boundary.number}، '
          'بينما خريطة الآيات $mapAssetPath تسجل ${boundary.number}.',
        );
      }

      if (surah.ayahCount != boundary.ayahCount) {
        throw FormatException(
          'تعارض بيانات القرآن: عدد آيات السورة ${boundary.number} في '
          'فهرس القرآن $indexAssetPath هو ${surah.ayahCount}، بينما خريطة '
          'الآيات $mapAssetPath تسجل ${boundary.ayahCount}.',
        );
      }

      final int mapStartPage = ayahMap.pageOfSurah(boundary.number);
      if (surah.startPage != mapStartPage) {
        throw FormatException(
          'تعارض بيانات القرآن: صفحة بداية السورة ${boundary.number} في '
          'فهرس القرآن $indexAssetPath هي ${surah.startPage}، بينما خريطة '
          'الآيات $mapAssetPath تحسبها $mapStartPage.',
        );
      }
    }

    for (int i = 0; i < ayahMap.juzCount; i++) {
      final int expectedStartPage = ayahMap.pageOfGlobalIndex(
        ayahMap.juzStartGlobalIndex[i],
      );
      final int actualStartPage = index.juzStartPages[i];
      if (actualStartPage != expectedStartPage) {
        throw FormatException(
          'تعارض بيانات القرآن: صفحة بداية الجزء ${i + 1} في فهرس القرآن '
          '$indexAssetPath هي $actualStartPage، بينما خريطة الآيات '
          '$mapAssetPath تحسبها $expectedStartPage.',
        );
      }
    }
  }
}
