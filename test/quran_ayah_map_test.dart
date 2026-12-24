import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:rafiq_al_darb/models/quran_index.dart';

class _SurahRecord {
  const _SurahRecord({
    required this.number,
    required this.ayahCount,
    required this.startGlobalIndex,
  });

  final int number;
  final int ayahCount;
  final int startGlobalIndex;
}

class _AyahLocation {
  const _AyahLocation({
    required this.globalIndex,
    required this.surahNumber,
    required this.ayahNumber,
    required this.page,
    required this.juz,
    required this.quarter,
    required this.hizb,
    required this.halfHizb,
  });

  final int globalIndex;
  final int surahNumber;
  final int ayahNumber;
  final int page;
  final int juz;
  final int quarter;
  final int hizb;
  final int halfHizb;
}

class _MapData {
  const _MapData({
    required this.source,
    required this.ayahCount,
    required this.surahCount,
    required this.pageCount,
    required this.juzCount,
    required this.quarterCount,
    required this.hizbCount,
    required this.halfHizbCount,
    required this.surahs,
    required this.pageStartGlobalIndex,
    required this.juzStartGlobalIndex,
    required this.quarterStartGlobalIndex,
  });

  factory _MapData.load() {
    final Map<String, dynamic> root = jsonDecode(
      File('assets/quran/quran_ayah_map.json').readAsStringSync(),
    ) as Map<String, dynamic>;
    final Map<String, dynamic> source = root['source'] as Map<String, dynamic>;

    return _MapData(
      source: source,
      ayahCount: root['ayahCount'] as int,
      surahCount: root['surahCount'] as int,
      pageCount: root['pageCount'] as int,
      juzCount: root['juzCount'] as int,
      quarterCount: root['quarterCount'] as int,
      hizbCount: root['hizbCount'] as int,
      halfHizbCount: root['halfHizbCount'] as int,
      surahs: <_SurahRecord>[
        for (final dynamic item in root['surahs'] as List<dynamic>)
          _SurahRecord(
            number: (item as Map<String, dynamic>)['number'] as int,
            ayahCount: item['ayahCount'] as int,
            startGlobalIndex: item['startGlobalIndex'] as int,
          ),
      ],
      pageStartGlobalIndex: _readIntList(root['pageStartGlobalIndex']),
      juzStartGlobalIndex: _readIntList(root['juzStartGlobalIndex']),
      quarterStartGlobalIndex: _readIntList(root['quarterStartGlobalIndex']),
    );
  }

  final Map<String, dynamic> source;
  final int ayahCount;
  final int surahCount;
  final int pageCount;
  final int juzCount;
  final int quarterCount;
  final int hizbCount;
  final int halfHizbCount;
  final List<_SurahRecord> surahs;
  final List<int> pageStartGlobalIndex;
  final List<int> juzStartGlobalIndex;
  final List<int> quarterStartGlobalIndex;
}

List<int> _readIntList(Object? value) {
  return <int>[for (final dynamic item in value! as List<dynamic>) item as int];
}

int _unitNumber(List<int> starts, int globalIndex) {
  int low = 0;
  int high = starts.length - 1;
  while (low < high) {
    final int middle = (low + high + 1) >> 1;
    if (starts[middle] <= globalIndex) {
      low = middle;
    } else {
      high = middle - 1;
    }
  }
  return low + 1;
}

int _unitEnd(List<int> starts, int zeroBasedUnit, int total) {
  return zeroBasedUnit + 1 < starts.length
      ? starts[zeroBasedUnit + 1] - 1
      : total;
}

List<_AyahLocation> _buildLocations(_MapData data) {
  final List<int> surahStarts = <int>[
    for (final _SurahRecord surah in data.surahs) surah.startGlobalIndex,
  ];

  return <_AyahLocation>[
    for (int globalIndex = 1; globalIndex <= data.ayahCount; globalIndex++)
      () {
        final int surahNumber = _unitNumber(surahStarts, globalIndex);
        final _SurahRecord surah = data.surahs[surahNumber - 1];
        final int quarter = _unitNumber(
          data.quarterStartGlobalIndex,
          globalIndex,
        );
        return _AyahLocation(
          globalIndex: globalIndex,
          surahNumber: surahNumber,
          ayahNumber: globalIndex - surah.startGlobalIndex + 1,
          page: _unitNumber(data.pageStartGlobalIndex, globalIndex),
          juz: _unitNumber(data.juzStartGlobalIndex, globalIndex),
          quarter: quarter,
          hizb: ((quarter - 1) ~/ 4) + 1,
          halfHizb: ((quarter - 1) ~/ 2) + 1,
        );
      }(),
  ];
}

