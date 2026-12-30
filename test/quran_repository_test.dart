import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rafiq_al_darb/models/quran_ayah_map.dart';
import 'package:rafiq_al_darb/models/quran_content_models.dart';
import 'package:rafiq_al_darb/models/quran_index.dart';
import 'package:rafiq_al_darb/services/quran_repository.dart';

class _TestAssetBundle extends AssetBundle {
  _TestAssetBundle(Map<String, String> contents)
    : _contents = Map<String, String>.of(contents);

  final Map<String, String> _contents;
  final Map<String, int> loadStringCounts = <String, int>{};
  final Set<String> failingPaths = <String>{};

  int countFor(String path) => loadStringCounts[path] ?? 0;

  int get totalStringLoads {
    int total = 0;
    for (final int count in loadStringCounts.values) {
      total += count;
    }
    return total;
  }

  @override
  Future<ByteData> load(String key) async {
    final String source = _sourceFor(key);
    final List<int> bytes = utf8.encode(source);
    return ByteData.sublistView(Uint8List.fromList(bytes));
  }

  @override
  Future<String> loadString(String key, {bool cache = true}) async {
    loadStringCounts[key] = countFor(key) + 1;
    return _sourceFor(key);
  }

  String _sourceFor(String key) {
    if (failingPaths.contains(key)) {
      throw Exception('forced failure for $key');
    }
    final String? source = _contents[key];
    if (source == null) {
      throw Exception('missing test asset: $key');
    }
    return source;
  }
}

Map<String, Object?> _mapAt(Object? value) {
  return value! as Map<String, Object?>;
}

List<Object?> _listAt(Object? value) {
  return value! as List<Object?>;
}

List<Object?> _listAtKey(Map<String, Object?> root, String key) {
  return _listAt(root[key]);
}

String _mutateJson(
  String source,
  void Function(Map<String, Object?> root) mutate,
) {
  final Object? decoded = jsonDecode(source);
  final Map<String, Object?> root = _mapAt(decoded);
  mutate(root);
  return jsonEncode(root);
}

Future<FormatException> _loadFailure(QuranRepository repository) async {
  try {
    await repository.load();
  } on FormatException catch (error) {
    return error;
  }
  throw StateError('Expected QuranRepository.load() to throw FormatException');
}

void _expectSection(
  QuranPageSection section, {
  required int surahNumber,
  required int firstAyah,
  required int lastAyah,
}) {
  expect(section.surahNumber, surahNumber);
  expect(section.ayahs.first.ayahNumber, firstAyah);
  expect(section.ayahs.last.ayahNumber, lastAyah);
  expect(section.ayahs.length, lastAyah - firstAyah + 1);
  expect(section.startsSurah, firstAyah == 1);
}

