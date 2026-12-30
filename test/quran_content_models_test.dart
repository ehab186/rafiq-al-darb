import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:rafiq_al_darb/models/quran_ayah_map.dart';
import 'package:rafiq_al_darb/models/quran_content_models.dart';
import 'package:rafiq_al_darb/services/quran_text_parser.dart';

QuranPageContent _buildPage(
  QuranAyahMap map,
  List<String> uthmaniAyahs,
  int page,
) {
  return QuranPageContent.fromMap(
    map: map,
    page: page,
    uthmaniAyahs: uthmaniAyahs,
  );
}

void _expectSection(
  QuranPageSection section, {
  required int surahNumber,
  required int firstAyah,
  required int lastAyah,
}) {
  expect(section.surahNumber, surahNumber);
  expect(section.ayahs.first.surahNumber, surahNumber);
  expect(section.ayahs.first.ayahNumber, firstAyah);
  expect(section.ayahs.last.surahNumber, surahNumber);
  expect(section.ayahs.last.ayahNumber, lastAyah);
  expect(section.ayahs.length, lastAyah - firstAyah + 1);
  expect(section.startsSurah, firstAyah == 1);
  for (int i = 1; i < section.ayahs.length; i++) {
    expect(section.ayahs[i].globalIndex, section.ayahs[i - 1].globalIndex + 1);
    expect(section.ayahs[i].ayahNumber, section.ayahs[i - 1].ayahNumber + 1);
  }
}

void _expectRange(QuranUnitRange actual, int first, int last) {
  expect(actual.first, first);
  expect(actual.last, last);
  expect(actual.isSingle, first == last);
  expect(actual.count, last - first + 1);
}

