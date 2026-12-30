import 'quran_ayah_map.dart';

/// آية واحدة من المصحف مع موضعها ونصها العثماني كما ورد في المصدر.
class QuranAyah {
  const QuranAyah({required this.location, required this.text});

  final AyahLocation location;
  final String text;

  int get globalIndex => location.globalIndex;

  int get surahNumber => location.surahNumber;

  int get ayahNumber => location.ayahNumber;

  int get page => location.page;

  int get juz => location.juz;

  int get quarter => location.quarter;

  int get hizb => location.hizb;

  int get halfHizb => location.halfHizb;
}

/// قسم متصل من آيات سورة واحدة داخل صفحة واحدة.
class QuranPageSection {
  QuranPageSection({required this.surahNumber, required List<QuranAyah> ayahs})
    : ayahs = List<QuranAyah>.unmodifiable(ayahs) {
    if (this.ayahs.isEmpty) {
      throw ArgumentError.value(
        ayahs,
        'ayahs',
        'A page section must contain at least one ayah',
      );
    }

    final int page = this.ayahs.first.page;
    for (int i = 0; i < this.ayahs.length; i++) {
      final QuranAyah ayah = this.ayahs[i];
      if (ayah.surahNumber != surahNumber) {
        throw ArgumentError.value(
          ayah.surahNumber,
          'ayahs',
          'Every ayah in a section must belong to surah $surahNumber',
        );
      }
      if (ayah.page != page) {
        throw ArgumentError.value(
          ayah.page,
          'ayahs',
          'Every ayah in a section must belong to page $page',
        );
      }
      if (i > 0) {
        final QuranAyah previous = this.ayahs[i - 1];
        if (ayah.globalIndex != previous.globalIndex + 1 ||
            ayah.ayahNumber != previous.ayahNumber + 1) {
          throw ArgumentError.value(
            ayah.globalIndex,
            'ayahs',
            'Ayat in a section must be sequential',
          );
        }
      }
    }
  }

  final int surahNumber;
  final List<QuranAyah> ayahs;

  /// هل يبدأ هذا القسم بأول آية في السورة؟
  bool get startsSurah => ayahs.first.ayahNumber == 1;

  int get page => ayahs.first.page;

  int get firstGlobalIndex => ayahs.first.globalIndex;

  int get lastGlobalIndex => ayahs.last.globalIndex;

  int get ayahCount => ayahs.length;
}

/// محتوى صفحة كاملة من المصحف مع نطاقات وحداتها وبياناتها المكانية.
class QuranPageContent {
  QuranPageContent({
    required this.page,
    required this.juz,
    required this.hizb,
    required this.halfHizb,
    required this.quarter,
    required List<QuranPageSection> sections,
  }) : sections = List<QuranPageSection>.unmodifiable(sections) {
    _validate();
  }

  /// يبني محتوى الصفحة [page] من الخريطة وقائمة نصوص الآيات العثمانية.
  ///
  /// يجب أن تحتوي [uthmaniAyahs] على 6236 نصًا مرتبًا حسب الرقم العام للآية،
  /// كما تُقرأ من `uthmani.txt` دون أي تعديل. لا تضيف هذه الدالة بسملة ولا
  /// تحذف أي جزء من النص.
  factory QuranPageContent.fromMap({
    required QuranAyahMap map,
    required int page,
    required List<String> uthmaniAyahs,
  }) {
    if (uthmaniAyahs.length != map.ayahCount) {
      throw ArgumentError.value(
        uthmaniAyahs.length,
        'uthmaniAyahs',
        'Expected ${map.ayahCount} ayat',
      );
    }

    final int start = map.startOfPage(page);
    final int end = map.endOfPage(page);
    final List<QuranPageSection> sections = <QuranPageSection>[];
    int? currentSurahNumber;
    List<QuranAyah> currentAyahs = <QuranAyah>[];

    for (int globalIndex = start; globalIndex <= end; globalIndex++) {
      final AyahLocation location = map.locate(globalIndex);
      final String text = uthmaniAyahs[globalIndex - 1];
      if (text.trim().isEmpty) {
        throw ArgumentError.value(
          globalIndex,
          'uthmaniAyahs',
          'Ayah text must not be empty',
        );
      }

      if (location.surahNumber != currentSurahNumber) {
        if (currentAyahs.isNotEmpty) {
          sections.add(
            QuranPageSection(
              surahNumber: currentSurahNumber!,
              ayahs: currentAyahs,
            ),
          );
        }
        currentSurahNumber = location.surahNumber;
        currentAyahs = <QuranAyah>[];
      }

      currentAyahs.add(QuranAyah(location: location, text: text));
    }

    if (currentAyahs.isNotEmpty) {
      sections.add(
        QuranPageSection(surahNumber: currentSurahNumber!, ayahs: currentAyahs),
      );
    }

    return QuranPageContent(
      page: page,
      juz: map.juzRangeOfPage(page),
      hizb: map.hizbRangeOfPage(page),
      halfHizb: map.halfHizbRangeOfPage(page),
      quarter: map.quarterRangeOfPage(page),
      sections: sections,
    );
  }

