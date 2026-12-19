import 'dart:convert';

import 'package:flutter/services.dart';

/// بيانات فهرس سورة واحدة (بيانات وصفية فقط، وليست نصًا قرآنيًا).
class SurahInfo {
  const SurahInfo({
    required this.number,
    required this.nameAr,
    required this.nameEn,
    required this.isMeccan,
    required this.ayahCount,
    required this.startPage,
  });

  final int number;
  final String nameAr;
  final String nameEn;
  final bool isMeccan;
  final int ayahCount;

  /// صفحة بداية السورة في مصحف المدينة (604 صفحات).
  final int startPage;

  factory SurahInfo.fromMap(Map<String, dynamic> map) {
    return SurahInfo(
      number: map['number'] as int,
      nameAr: map['nameAr'] as String,
      nameEn: map['nameEn'] as String,
      isMeccan: map['isMeccan'] as bool,
      ayahCount: map['ayahCount'] as int,
      startPage: map['startPage'] as int,
    );
  }
}

/// اختيار صفحة من فهرس القرآن، مع رقم السورة إن اختيرت سورة بعينها.
///
/// الصفحة قد تكون بداية أكثر من سورة (مثل الصفحة 604: الإخلاص والفلق والناس)،
/// لذلك يحمل الاختيار رقم السورة المختارة لعرض اسمها في القارئ بدل الاكتفاء
/// بالسورة الأولى في الصفحة.
class QuranPageSelection {
  const QuranPageSelection({required this.page, this.surahNumber});

  final int page;
  final int? surahNumber;
}

/// فهرس القرآن: السور والأجزاء وربط الصفحات بالسورة والجزء والحزب.
///
/// لا يحتوي هذا الفهرس على نص قرآني؛ النص يحتاج مصدرًا موثقًا وترخيصًا واضحًا
/// ولم يُضمَّن في هذه المرحلة.
class QuranIndex {
  const QuranIndex({
    required this.surahs,
    required this.juzStartPages,
    required this.pageSurahs,
    required this.pageJuzs,
    required this.pageHizbs,
  });

  static const int pageCount = 604;
  static const String assetPath = 'assets/quran/quran_index.json';

  final List<SurahInfo> surahs;
  final List<int> juzStartPages;

  /// السورة المعروضة افتراضيًا لكل صفحة (604 عناصر).
  ///
  /// إذا كانت الصفحة بداية أكثر من سورة فالقيمة هنا للسورة الأولى فقط؛
  /// استخدم [surahsStartingOnPage] للحصول على كل السور التي تبدأ في الصفحة.
  final List<int> pageSurahs;

  /// رقم الجزء لكل صفحة (604 عناصر).
  final List<int> pageJuzs;

  /// رقم الحزب لكل صفحة (604 عناصر).
  final List<int> pageHizbs;

  static Future<QuranIndex> load() async {
    final String raw = await rootBundle.loadString(assetPath);
    return QuranIndex.fromJson(raw);
  }

  factory QuranIndex.fromJson(String source) {
    final Map<String, dynamic> map = jsonDecode(source) as Map<String, dynamic>;

    final List<SurahInfo> surahs = <SurahInfo>[
      for (final dynamic item in map['surahs'] as List<dynamic>)
        SurahInfo.fromMap(item as Map<String, dynamic>),
    ];

    final List<int> juzStartPages = <int>[
      for (final dynamic item in map['juzs'] as List<dynamic>)
        (item as Map<String, dynamic>)['startPage'] as int,
    ];

    List<int> readIntList(String key) {
      return <int>[
        for (final dynamic value in map[key] as List<dynamic>) value as int,
      ];
    }

    return QuranIndex(
      surahs: surahs,
      juzStartPages: juzStartPages,
      pageSurahs: readIntList('pageSurahs'),
      pageJuzs: readIntList('pageJuzs'),
      pageHizbs: readIntList('pageHizbs'),
    );
  }

  SurahInfo surahByNumber(int number) {
    final int safeNumber = number < 1 ? 1 : (number > surahs.length ? surahs.length : number);
    return surahs[safeNumber - 1];
  }

  static int _pageIndex(int page) {
    final int safePage = page < 1 ? 1 : (page > pageCount ? pageCount : page);
    return safePage - 1;
  }

  /// السورة المعروضة افتراضيًا للصفحة.
  ///
  /// هذه هي السورة الأولى عند وجود أكثر من سورة تبدأ في الصفحة نفسها. لعرض
  /// سورة مختارة تحديدًا من صفحة مشتركة استخدم [surahsStartingOnPage] ثم رقمها.
  SurahInfo surahForPage(int page) {
    return surahByNumber(pageSurahs[_pageIndex(page)]);
  }

  /// كل السور التي تبدأ في [page] بالترتيب، وليست السورة الأولى فقط.
  List<SurahInfo> surahsStartingOnPage(int page) {
    final int safePage = _pageIndex(page) + 1;
    return <SurahInfo>[
      for (final SurahInfo surah in surahs)
        if (surah.startPage == safePage) surah,
    ];
  }

  int juzForPage(int page) => pageJuzs[_pageIndex(page)];

  int hizbForPage(int page) => pageHizbs[_pageIndex(page)];

  int pageForSurah(int number) => surahByNumber(number).startPage;

  int pageForJuz(int number) {
    final int safeNumber = number < 1 ? 1 : (number > juzStartPages.length ? juzStartPages.length : number);
    return juzStartPages[safeNumber - 1];
  }

  List<SurahInfo> search(String query) {
    final String q = query.trim().toLowerCase();
    if (q.isEmpty) {
      return surahs;
    }
    return <SurahInfo>[
      for (final SurahInfo surah in surahs)
        if (surah.nameAr.toLowerCase().contains(q) ||
            surah.nameEn.toLowerCase().contains(q) ||
            surah.number.toString() == q)
          surah,
    ];
  }
}