void main() {
  late Map<String, String> realAssets;

  setUpAll(() {
    realAssets = <String, String>{
      QuranRepository.indexAssetPath: File('assets/quran/quran_index.json')
          .readAsStringSync(),
      QuranRepository.mapAssetPath: File('assets/quran/quran_ayah_map.json')
          .readAsStringSync(),
      QuranRepository.textAssetPath: File('assets/quran/uthmani.txt')
          .readAsStringSync(),
    };
  });

  _TestAssetBundle bundleWith({Map<String, String>? overrides}) {
    final Map<String, String> contents = Map<String, String>.of(realAssets);
    if (overrides != null) {
      contents.addAll(overrides);
    }
    return _TestAssetBundle(contents);
  }

  group('QuranRepository loading and caching', () {
    test(
      'loads the three approved assets once and caches data and pages',
      () async {
        final _TestAssetBundle bundle = bundleWith();
        final QuranRepository repository = QuranRepository(bundle: bundle);

        final QuranData first = await repository.load();
        expect(first.index.surahs.length, 114);
        expect(first.surahCount, 114);
        expect(first.pageCount, 604);
        expect(first.ayahCount, 6236);
        expect(first.ayahMap.ayahCount, 6236);
        expect(first.text.ayahs.length, 6236);
        expect(bundle.countFor(QuranRepository.indexAssetPath), 1);
        expect(bundle.countFor(QuranRepository.mapAssetPath), 1);
        expect(bundle.countFor(QuranRepository.textAssetPath), 1);
        expect(bundle.totalStringLoads, 3);

        final QuranData second = await repository.load();
        expect(identical(second, first), isTrue);
        expect(bundle.totalStringLoads, 3);

        final QuranPageContent page1 = await repository.pageContent(1);
        final QuranPageContent page1Again = await repository.pageContent(1);
        expect(identical(page1Again, page1), isTrue);
        final QuranPageContent page604 = await repository.pageContent(604);
        expect(page604.page, 604);
        expect(identical(page604, page1), isFalse);
        expect(bundle.countFor(QuranRepository.indexAssetPath), 1);
        expect(bundle.countFor(QuranRepository.mapAssetPath), 1);
        expect(bundle.countFor(QuranRepository.textAssetPath), 1);
        expect(bundle.totalStringLoads, 3);
      },
    );

    test('coalesces concurrent load requests into one asset read', () async {
      final _TestAssetBundle bundle = bundleWith();
      final QuranRepository repository = QuranRepository(bundle: bundle);

      final List<QuranData> loaded = await Future.wait(<Future<QuranData>>[
        repository.load(),
        repository.load(),
        repository
            .pageContent(2)
            .then((QuranPageContent _) => repository.load()),
      ]);

      expect(identical(loaded[0], loaded[1]), isTrue);
      expect(identical(loaded[0], loaded[2]), isTrue);
      expect(bundle.totalStringLoads, 3);
      expect(bundle.countFor(QuranRepository.indexAssetPath), 1);
      expect(bundle.countFor(QuranRepository.mapAssetPath), 1);
      expect(bundle.countFor(QuranRepository.textAssetPath), 1);
    });

    test('does not keep a failed load in cache and allows retry', () async {
      final _TestAssetBundle bundle = bundleWith();
      bundle.failingPaths.add(QuranRepository.mapAssetPath);
      final QuranRepository repository = QuranRepository(bundle: bundle);

      final FormatException error = await _loadFailure(repository);
      expect(error.message, contains(QuranRepository.mapAssetPath));
      expect(bundle.countFor(QuranRepository.indexAssetPath), 1);
      expect(bundle.countFor(QuranRepository.mapAssetPath), 1);
      expect(bundle.countFor(QuranRepository.textAssetPath), 0);

      bundle.failingPaths.clear();
      final QuranData data = await repository.load();
      expect(data.ayahCount, 6236);
      expect(bundle.countFor(QuranRepository.indexAssetPath), 2);
      expect(bundle.countFor(QuranRepository.mapAssetPath), 2);
      expect(bundle.countFor(QuranRepository.textAssetPath), 1);

      final QuranData cached = await repository.load();
      expect(identical(cached, data), isTrue);
      expect(bundle.countFor(QuranRepository.indexAssetPath), 2);
      expect(bundle.countFor(QuranRepository.mapAssetPath), 2);
      expect(bundle.countFor(QuranRepository.textAssetPath), 1);
    });
  });

  group('QuranRepository content', () {
    test('loads consistent surah boundaries, counts and start pages', () async {
      final QuranRepository repository = QuranRepository(bundle: bundleWith());
      final QuranData data = await repository.load();

      expect(data.index.surahs.length, 114);
      expect(data.ayahMap.surahs.length, 114);
      expect(data.index.juzStartPages.length, 30);
      expect(data.index.pageSurahs.length, 604);
      expect(data.index.pageJuzs.length, 604);
      expect(data.index.pageHizbs.length, 604);

      int totalAyat = 0;
      for (int surahNumber = 1; surahNumber <= 114; surahNumber++) {
        final SurahInfo info = data.index.surahs[surahNumber - 1];
        final QuranSurahBoundary boundary = data.ayahMap.surahByNumber(
          surahNumber,
        );
        expect(info.number, surahNumber);
        expect(boundary.number, surahNumber);
        expect(info.ayahCount, boundary.ayahCount);
        expect(info.startPage, data.ayahMap.pageOfSurah(surahNumber));
        totalAyat += info.ayahCount;
      }
      expect(totalAyat, 6236);
      expect(data.index.surahs.first.startPage, 1);
      expect(data.index.surahs[1].startPage, 2);
      expect(data.index.surahs.last.startPage, 604);

      for (int juz = 1; juz <= 30; juz++) {
        final int mapStartPage = data.ayahMap.pageOfGlobalIndex(
          data.ayahMap.juzStartGlobalIndex[juz - 1],
        );
        expect(data.index.juzStartPages[juz - 1], mapStartPage);
      }
    });

    test(
      'returns ordinary pages and uses map boundaries for page 588',
      () async {
        final QuranRepository repository = QuranRepository(
          bundle: bundleWith(),
        );
        final QuranData data = await repository.load();

        final QuranPageContent page1 = await repository.pageContent(1);
        expect(page1.page, 1);
        expect(page1.surahNumbers, <int>[1]);
        expect(page1.sections.length, 1);
        expect(page1.ayahCount, 7);
        _expectSection(
          page1.sections.single,
          surahNumber: 1,
          firstAyah: 1,
          lastAyah: 7,
        );
        expect(page1.firstGlobalIndex, 1);
        expect(page1.lastGlobalIndex, 7);
        expect(
          page1.ayahs.first.text,
          'بِسْمِ ٱللَّهِ ٱلرَّحْمَٰنِ ٱلرَّحِيمِ',
        );
        expect(page1.ayahs.first.text, data.text.ayahText(1));
        expect(page1.juz.first, 1);
        expect(page1.juz.last, 1);
        expect(page1.hizb.first, 1);
        expect(page1.quarter.first, 1);

        final QuranPageContent page2 = await repository.pageContent(2);
        expect(page2.surahNumbers, <int>[2]);
        _expectSection(
          page2.sections.single,
          surahNumber: 2,
          firstAyah: 1,
          lastAyah: 5,
        );
        expect(page2.firstGlobalIndex, 8);
        expect(page2.ayahs.first.text, data.text.ayahText(8));

        // الفهرس يسجل 82 لصفحة 588، لكن الخريطة تبدأ الصفحة عند 83:7.
        expect(data.index.pageSurahs[587], 82);
        final QuranPageContent page588 = await repository.pageContent(588);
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
        expect(page588.ayahs.first.text, data.text.ayahText(5855));
        expect(page588.juz.first, 30);
        expect(page588.hizb.first, 59);
        expect(page588.halfHizb.first, 118);
        expect(page588.quarter.first, 235);

        // الصفحة 62 تعبر من الجزء 3 إلى الجزء 4 رغم أن الفهرس يسجل 4 للصفحة.
        expect(data.index.pageJuzs[61], 4);
        final QuranPageContent page62 = await repository.pageContent(62);
        expect(page62.surahNumbers, <int>[3]);
        _expectSection(
          page62.sections.single,
          surahNumber: 3,
          firstAyah: 92,
          lastAyah: 100,
        );
        expect(page62.juz.first, 3);
        expect(page62.juz.last, 4);
        expect(page62.hizb.first, 6);
        expect(page62.hizb.last, 7);
        expect(page62.halfHizb.first, 12);
        expect(page62.halfHizb.last, 13);
        expect(page62.quarter.first, 24);
        expect(page62.quarter.last, 25);

        final QuranPageContent page591 = await repository.pageContent(591);
        expect(page591.surahNumbers, <int>[86, 87]);
        expect(page591.hizb.first, 59);
        expect(page591.hizb.last, 60);
        expect(page591.halfHizb.first, 118);
        expect(page591.halfHizb.last, 119);
      },
    );

    test('returns multi-surah pages including 502, 587 and 604', () async {
      final QuranRepository repository = QuranRepository(bundle: bundleWith());
      final QuranData data = await repository.load();

      final QuranPageContent page502 = await repository.pageContent(502);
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
      expect(page502.juz.first, 25);
      expect(page502.juz.last, 26);

      final QuranPageContent page587 = await repository.pageContent(587);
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

      final QuranPageContent page604 = await repository.pageContent(604);
      expect(page604.page, 604);
      expect(page604.surahNumbers, <int>[112, 113, 114]);
      expect(page604.sections.length, 3);
      expect(page604.ayahCount, 15);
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
      expect(
        page604.ayahs.first.text,
        'بِسْمِ ٱللَّهِ ٱلرَّحْمَٰنِ ٱلرَّحِيمِ قُلْ هُوَ ٱللَّهُ أَحَدٌ',
      );
      expect(page604.ayahs.first.text, data.text.ayahText(6222));
      expect(page604.ayahs.last.text, 'مِنَ ٱلْجِنَّةِ وَٱلنَّاسِ');
      expect(page604.ayahs.last.text, data.text.ayahText(6236));
      expect(page604.firstGlobalIndex, 6222);
      expect(page604.lastGlobalIndex, 6236);
      expect(page604.juz.first, 30);
      expect(page604.hizb.first, 60);
      expect(page604.halfHizb.first, 120);
      expect(page604.quarter.first, 240);
    });

    test('rejects invalid page numbers with RangeError', () async {
      final _TestAssetBundle bundle = bundleWith();
      final QuranRepository repository = QuranRepository(bundle: bundle);

      await expectLater(repository.pageContent(0), throwsA(isA<RangeError>()));
      await expectLater(
        repository.pageContent(605),
        throwsA(isA<RangeError>()),
      );

      final QuranPageContent page1 = await repository.pageContent(1);
      expect(page1.page, 1);
      expect(bundle.countFor(QuranRepository.indexAssetPath), 1);
      expect(bundle.countFor(QuranRepository.mapAssetPath), 1);
      expect(bundle.countFor(QuranRepository.textAssetPath), 1);
    });
  });

  group('QuranRepository errors and conflicts', () {
    test(
      'reports the missing asset path when loading any asset fails',
      () async {
        for (final String missingPath in <String>[
          QuranRepository.indexAssetPath,
          QuranRepository.mapAssetPath,
          QuranRepository.textAssetPath,
        ]) {
          final Map<String, String> contents = Map<String, String>.of(
            realAssets,
          )..remove(missingPath);
          final QuranRepository repository = QuranRepository(
            bundle: _TestAssetBundle(contents),
          );

          final FormatException error = await _loadFailure(repository);
          expect(
            error.message,
            contains('تعذر تحميل أصل القرآن $missingPath'),
            reason: 'missing $missingPath',
          );
        }
      },
    );

    test('reports the asset path for malformed asset content', () async {
      final QuranRepository badIndexRepository = QuranRepository(
        bundle: bundleWith(
          overrides: <String, String>{QuranRepository.indexAssetPath: '{'},
        ),
      );
      final FormatException badIndex = await _loadFailure(badIndexRepository);
      expect(badIndex.message, contains('تعذر تحليل فهرس القرآن'));
      expect(badIndex.message, contains(QuranRepository.indexAssetPath));

      final QuranRepository badMapRepository = QuranRepository(
        bundle: bundleWith(
          overrides: <String, String>{QuranRepository.mapAssetPath: '{'},
        ),
      );
      final FormatException badMap = await _loadFailure(badMapRepository);
      expect(badMap.message, contains('تعذر تحليل خريطة الآيات'));
      expect(badMap.message, contains(QuranRepository.mapAssetPath));

      final QuranRepository badTextRepository = QuranRepository(
        bundle: bundleWith(
          overrides: <String, String>{
            QuranRepository.textAssetPath: 'نص غير صالح',
          },
        ),
      );
      final FormatException badText = await _loadFailure(badTextRepository);
      expect(badText.message, contains('تعذر تحليل نص القرآن العثماني'));
      expect(badText.message, contains(QuranRepository.textAssetPath));
    });

    test('rejects text whose ayah structure conflicts with the map', () async {
      final List<String> lines = realAssets[QuranRepository.textAssetPath]!
          .split('\n');
      lines.removeAt(100);
      final String invalidText = '${lines.join('\n')}\n';
      final QuranRepository repository = QuranRepository(
        bundle: bundleWith(
          overrides: <String, String>{
            QuranRepository.textAssetPath: invalidText,
          },
        ),
      );

      final FormatException error = await _loadFailure(repository);
      expect(error.message, contains('تعذر تحليل نص القرآن العثماني'));
      expect(error.message, contains(QuranRepository.textAssetPath));
    });

    test(
      'detects surah count and number conflicts between index and map',
      () async {
        final Map<String, String> contents = Map<String, String>.of(realAssets);
        contents[QuranRepository.indexAssetPath] = _mutateJson(
          realAssets[QuranRepository.indexAssetPath]!,
          (Map<String, Object?> root) {
            _listAtKey(root, 'surahs').removeLast();
          },
        );
        final QuranRepository countRepository = QuranRepository(
          bundle: _TestAssetBundle(contents),
        );
        final FormatException countError = await _loadFailure(countRepository);
        expect(countError.message, contains('تعارض بيانات القرآن'));
        expect(countError.message, contains('113 سورة'));
        expect(countError.message, contains('114 سورة'));
        expect(countError.message, contains(QuranRepository.indexAssetPath));
        expect(countError.message, contains(QuranRepository.mapAssetPath));

        final QuranRepository numberRepository = QuranRepository(
          bundle: bundleWith(
            overrides: <String, String>{
              QuranRepository.indexAssetPath: _mutateJson(
                realAssets[QuranRepository.indexAssetPath]!,
                (Map<String, Object?> root) {
                  final List<Object?> surahs = _listAtKey(root, 'surahs');
                  _mapAt(surahs[0])['number'] = 2;
                },
              ),
            },
          ),
        );
        final FormatException numberError = await _loadFailure(
          numberRepository,
        );
        expect(numberError.message, contains('تعارض بيانات القرآن'));
        expect(numberError.message, contains('السورة 1'));
        expect(numberError.message, contains('تحمل الرقم 2'));
        expect(numberError.message, contains(QuranRepository.indexAssetPath));
        expect(numberError.message, contains(QuranRepository.mapAssetPath));
      },
    );

    test('detects surah ayah-count and start-page conflicts', () async {
      final QuranRepository ayahCountRepository = QuranRepository(
        bundle: bundleWith(
          overrides: <String, String>{
            QuranRepository.indexAssetPath: _mutateJson(
              realAssets[QuranRepository.indexAssetPath]!,
              (Map<String, Object?> root) {
                final List<Object?> surahs = _listAtKey(root, 'surahs');
                _mapAt(surahs[0])['ayahCount'] = 8;
              },
            ),
          },
        ),
      );
      final FormatException ayahCountError = await _loadFailure(
        ayahCountRepository,
      );
      expect(ayahCountError.message, contains('تعارض بيانات القرآن'));
      expect(ayahCountError.message, contains('عدد آيات السورة 1'));
      expect(ayahCountError.message, contains('هو 8'));
      expect(ayahCountError.message, contains('تسجل 7'));
      expect(ayahCountError.message, contains(QuranRepository.indexAssetPath));
      expect(ayahCountError.message, contains(QuranRepository.mapAssetPath));

      final QuranRepository startPageRepository = QuranRepository(
        bundle: bundleWith(
          overrides: <String, String>{
            QuranRepository.indexAssetPath: _mutateJson(
              realAssets[QuranRepository.indexAssetPath]!,
              (Map<String, Object?> root) {
                final List<Object?> surahs = _listAtKey(root, 'surahs');
                _mapAt(surahs[1])['startPage'] = 3;
              },
            ),
          },
        ),
      );
      final FormatException startPageError = await _loadFailure(
        startPageRepository,
      );
      expect(startPageError.message, contains('تعارض بيانات القرآن'));
      expect(startPageError.message, contains('صفحة بداية السورة 2'));
      expect(startPageError.message, contains('هي 3'));
      expect(startPageError.message, contains('تحسبها 2'));
      expect(startPageError.message, contains(QuranRepository.indexAssetPath));
      expect(startPageError.message, contains(QuranRepository.mapAssetPath));
    });

    test('detects page-list length and juz start-page conflicts', () async {
      final QuranRepository pageListRepository = QuranRepository(
        bundle: bundleWith(
          overrides: <String, String>{
            QuranRepository.indexAssetPath: _mutateJson(
              realAssets[QuranRepository.indexAssetPath]!,
              (Map<String, Object?> root) {
                _listAtKey(root, 'pageSurahs').removeLast();
              },
            ),
          },
        ),
      );
      final FormatException pageListError = await _loadFailure(
        pageListRepository,
      );
      expect(pageListError.message, contains('تعارض بيانات القرآن'));
      expect(pageListError.message, contains('pageSurahs'));
      expect(pageListError.message, contains('603'));
      expect(pageListError.message, contains('604'));
      expect(pageListError.message, contains(QuranRepository.indexAssetPath));
      expect(pageListError.message, contains(QuranRepository.mapAssetPath));

      final QuranRepository juzRepository = QuranRepository(
        bundle: bundleWith(
          overrides: <String, String>{
            QuranRepository.indexAssetPath: _mutateJson(
              realAssets[QuranRepository.indexAssetPath]!,
              (Map<String, Object?> root) {
                final List<Object?> juzs = _listAtKey(root, 'juzs');
                _mapAt(juzs[0])['startPage'] = 2;
              },
            ),
          },
        ),
      );
      final FormatException juzError = await _loadFailure(juzRepository);
      expect(juzError.message, contains('تعارض بيانات القرآن'));
      expect(juzError.message, contains('صفحة بداية الجزء 1'));
      expect(juzError.message, contains('هي 2'));
      expect(juzError.message, contains('تحسبها 1'));
      expect(juzError.message, contains(QuranRepository.indexAssetPath));
      expect(juzError.message, contains(QuranRepository.mapAssetPath));
    });
  });
}