void main() {
  late QuranAyahMap map;
  late QuranTextParseResult parsedText;
  late List<String> ayahs;

  setUpAll(() {
    map = QuranAyahMap.fromJson(
      File('assets/quran/quran_ayah_map.json').readAsStringSync(),
    );
    parsedText = const QuranTextParser().parse(
      File('assets/quran/uthmani.txt').readAsStringSync(),
    );
    ayahs = parsedText.ayahs;
  });

  group('QuranPageContent', () {
    test('builds all 604 pages with every ayah exactly once and verbatim', () {
      final Set<int> seenGlobalIndexes = <int>{};
      int totalAyat = 0;

      for (int page = 1; page <= 604; page++) {
        final QuranPageContent content = _buildPage(map, ayahs, page);
        final int expectedStart = map.startOfPage(page);
        final int expectedEnd = map.endOfPage(page);

        expect(content.page, page);
        expect(content.firstGlobalIndex, expectedStart);
        expect(content.lastGlobalIndex, expectedEnd);
        expect(content.ayahCount, expectedEnd - expectedStart + 1);
        expect(content.ayahs.first.globalIndex, expectedStart);
        expect(content.ayahs.last.globalIndex, expectedEnd);
        expect(content.sections, isNotEmpty);

        _expectRange(
          content.juz,
          map.locate(expectedStart).juz,
          map.locate(expectedEnd).juz,
        );
        _expectRange(
          content.hizb,
          map.locate(expectedStart).hizb,
          map.locate(expectedEnd).hizb,
        );
        _expectRange(
          content.halfHizb,
          map.locate(expectedStart).halfHizb,
          map.locate(expectedEnd).halfHizb,
        );
        _expectRange(
          content.quarter,
          map.locate(expectedStart).quarter,
          map.locate(expectedEnd).quarter,
        );

        for (int i = 0; i < content.sections.length; i++) {
          final QuranPageSection section = content.sections[i];
          expect(section.page, page);
          if (i == 0) {
            expect(section.firstGlobalIndex, expectedStart);
          } else {
            expect(section.startsSurah, isTrue);
            expect(
              section.firstGlobalIndex,
              content.sections[i - 1].lastGlobalIndex + 1,
            );
          }
          for (final QuranAyah ayah in section.ayahs) {
            expect(ayah.page, page);
            expect(ayah.surahNumber, section.surahNumber);
            expect(ayah.text, parsedText.ayahText(ayah.globalIndex));
            expect(seenGlobalIndexes.add(ayah.globalIndex), isTrue);
            totalAyat++;
          }
        }
        expect(content.sections.last.lastGlobalIndex, expectedEnd);
      }

      expect(totalAyat, 6236);
      expect(seenGlobalIndexes.length, 6236);
    });

    test('builds first and second pages with exact text and metadata', () {
      final QuranPageContent page1 = _buildPage(map, ayahs, 1);
      expect(page1.sections.length, 1);
      expect(page1.ayahCount, 7);
      expect(page1.surahNumbers, <int>[1]);
      _expectSection(
        page1.sections.single,
        surahNumber: 1,
        firstAyah: 1,
        lastAyah: 7,
      );
      expect(page1.ayahs.first.globalIndex, 1);
      expect(page1.ayahs.first.ayahNumber, 1);
      expect(page1.ayahs.first.text, 'بِسْمِ ٱللَّهِ ٱلرَّحْمَٰنِ ٱلرَّحِيمِ');
      expect(page1.ayahs[1].ayahNumber, 2);
      expect(page1.ayahs.last.ayahNumber, 7);
      _expectRange(page1.juz, 1, 1);
      _expectRange(page1.hizb, 1, 1);
      _expectRange(page1.halfHizb, 1, 1);
      _expectRange(page1.quarter, 1, 1);

      final QuranPageContent page2 = _buildPage(map, ayahs, 2);
      expect(page2.sections.length, 1);
      expect(page2.ayahCount, 5);
      expect(page2.surahNumbers, <int>[2]);
      _expectSection(
        page2.sections.single,
        surahNumber: 2,
        firstAyah: 1,
        lastAyah: 5,
      );
      expect(page2.ayahs.first.globalIndex, 8);
      _expectRange(page2.juz, 1, 1);
      _expectRange(page2.quarter, 1, 1);
    });

    test('builds the mixed juz pages 62, 121, 201 and 502 correctly', () {
      final QuranPageContent page62 = _buildPage(map, ayahs, 62);
      expect(page62.surahNumbers, <int>[3]);
      _expectSection(
        page62.sections.single,
        surahNumber: 3,
        firstAyah: 92,
        lastAyah: 100,
      );
      _expectRange(page62.juz, 3, 4);
      _expectRange(page62.hizb, 6, 7);
      _expectRange(page62.halfHizb, 12, 13);
      _expectRange(page62.quarter, 24, 25);

      final QuranPageContent page121 = _buildPage(map, ayahs, 121);
      expect(page121.surahNumbers, <int>[5]);
      _expectSection(
        page121.sections.single,
        surahNumber: 5,
        firstAyah: 77,
        lastAyah: 82,
      );
      _expectRange(page121.juz, 6, 7);
      _expectRange(page121.hizb, 12, 13);
      _expectRange(page121.halfHizb, 24, 25);
      _expectRange(page121.quarter, 48, 49);

      final QuranPageContent page201 = _buildPage(map, ayahs, 201);
      expect(page201.surahNumbers, <int>[9]);
      _expectSection(
        page201.sections.single,
        surahNumber: 9,
        firstAyah: 87,
        lastAyah: 93,
      );
      _expectRange(page201.juz, 10, 11);
      _expectRange(page201.hizb, 20, 21);
      _expectRange(page201.halfHizb, 40, 41);
      _expectRange(page201.quarter, 80, 81);

      final QuranPageContent page502 = _buildPage(map, ayahs, 502);
      expect(page502.surahNumbers, <int>[45, 46]);
      expect(page502.sections.length, 2);
      _expectSection(
        page502.sections[0],
        surahNumber: 45,
        firstAyah: 33,
        lastAyah: 37,
      );
      _expectSection(
        page502.sections[1],
        surahNumber: 46,
        firstAyah: 1,
        lastAyah: 5,
      );
      expect(page502.sections[0].startsSurah, isFalse);
      expect(page502.sections[1].startsSurah, isTrue);
      expect(page502.ayahCount, 10);
      _expectRange(page502.juz, 25, 26);
      _expectRange(page502.hizb, 50, 51);
      _expectRange(page502.halfHizb, 100, 101);
      _expectRange(page502.quarter, 200, 201);
    });

    test('builds pages 587, 588 and 591 with the correct boundaries', () {
      final QuranPageContent page587 = _buildPage(map, ayahs, 587);
      expect(page587.surahNumbers, <int>[82, 83]);
      expect(page587.sections.length, 2);
      _expectSection(
        page587.sections[0],
        surahNumber: 82,
        firstAyah: 1,
        lastAyah: 19,
      );
      _expectSection(
        page587.sections[1],
        surahNumber: 83,
        firstAyah: 1,
        lastAyah: 6,
      );
      expect(page587.sections[0].startsSurah, isTrue);
      expect(page587.sections[1].startsSurah, isTrue);
      _expectRange(page587.juz, 30, 30);

      final QuranPageContent page588 = _buildPage(map, ayahs, 588);
      expect(page588.surahNumbers, <int>[83]);
      expect(page588.sections.length, 1);
      _expectSection(
        page588.sections.single,
        surahNumber: 83,
        firstAyah: 7,
        lastAyah: 34,
      );
      expect(page588.sections.single.startsSurah, isFalse);
      expect(page588.firstGlobalIndex, 5855);
      expect(page588.lastGlobalIndex, 5882);
      expect(page588.ayahCount, 28);
      _expectRange(page588.juz, 30, 30);
      _expectRange(page588.hizb, 59, 59);
      _expectRange(page588.halfHizb, 118, 118);
      _expectRange(page588.quarter, 235, 235);

      final QuranPageContent page591 = _buildPage(map, ayahs, 591);
      expect(page591.surahNumbers, <int>[86, 87]);
      expect(page591.sections.length, 2);
      _expectSection(
        page591.sections[0],
        surahNumber: 86,
        firstAyah: 1,
        lastAyah: 17,
      );
      _expectSection(
        page591.sections[1],
        surahNumber: 87,
        firstAyah: 1,
        lastAyah: 15,
      );
      expect(page591.sections[0].startsSurah, isTrue);
      expect(page591.sections[1].startsSurah, isTrue);
      _expectRange(page591.juz, 30, 30);
      _expectRange(page591.hizb, 59, 60);
      _expectRange(page591.halfHizb, 118, 119);
      _expectRange(page591.quarter, 236, 237);
    });

    test('builds page 604 as three surah sections and 15 ayat', () {
      final QuranPageContent page604 = _buildPage(map, ayahs, 604);
      expect(page604.page, 604);
      expect(page604.ayahCount, 15);
      expect(page604.sections.length, 3);
      expect(page604.surahNumbers, <int>[112, 113, 114]);

      _expectSection(
        page604.sections[0],
        surahNumber: 112,
        firstAyah: 1,
        lastAyah: 4,
      );
      _expectSection(
        page604.sections[1],
        surahNumber: 113,
        firstAyah: 1,
        lastAyah: 5,
      );
      _expectSection(
        page604.sections[2],
        surahNumber: 114,
        firstAyah: 1,
        lastAyah: 6,
      );
      for (final QuranPageSection section in page604.sections) {
        expect(section.startsSurah, isTrue);
        expect(section.page, 604);
      }

      expect(
        page604.sections[0].ayahs.first.text,
        'بِسْمِ ٱللَّهِ ٱلرَّحْمَٰنِ ٱلرَّحِيمِ قُلْ هُوَ ٱللَّهُ أَحَدٌ',
      );
      expect(
        page604.sections[1].ayahs.first.text,
        'بِسْمِ ٱللَّهِ ٱلرَّحْمَٰنِ ٱلرَّحِيمِ قُلْ أَعُوذُ بِرَبِّ ٱلْفَلَقِ',
      );
      expect(
        page604.sections[2].ayahs.first.text,
        'بِسْمِ ٱللَّهِ ٱلرَّحْمَٰنِ ٱلرَّحِيمِ قُلْ أَعُوذُ بِرَبِّ ٱلنَّاسِ',
      );
      expect(page604.ayahs.last.text, 'مِنَ ٱلْجِنَّةِ وَٱلنَّاسِ');
      _expectRange(page604.juz, 30, 30);
      _expectRange(page604.hizb, 60, 60);
      _expectRange(page604.halfHizb, 120, 120);
      _expectRange(page604.quarter, 240, 240);
    });

    test('preserves the basmala special cases without editing any text', () {
      expect(
        parsedText.ayahText(map.startOfSurah(1)),
        'بِسْمِ ٱللَّهِ ٱلرَّحْمَٰنِ ٱلرَّحِيمِ',
      );

      final String surah9First = parsedText.ayahText(map.startOfSurah(9));
      expect(
        surah9First,
        'بَرَآءَةٌ مِّنَ ٱللَّهِ وَرَسُولِهِۦٓ إِلَى ٱلَّذِينَ عَٰهَدتُّم مِّنَ ٱلْمُشْرِكِينَ',
      );
      expect(surah9First.startsWith('بِسْمِ'), isFalse);

      final String surah95First = parsedText.ayahText(map.startOfSurah(95));
      final String surah97First = parsedText.ayahText(map.startOfSurah(97));
      expect(
        surah95First,
        'بِّسْمِ ٱللَّهِ ٱلرَّحْمَٰنِ ٱلرَّحِيمِ وَٱلتِّينِ وَٱلزَّيْتُونِ',
      );
      expect(
        surah97First,
        'بِّسْمِ ٱللَّهِ ٱلرَّحْمَٰنِ ٱلرَّحِيمِ إِنَّآ أَنزَلْنَٰهُ فِى لَيْلَةِ ٱلْقَدْرِ',
      );
      expect(surah95First.startsWith('بِّسْمِ'), isTrue);
      expect(surah97First.startsWith('بِّسْمِ'), isTrue);
      expect(surah95First.startsWith('بِسْمِ'), isFalse);
      expect(surah97First.startsWith('بِسْمِ'), isFalse);

      expect(
        parsedText.ayahText(map.startOfSurah(112)),
        'بِسْمِ ٱللَّهِ ٱلرَّحْمَٰنِ ٱلرَّحِيمِ قُلْ هُوَ ٱللَّهُ أَحَدٌ',
      );
      expect(
        parsedText.ayahText(map.startOfSurah(113)),
        'بِسْمِ ٱللَّهِ ٱلرَّحْمَٰنِ ٱلرَّحِيمِ قُلْ أَعُوذُ بِرَبِّ ٱلْفَلَقِ',
      );
      expect(
        parsedText.ayahText(map.startOfSurah(114)),
        'بِسْمِ ٱللَّهِ ٱلرَّحْمَٰنِ ٱلرَّحِيمِ قُلْ أَعُوذُ بِرَبِّ ٱلنَّاسِ',
      );
    });

    test('rejects invalid source lists, pages and empty ayah text', () {
      expect(
        () => QuranPageContent.fromMap(
          map: map,
          page: 1,
          uthmaniAyahs: ayahs.sublist(0, 6235),
        ),
        throwsArgumentError,
      );
      expect(() => _buildPage(map, ayahs, 0), throwsRangeError);
      expect(() => _buildPage(map, ayahs, 605), throwsRangeError);

      final List<String> emptyFirstAyah = List<String>.of(ayahs);
      emptyFirstAyah[0] = '';
      expect(() => _buildPage(map, emptyFirstAyah, 1), throwsArgumentError);

      final List<String> whitespaceAyah = List<String>.of(ayahs);
      whitespaceAyah[6] = '   ';
      expect(() => _buildPage(map, whitespaceAyah, 1), throwsArgumentError);
    });

    test('rejects invalid sections and mismatched page ranges', () {
      final QuranPageContent page1 = _buildPage(map, ayahs, 1);
      final QuranPageContent page2 = _buildPage(map, ayahs, 2);
      final List<QuranAyah> page1Ayahs = page1.sections.single.ayahs;
      final QuranAyah surah2FirstAyah = page2.sections.single.ayahs.first;

      expect(
        () => QuranPageSection(surahNumber: 1, ayahs: <QuranAyah>[]),
        throwsArgumentError,
      );
      expect(
        () => QuranPageSection(
          surahNumber: 1,
          ayahs: <QuranAyah>[page1Ayahs.first, surah2FirstAyah],
        ),
        throwsArgumentError,
      );
      expect(
        () => QuranPageSection(
          surahNumber: 1,
          ayahs: <QuranAyah>[page1Ayahs[1], page1Ayahs[0]],
        ),
        throwsArgumentError,
      );
      expect(
        () => QuranPageContent(
          page: 1,
          juz: const QuranUnitRange(first: 2, last: 2),
          hizb: page1.hizb,
          halfHizb: page1.halfHizb,
          quarter: page1.quarter,
          sections: page1.sections,
        ),
        throwsArgumentError,
      );
      expect(
        () => QuranPageContent(
          page: 1,
          juz: page1.juz,
          hizb: page1.hizb,
          halfHizb: page1.halfHizb,
          quarter: page1.quarter,
          sections: const <QuranPageSection>[],
        ),
        throwsArgumentError,
      );
    });
  });
}