  final int page;
  final QuranUnitRange juz;
  final QuranUnitRange hizb;
  final QuranUnitRange halfHizb;
  final QuranUnitRange quarter;
  final List<QuranPageSection> sections;

  late final List<QuranAyah> ayahs = List<QuranAyah>.unmodifiable(<QuranAyah>[
    for (final QuranPageSection section in sections) ...section.ayahs,
  ]);

  int get ayahCount => ayahs.length;

  int get firstGlobalIndex => sections.first.firstGlobalIndex;

  int get lastGlobalIndex => sections.last.lastGlobalIndex;

  List<int> get surahNumbers => List<int>.unmodifiable(<int>[
    for (final QuranPageSection section in sections) section.surahNumber,
  ]);

  void _validate() {
    if (page < 1) {
      throw RangeError.value(page, 'page', 'Page must be positive');
    }
    if (sections.isEmpty) {
      throw ArgumentError.value(
        sections,
        'sections',
        'Page content must contain at least one section',
      );
    }
    _validateRange(juz, 'juz');
    _validateRange(hizb, 'hizb');
    _validateRange(halfHizb, 'halfHizb');
    _validateRange(quarter, 'quarter');

    int? previousSurahNumber;
    int? previousGlobalIndex;
    for (int i = 0; i < sections.length; i++) {
      final QuranPageSection section = sections[i];
      if (section.page != page) {
        throw ArgumentError.value(
          section.page,
          'sections',
          'Every section must belong to page $page',
        );
      }
      if (previousSurahNumber != null &&
          section.surahNumber <= previousSurahNumber) {
        throw ArgumentError.value(
          section.surahNumber,
          'sections',
          'Section surah numbers must be strictly increasing',
        );
      }
      if (i > 0 && !section.startsSurah) {
        throw ArgumentError.value(
          section.firstGlobalIndex,
          'sections',
          'A new section must start at the first ayah of its surah',
        );
      }
      if (previousGlobalIndex != null &&
          section.firstGlobalIndex != previousGlobalIndex + 1) {
        throw ArgumentError.value(
          section.firstGlobalIndex,
          'sections',
          'Page sections must be contiguous',
        );
      }
      previousSurahNumber = section.surahNumber;
      previousGlobalIndex = section.lastGlobalIndex;
    }

    final QuranAyah first = ayahs.first;
    final QuranAyah last = ayahs.last;
    _validateRangeMatchesFirstLast(juz, first.juz, last.juz, 'juz');
    _validateRangeMatchesFirstLast(hizb, first.hizb, last.hizb, 'hizb');
    _validateRangeMatchesFirstLast(
      halfHizb,
      first.halfHizb,
      last.halfHizb,
      'halfHizb',
    );
    _validateRangeMatchesFirstLast(
      quarter,
      first.quarter,
      last.quarter,
      'quarter',
    );
  }

  static void _validateRange(QuranUnitRange range, String name) {
    if (range.first > range.last) {
      throw ArgumentError.value(
        '${range.first}..${range.last}',
        name,
        'Range start must not exceed range end',
      );
    }
  }

  static void _validateRangeMatchesFirstLast(
    QuranUnitRange range,
    int firstValue,
    int lastValue,
    String name,
  ) {
    if (range.first != firstValue || range.last != lastValue) {
      throw ArgumentError.value(
        '${range.first}..${range.last}',
        name,
        'Range must match the first ($firstValue) and last ($lastValue) ayah',
      );
    }
  }
}