String _refOf(_AyahLocation location) {
  return '${location.surahNumber}:${location.ayahNumber}';
}

void main() {
  late _MapData mapData;
  late QuranIndex index;
  late List<_AyahLocation> locations;

  setUpAll(() {
    mapData = _MapData.load();
    index = QuranIndex.fromJson(
      File('assets/quran/quran_index.json').readAsStringSync(),
    );
    locations = _buildLocations(mapData);
  });

  group('QuranAyahMap', () {
    test('declares the approved source metadata and unit counts', () {
      expect(mapData.source['title'], 'Tanzil Quran Metadata');
      expect(
        mapData.source['url'],
        'https://tanzil.net/res/text/metadata/quran-data.xml',
      );
      expect(mapData.source['version'], '1.0');
      expect(mapData.source['copyright'], '(C) 2008-2009 Tanzil.info');
      expect(mapData.source['license'], 'cc-by');
      expect(mapData.source['byteLength'], 77234);
      expect(
        mapData.source['sha256'],
        '8867c1d88191472adec9db694b3cd9f135b1a2ef580574d32cf888dcb22c5c7a',
      );

      expect(mapData.ayahCount, 6236);
      expect(mapData.surahCount, 114);
      expect(mapData.pageCount, 604);
      expect(mapData.juzCount, 30);
      expect(mapData.quarterCount, 240);
      expect(mapData.hizbCount, 60);
      expect(mapData.halfHizbCount, 120);

      expect(mapData.surahs.length, 114);
      expect(mapData.pageStartGlobalIndex.length, 604);
      expect(mapData.juzStartGlobalIndex.length, 30);
      expect(mapData.quarterStartGlobalIndex.length, 240);
    });

    test(
      'covers every global index exactly once with valid derived fields',
      () {
        expect(locations.length, 6236);

        final Set<int> seenGlobalIndexes = <int>{};
        for (int i = 0; i < locations.length; i++) {
          final _AyahLocation location = locations[i];
          expect(location.globalIndex, i + 1);
          expect(seenGlobalIndexes.add(location.globalIndex), isTrue);
          expect(location.surahNumber, inInclusiveRange(1, 114));
          expect(location.ayahNumber, greaterThanOrEqualTo(1));
          expect(location.page, inInclusiveRange(1, 604));
          expect(location.juz, inInclusiveRange(1, 30));
          expect(location.quarter, inInclusiveRange(1, 240));
          expect(location.hizb, ((location.quarter - 1) ~/ 4) + 1);
          expect(location.halfHizb, ((location.quarter - 1) ~/ 2) + 1);
        }

        expect(seenGlobalIndexes.length, 6236);
      },
    );

    test('keeps every ayah inside its surah and matches index metadata', () {
      expect(index.surahs.length, 114);

      int expectedStart = 1;
      for (int i = 0; i < mapData.surahs.length; i++) {
        final _SurahRecord surah = mapData.surahs[i];
        expect(surah.number, i + 1);
        expect(surah.startGlobalIndex, expectedStart);

        final SurahInfo info = index.surahByNumber(surah.number);
        expect(info.ayahCount, surah.ayahCount);
        expect(info.startPage, locations[surah.startGlobalIndex - 1].page);

        expectedStart += surah.ayahCount;
      }
      expect(expectedStart - 1, 6236);

      for (final _AyahLocation location in locations) {
        final _SurahRecord surah = mapData.surahs[location.surahNumber - 1];
        expect(location.ayahNumber, inInclusiveRange(1, surah.ayahCount));
        expect(
          location.globalIndex,
          surah.startGlobalIndex + location.ayahNumber - 1,
        );
      }
    });

    test('maps first, last and unit boundary samples', () {
      expect(locations.first.globalIndex, 1);
      expect(_refOf(locations.first), '1:1');
      expect(locations.first.page, 1);
      expect(locations.first.juz, 1);
      expect(locations.first.quarter, 1);
      expect(locations.first.hizb, 1);
      expect(locations.first.halfHizb, 1);

      expect(locations.last.globalIndex, 6236);
      expect(_refOf(locations.last), '114:6');
      expect(locations.last.page, 604);
      expect(locations.last.juz, 30);
      expect(locations.last.quarter, 240);
      expect(locations.last.hizb, 60);
      expect(locations.last.halfHizb, 120);

      final Map<int, String> pageSamples = <int, String>{
        1: '1:1',
        2: '2:1',
        22: '2:142',
        582: '78:1',
        588: '83:7',
        604: '112:1',
      };
      for (final MapEntry<int, String> sample in pageSamples.entries) {
        final int globalIndex = mapData.pageStartGlobalIndex[sample.key - 1];
        expect(_refOf(locations[globalIndex - 1]), sample.value);
      }

      final Map<int, String> juzSamples = <int, String>{
        1: '1:1',
        2: '2:142',
        30: '78:1',
      };
      for (final MapEntry<int, String> sample in juzSamples.entries) {
        final int globalIndex = mapData.juzStartGlobalIndex[sample.key - 1];
        expect(_refOf(locations[globalIndex - 1]), sample.value);
      }

      final Map<int, String> quarterSamples = <int, String>{
        1: '1:1',
        2: '2:26',
        5: '2:75',
        239: '94:1',
        240: '100:9',
      };
      for (final MapEntry<int, String> sample in quarterSamples.entries) {
        final int globalIndex = mapData.quarterStartGlobalIndex[sample.key - 1];
        expect(_refOf(locations[globalIndex - 1]), sample.value);
      }

      final _AyahLocation hizbTwoStart =
          locations[mapData.quarterStartGlobalIndex[4] - 1];
      expect(_refOf(hizbTwoStart), '2:75');
      expect(hizbTwoStart.hizb, 2);

      final _AyahLocation hizbSixtyStart =
          locations[mapData.quarterStartGlobalIndex[236] - 1];
      expect(_refOf(hizbSixtyStart), '87:1');
      expect(hizbSixtyStart.hizb, 60);

      final _AyahLocation halfTwoStart =
          locations[mapData.quarterStartGlobalIndex[2] - 1];
      expect(_refOf(halfTwoStart), '2:44');
      expect(halfTwoStart.halfHizb, 2);

      final _AyahLocation halfOneTwentyStart =
          locations[mapData.quarterStartGlobalIndex[238] - 1];
      expect(_refOf(halfOneTwentyStart), '94:1');
      expect(halfOneTwentyStart.halfHizb, 120);

      // نهايات الوحدات الأولى والنهائية.
      expect(_refOf(locations[0]), '1:1');
      expect(
        _refOf(locations[_unitEnd(mapData.pageStartGlobalIndex, 0, 6236) - 1]),
        '1:7',
      );
      expect(
        _refOf(
          locations[_unitEnd(mapData.pageStartGlobalIndex, 603, 6236) - 1],
        ),
        '114:6',
      );
      expect(
        _refOf(locations[_unitEnd(mapData.juzStartGlobalIndex, 0, 6236) - 1]),
        '2:141',
      );
      expect(
        _refOf(
          locations[_unitEnd(mapData.quarterStartGlobalIndex, 0, 6236) - 1],
        ),
        '2:25',
      );
      expect(_refOf(locations[mapData.quarterStartGlobalIndex[4] - 2]), '2:74');
    });

    test('partitions all 604 pages into non-empty contiguous ranges', () {
      expect(mapData.pageStartGlobalIndex.first, 1);
      expect(mapData.pageStartGlobalIndex.last, 6222);

      int total = 0;
      int minimum = 1 << 30;
      int maximum = 0;
      for (int page = 1; page <= 604; page++) {
        final int start = mapData.pageStartGlobalIndex[page - 1];
        final int end = _unitEnd(mapData.pageStartGlobalIndex, page - 1, 6236);
        final int count = end - start + 1;

        if (page > 1) {
          expect(start, greaterThan(mapData.pageStartGlobalIndex[page - 2]));
          expect(
            start,
            _unitEnd(mapData.pageStartGlobalIndex, page - 2, 6236) + 1,
          );
        }
        expect(count, greaterThan(0));
        expect(locations[start - 1].page, page);
        expect(locations[start - 1].globalIndex, start);
        expect(locations[end - 1].page, page);
        expect(locations[end - 1].globalIndex, end);
        if (start > 1) {
          expect(locations[start - 2].page, page - 1);
        }
        if (end < 6236) {
          expect(locations[end].page, page + 1);
        }

        total += count;
        if (count < minimum) {
          minimum = count;
        }
        if (count > maximum) {
          maximum = count;
        }
      }

      // الصفحة 604 تبدأ عند 112:1 وتنتهي عند 114:6.
      expect(_refOf(locations[6222 - 1]), '112:1');
      expect(_refOf(locations[6226 - 1]), '113:1');
      expect(_refOf(locations[6231 - 1]), '114:1');
      expect(_refOf(locations[6236 - 1]), '114:6');

      expect(total, 6236);
      expect(minimum, 1);
      expect(maximum, 42);
      expect(
        _unitEnd(mapData.pageStartGlobalIndex, 603, 6236) -
            mapData.pageStartGlobalIndex[603] +
            1,
        15,
      );
    });

    test('partitions 30 juzs and 240 quarters with exact alignment', () {
      expect(mapData.juzStartGlobalIndex.first, 1);
      expect(mapData.juzStartGlobalIndex.last, 5673);
      expect(mapData.quarterStartGlobalIndex.first, 1);
      expect(mapData.quarterStartGlobalIndex.last, 6155);

      for (int i = 0; i < mapData.juzStartGlobalIndex.length; i++) {
        if (i > 0) {
          expect(
            mapData.juzStartGlobalIndex[i],
            greaterThan(mapData.juzStartGlobalIndex[i - 1]),
          );
        }
        expect(
          mapData.juzStartGlobalIndex[i],
          mapData.quarterStartGlobalIndex[i * 8],
        );

        final int start = mapData.juzStartGlobalIndex[i];
        final int end = _unitEnd(mapData.juzStartGlobalIndex, i, 6236);
        expect(end, greaterThanOrEqualTo(start));
        expect(locations[start - 1].juz, i + 1);
        expect(locations[end - 1].juz, i + 1);
        if (start > 1) {
          expect(locations[start - 2].juz, i);
        }
        if (end < 6236) {
          expect(locations[end].juz, i + 2);
        }
      }

      int minimumQuarter = 1 << 30;
      int maximumQuarter = 0;
      for (int i = 0; i < mapData.quarterStartGlobalIndex.length; i++) {
        if (i > 0) {
          expect(
            mapData.quarterStartGlobalIndex[i],
            greaterThan(mapData.quarterStartGlobalIndex[i - 1]),
          );
        }
        final int start = mapData.quarterStartGlobalIndex[i];
        final int end = _unitEnd(mapData.quarterStartGlobalIndex, i, 6236);
        final int count = end - start + 1;
        expect(count, greaterThan(0));
        expect(locations[start - 1].quarter, i + 1);
        expect(locations[end - 1].quarter, i + 1);
        if (start > 1) {
          expect(locations[start - 2].quarter, i);
        }
        if (end < 6236) {
          expect(locations[end].quarter, i + 2);
        }
        if (count < minimumQuarter) {
          minimumQuarter = count;
        }
        if (count > maximumQuarter) {
          maximumQuarter = count;
        }
      }

      expect(minimumQuarter, 9);
      expect(maximumQuarter, 86);
    });

    test('derives exactly 60 hizbs and 120 half hizbs from quarters', () {
      final Set<int> hizbs = <int>{};
      final Set<int> halfHizbs = <int>{};
      for (final _AyahLocation location in locations) {
        hizbs.add(location.hizb);
        halfHizbs.add(location.halfHizb);
      }
      expect(hizbs, <int>{for (int i = 1; i <= 60; i++) i});
      expect(halfHizbs, <int>{for (int i = 1; i <= 120; i++) i});

      for (int hizb = 1; hizb <= 60; hizb++) {
        final int firstQuarter = (hizb - 1) * 4;
        final int lastQuarter = firstQuarter + 3;
        final int start = mapData.quarterStartGlobalIndex[firstQuarter];
        final int end = _unitEnd(
          mapData.quarterStartGlobalIndex,
          lastQuarter,
          6236,
        );
        for (int globalIndex = start; globalIndex <= end; globalIndex++) {
          expect(locations[globalIndex - 1].hizb, hizb);
        }
        if (start > 1) {
          expect(locations[start - 2].hizb, hizb - 1);
        }
        if (end < 6236) {
          expect(locations[end].hizb, hizb + 1);
        }
      }

      for (int half = 1; half <= 120; half++) {
        final int firstQuarter = (half - 1) * 2;
        final int lastQuarter = firstQuarter + 1;
        final int start = mapData.quarterStartGlobalIndex[firstQuarter];
        final int end = _unitEnd(
          mapData.quarterStartGlobalIndex,
          lastQuarter,
          6236,
        );
        for (int globalIndex = start; globalIndex <= end; globalIndex++) {
          expect(locations[globalIndex - 1].halfHizb, half);
        }
        if (start > 1) {
          expect(locations[start - 2].halfHizb, half - 1);
        }
        if (end < 6236) {
          expect(locations[end].halfHizb, half + 1);
        }
      }
    });

    test('matches current index juz start pages', () {
      expect(index.juzStartPages.length, 30);
      for (int juz = 1; juz <= 30; juz++) {
        final int startGlobalIndex = mapData.juzStartGlobalIndex[juz - 1];
        expect(
          index.juzStartPages[juz - 1],
          locations[startGlobalIndex - 1].page,
          reason: 'juz $juz start page',
        );
      }
    });

    test('handles the four pages crossing juz boundaries', () {
      const Map<int, List<String>> expected = <int, List<String>>{
        62: <String>['3:92', '3:100', '3', '4'],
        121: <String>['5:77', '5:82', '6', '7'],
        201: <String>['9:87', '9:93', '10', '11'],
        502: <String>['45:33', '46:5', '25', '26'],
      };

      final List<int> mixedPages = <int>[];
      for (int page = 1; page <= 604; page++) {
        final int start = mapData.pageStartGlobalIndex[page - 1];
        final int end = _unitEnd(mapData.pageStartGlobalIndex, page - 1, 6236);
        if (locations[start - 1].juz != locations[end - 1].juz) {
          mixedPages.add(page);
        }
      }
      expect(mixedPages, expected.keys.toList());

      for (final MapEntry<int, List<String>> entry in expected.entries) {
        final int page = entry.key;
        final int start = mapData.pageStartGlobalIndex[page - 1];
        final int end = _unitEnd(mapData.pageStartGlobalIndex, page - 1, 6236);
        final _AyahLocation first = locations[start - 1];
        final _AyahLocation last = locations[end - 1];

        expect(_refOf(first), entry.value[0]);
        expect(_refOf(last), entry.value[1]);
        expect(first.juz, int.parse(entry.value[2]));
        expect(last.juz, int.parse(entry.value[3]));
        // القيمة الحالية للصفحة تساوي جزء آخر آية، وليست صالحة لكل آية.
        expect(index.pageJuzs[page - 1], last.juz);
        expect(index.pageJuzs[page - 1], isNot(first.juz));
      }
    });

    test('handles the 22 pages crossing hizb boundaries', () {
      const List<int> expectedMixedPages = <int>[
        11,
        51,
        62,
        72,
        92,
        112,
        121,
        192,
        201,
        231,
        272,
        292,
        312,
        371,
        413,
        431,
        451,
        491,
        502,
        513,
        531,
        591,
      ];

      final List<int> mixedPages = <int>[];
      for (int page = 1; page <= 604; page++) {
        final int start = mapData.pageStartGlobalIndex[page - 1];
        final int end = _unitEnd(mapData.pageStartGlobalIndex, page - 1, 6236);
        final int firstHizb = locations[start - 1].hizb;
        final int lastHizb = locations[end - 1].hizb;
        if (firstHizb != lastHizb) {
          mixedPages.add(page);
          expect(lastHizb, firstHizb + 1);
          for (int globalIndex = start; globalIndex <= end; globalIndex++) {
            expect(locations[globalIndex - 1].hizb, anyOf(firstHizb, lastHizb));
          }
        }
      }
      expect(mixedPages, expectedMixedPages);

      // الصفحة 11 تبدأ في الحزب 1 وتنتهي في الحزب 2 عند 2:75.
      final int page11Start = mapData.pageStartGlobalIndex[10];
      final int page11End = _unitEnd(mapData.pageStartGlobalIndex, 10, 6236);
      expect(_refOf(locations[page11Start - 1]), '2:70');
      expect(_refOf(locations[page11End - 1]), '2:76');
      expect(locations[page11Start - 1].hizb, 1);
      expect(locations[page11End - 1].hizb, 2);
      expect(_refOf(locations[81]), '2:75');
      expect(locations[81].hizb, 2);
    });

    test('documents current page-level metadata without using it as truth', () {
      // الصفحة 588 تبدأ عند 83:7، والفهرس الحالي يسجل 82.
      final _AyahLocation page588First =
          locations[mapData.pageStartGlobalIndex[587] - 1];
      expect(page588First.page, 588);
      expect(_refOf(page588First), '83:7');
      expect(page588First.surahNumber, 83);
      expect(index.pageSurahs[587], 82);

      int juzMismatchAyat = 0;
      int hizbMismatchAyat = 0;
      for (final _AyahLocation location in locations) {
        if (location.juz != index.pageJuzs[location.page - 1]) {
          juzMismatchAyat++;
        }
        if (location.hizb != index.pageHizbs[location.page - 1]) {
          hizbMismatchAyat++;
        }
      }
      expect(juzMismatchAyat, 17);
      expect(hizbMismatchAyat, 134);
    });
  });
}
