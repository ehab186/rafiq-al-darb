import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:rafiq_al_darb/models/quran_ayah_map.dart';

Map<String, Object?> _decodeRoot(String source) {
  final Object? decoded = jsonDecode(source);
  return decoded! as Map<String, Object?>;
}

Map<String, Object?> _mapAt(Object? value) {
  return value! as Map<String, Object?>;
}

List<Object?> _listAt(Map<String, Object?> root, String key) {
  return root[key]! as List<Object?>;
}

String _mutate(String source, void Function(Map<String, Object?> root) mutate) {
  final Map<String, Object?> root = _decodeRoot(source);
  mutate(root);
  return jsonEncode(root);
}

void _expectFormatError(String invalidSource, String messagePart) {
  expect(
    () => QuranAyahMap.fromJson(invalidSource),
    throwsA(
      isA<FormatException>().having(
        (FormatException error) => error.message,
        'message',
        contains(messagePart),
      ),
    ),
  );
}

void main() {
  late String mapSource;
  late QuranAyahMap map;

  setUpAll(() {
    mapSource = File('assets/quran/quran_ayah_map.json').readAsStringSync();
    map = QuranAyahMap.fromJson(mapSource);
  });

  group('QuranAyahMap loading and validation', () {
    test('loads the approved metadata, counts and unit boundaries', () {
      expect(QuranAyahMap.supportedSchemaVersion, 1);
      expect(map.schemaVersion, 1);
      expect(map.source.title, 'Tanzil Quran Metadata');
      expect(
        map.source.url,
        'https://tanzil.net/res/text/metadata/quran-data.xml',
      );
      expect(map.source.version, '1.0');
      expect(map.source.copyright, '(C) 2008-2009 Tanzil.info');
      expect(map.source.license, 'cc-by');
      expect(map.source.byteLength, 77234);
      expect(
        map.source.sha256,
        '8867c1d88191472adec9db694b3cd9f135b1a2ef580574d32cf888dcb22c5c7a',
      );

      expect(map.ayahCount, 6236);
      expect(map.surahCount, 114);
      expect(map.pageCount, 604);
      expect(map.juzCount, 30);
      expect(map.quarterCount, 240);
      expect(map.hizbCount, 60);
      expect(map.halfHizbCount, 120);

      expect(map.surahs.length, 114);
      expect(map.pageStartGlobalIndex.length, 604);
      expect(map.juzStartGlobalIndex.length, 30);
      expect(map.quarterStartGlobalIndex.length, 240);
    });

    test('exposes immutable boundary lists', () {
      expect(
        () => map.pageStartGlobalIndex.add(1),
        throwsA(isA<UnsupportedError>()),
      );
      expect(
        () => map.juzStartGlobalIndex[0] = 2,
        throwsA(isA<UnsupportedError>()),
      );
      expect(
        () => map.quarterStartGlobalIndex.clear(),
        throwsA(isA<UnsupportedError>()),
      );
      expect(() => map.surahs.clear(), throwsA(isA<UnsupportedError>()));
    });

    test('rejects malformed or structurally invalid map data', () {
      expect(() => QuranAyahMap.fromJson('{'), throwsA(isA<FormatException>()));
      _expectFormatError(
        _mutate(mapSource, (Map<String, Object?> root) {
          root['schemaVersion'] = 2;
        }),
        'schemaVersion',
      );
      _expectFormatError(
        _mutate(mapSource, (Map<String, Object?> root) {
          root['ayahCount'] = 6235;
        }),
        'ayahCount',
      );
      _expectFormatError(
        _mutate(mapSource, (Map<String, Object?> root) {
          root['pageCount'] = 603;
        }),
        'pageCount',
      );
      _expectFormatError(
        _mutate(mapSource, (Map<String, Object?> root) {
          _listAt(root, 'surahs').removeLast();
        }),
        'surahs must contain 114 items',
      );
      _expectFormatError(
        _mutate(mapSource, (Map<String, Object?> root) {
          final List<Object?> surahs = _listAt(root, 'surahs');
          _mapAt(surahs[0])['ayahCount'] = 8;
        }),
        'startGlobalIndex',
      );
      _expectFormatError(
        _mutate(mapSource, (Map<String, Object?> root) {
          final List<Object?> pages = _listAt(root, 'pageStartGlobalIndex');
          pages[10] = pages[9];
        }),
        'must be greater than',
      );
      _expectFormatError(
        _mutate(mapSource, (Map<String, Object?> root) {
          _listAt(root, 'pageStartGlobalIndex')[0] = 2;
        }),
        'must start at global index 1',
      );
      _expectFormatError(
        _mutate(mapSource, (Map<String, Object?> root) {
          _listAt(root, 'quarterStartGlobalIndex')[239] = 6237;
        }),
        'exceeds ayahCount',
      );
      _expectFormatError(
        _mutate(mapSource, (Map<String, Object?> root) {
          final List<Object?> juzStarts = _listAt(root, 'juzStartGlobalIndex');
          juzStarts[1] = (juzStarts[1]! as int) + 1;
        }),
        'must match quarter',
      );
    });

    test('derives every AyahLocation without gaps or duplication', () {
      final Set<int> seenGlobalIndexes = <int>{};
      for (int globalIndex = 1; globalIndex <= 6236; globalIndex++) {
        final AyahLocation location = map.locate(globalIndex);
        expect(location.globalIndex, globalIndex);
        expect(seenGlobalIndexes.add(globalIndex), isTrue);
        expect(location.surahNumber, inInclusiveRange(1, 114));
        expect(location.ayahNumber, greaterThanOrEqualTo(1));
        expect(location.page, inInclusiveRange(1, 604));
        expect(location.juz, inInclusiveRange(1, 30));
        expect(location.quarter, inInclusiveRange(1, 240));
        expect(location.hizb, ((location.quarter - 1) ~/ 4) + 1);
        expect(location.halfHizb, ((location.quarter - 1) ~/ 2) + 1);
        expect(map.pageOfGlobalIndex(globalIndex), location.page);
      }
      expect(seenGlobalIndexes.length, 6236);

      final AyahLocation first = map.locate(1);
      expect(first.surahNumber, 1);
      expect(first.ayahNumber, 1);
      expect(first.page, 1);
      expect(first.juz, 1);
      expect(first.quarter, 1);
      expect(first.hizb, 1);
      expect(first.halfHizb, 1);

      final AyahLocation last = map.locate(6236);
      expect(last.surahNumber, 114);
      expect(last.ayahNumber, 6);
      expect(last.page, 604);
      expect(last.juz, 30);
      expect(last.quarter, 240);
      expect(last.hizb, 60);
      expect(last.halfHizb, 120);
    });

    test('locates every surah start and end exactly', () {
      int expectedStart = 1;
      for (int surahNumber = 1; surahNumber <= 114; surahNumber++) {
        final QuranSurahBoundary surah = map.surahByNumber(surahNumber);
        expect(surah.number, surahNumber);
        expect(surah.startGlobalIndex, expectedStart);
        expect(map.startOfSurah(surahNumber), surah.startGlobalIndex);

        final AyahLocation first = map.locate(surah.startGlobalIndex);
        final AyahLocation last = map.locate(surah.endGlobalIndex);
        expect(first.surahNumber, surahNumber);
        expect(first.ayahNumber, 1);
        expect(last.surahNumber, surahNumber);
        expect(last.ayahNumber, surah.ayahCount);
        expect(map.pageOfSurah(surahNumber), first.page);

        expectedStart += surah.ayahCount;
      }
      expect(expectedStart - 1, 6236);
    });

    test('partitions all pages into contiguous non-empty ranges', () {
      int totalAyat = 0;
      for (int page = 1; page <= 604; page++) {
        final int start = map.startOfPage(page);
        final int end = map.endOfPage(page);
        expect(start, lessThanOrEqualTo(end));
        expect(map.locate(start).page, page);
        expect(map.locate(end).page, page);
        if (page > 1) {
          expect(start, map.endOfPage(page - 1) + 1);
        }
        totalAyat += end - start + 1;
      }
      expect(map.startOfPage(1), 1);
      expect(map.endOfPage(604), 6236);
      expect(totalAyat, 6236);
    });

    test('locates known surah and page boundaries from the map', () {
      expect(map.locate(map.startOfPage(1)).surahNumber, 1);
      expect(map.locate(map.startOfPage(1)).ayahNumber, 1);
      expect(map.locate(map.startOfPage(2)).surahNumber, 2);
      expect(map.locate(map.startOfPage(2)).ayahNumber, 1);
      expect(map.locate(map.startOfPage(604)).surahNumber, 112);
      expect(map.locate(map.startOfPage(604)).ayahNumber, 1);
      expect(map.locate(map.endOfPage(604)).surahNumber, 114);
      expect(map.locate(map.endOfPage(604)).ayahNumber, 6);

      expect(map.startOfSurah(9), 1236);
      expect(map.startOfSurah(95), 6099);
      expect(map.startOfSurah(97), 6126);
      expect(map.startOfSurah(112), 6222);
      expect(map.startOfSurah(113), 6226);
      expect(map.startOfSurah(114), 6231);

      // الصفحة 588 تبدأ عند 83:7، وليست عند بداية السورة 82.
      final AyahLocation page588Start = map.locate(map.startOfPage(588));
      final AyahLocation page588End = map.locate(map.endOfPage(588));
      expect(page588Start.surahNumber, 83);
      expect(page588Start.ayahNumber, 7);
      expect(page588End.surahNumber, 83);
      expect(page588End.ayahNumber, 34);
      expect(map.pageOfSurah(83), 587);
    });

    test(
      'derives juz, quarter, hizb and half-hizb ranges including mixed pages',
      () {
        for (int page = 1; page <= 604; page++) {
          final AyahLocation first = map.locate(map.startOfPage(page));
          final AyahLocation last = map.locate(map.endOfPage(page));
          final QuranUnitRange juz = map.juzRangeOfPage(page);
          final QuranUnitRange hizb = map.hizbRangeOfPage(page);
          final QuranUnitRange halfHizb = map.halfHizbRangeOfPage(page);
          final QuranUnitRange quarter = map.quarterRangeOfPage(page);
          expect(juz.first, first.juz);
          expect(juz.last, last.juz);
          expect(hizb.first, first.hizb);
          expect(hizb.last, last.hizb);
          expect(halfHizb.first, first.halfHizb);
          expect(halfHizb.last, last.halfHizb);
          expect(quarter.first, first.quarter);
          expect(quarter.last, last.quarter);
        }

        final Map<int, List<int>> expectedRanges = <int, List<int>>{
          // page: [juzFirst, juzLast, hizbFirst, hizbLast, halfFirst, halfLast, quarterFirst, quarterLast]
          11: <int>[1, 1, 1, 2, 2, 3, 4, 5],
          62: <int>[3, 4, 6, 7, 12, 13, 24, 25],
          121: <int>[6, 7, 12, 13, 24, 25, 48, 49],
          201: <int>[10, 11, 20, 21, 40, 41, 80, 81],
          502: <int>[25, 26, 50, 51, 100, 101, 200, 201],
          588: <int>[30, 30, 59, 59, 118, 118, 235, 235],
          591: <int>[30, 30, 59, 60, 118, 119, 236, 237],
          604: <int>[30, 30, 60, 60, 120, 120, 240, 240],
        };
        for (final MapEntry<int, List<int>> entry in expectedRanges.entries) {
          final int page = entry.key;
          final List<int> expected = entry.value;
          final QuranUnitRange juz = map.juzRangeOfPage(page);
          final QuranUnitRange hizb = map.hizbRangeOfPage(page);
          final QuranUnitRange halfHizb = map.halfHizbRangeOfPage(page);
          final QuranUnitRange quarter = map.quarterRangeOfPage(page);
          expect(juz.first, expected[0], reason: 'page $page juz first');
          expect(juz.last, expected[1], reason: 'page $page juz last');
          expect(hizb.first, expected[2], reason: 'page $page hizb first');
          expect(hizb.last, expected[3], reason: 'page $page hizb last');
          expect(halfHizb.first, expected[4], reason: 'page $page half first');
          expect(halfHizb.last, expected[5], reason: 'page $page half last');
          expect(
            quarter.first,
            expected[6],
            reason: 'page $page quarter first',
          );
          expect(quarter.last, expected[7], reason: 'page $page quarter last');
          expect(juz.isSingle, expected[0] == expected[1]);
          expect(hizb.isSingle, expected[2] == expected[3]);
          expect(juz.count, expected[1] - expected[0] + 1);
        }
      },
    );

    test('rejects out-of-range queries', () {
      expect(() => map.locate(0), throwsRangeError);
      expect(() => map.locate(6237), throwsRangeError);
      expect(() => map.startOfPage(0), throwsRangeError);
      expect(() => map.startOfPage(605), throwsRangeError);
      expect(() => map.endOfPage(0), throwsRangeError);
      expect(() => map.endOfPage(605), throwsRangeError);
      expect(() => map.pageOfGlobalIndex(0), throwsRangeError);
      expect(() => map.pageOfGlobalIndex(6237), throwsRangeError);
      expect(() => map.surahByNumber(0), throwsRangeError);
      expect(() => map.surahByNumber(115), throwsRangeError);
      expect(() => map.startOfSurah(0), throwsRangeError);
      expect(() => map.startOfSurah(115), throwsRangeError);
      expect(() => map.pageOfSurah(0), throwsRangeError);
      expect(() => map.pageOfSurah(115), throwsRangeError);
      expect(() => map.juzRangeOfPage(0), throwsRangeError);
      expect(() => map.hizbRangeOfPage(605), throwsRangeError);
      expect(() => map.quarterRangeOfPage(0), throwsRangeError);
    });
  });
}
