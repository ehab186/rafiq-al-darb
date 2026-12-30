import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:rafiq_al_darb/services/quran_text_parser.dart';

String _withLines(String source, void Function(List<String> lines) mutate) {
  final List<String> lines = source.split('\n');
  expect(lines.last, isEmpty);
  lines.removeLast();
  mutate(lines);
  return '${lines.join('\n')}\n';
}

void _expectInvalid(String source, String messagePart) {
  expect(
    () => const QuranTextParser().parse(source),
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
  late String source;
  late List<String> sourceLines;
  late QuranTextParseResult parsed;

  setUpAll(() {
    source = File('assets/quran/uthmani.txt').readAsStringSync();
    sourceLines = source.split('\n');
    expect(sourceLines.last, isEmpty);
    sourceLines.removeLast();
    parsed = const QuranTextParser().parse(source);
  });

  group('QuranTextParser', () {
    test('parses the approved 6236 ayah lines and metadata structure', () {
      expect(QuranTextParser.expectedAyahCount, 6236);
      expect(QuranTextParser.expectedBlankLineCount, 2);
      expect(QuranTextParser.copyrightBlockStartLine, 6239);
      expect(QuranTextParser.expectedCopyrightBlockLineCount, 28);
      expect(QuranTextParser.expectedTotalLineCount, 6266);

      expect(sourceLines.length, 6266);
      expect(parsed.ayahs.length, 6236);
      expect(parsed.copyrightBlockLines.length, 28);
      expect(sourceLines[6236], isEmpty);
      expect(sourceLines[6237], isEmpty);
      expect(sourceLines.first, 'بِسْمِ ٱللَّهِ ٱلرَّحْمَٰنِ ٱلرَّحِيمِ');
      expect(sourceLines[6235], 'مِنَ ٱلْجِنَّةِ وَٱلنَّاسِ');
    });

    test('preserves the Tanzil copyright block without deletion or change', () {
      expect(
        parsed.copyrightBlockLines,
        QuranTextParser.expectedCopyrightBlockLines,
      );
      expect(
        parsed.copyrightBlockLines.first,
        '# PLEASE DO NOT REMOVE OR CHANGE THIS COPYRIGHT BLOCK',
      );
      expect(
        parsed.copyrightBlockLines[3],
        '#  Tanzil Quran Text (Uthmani, Version 1.1)',
      );
      expect(
        parsed.copyrightBlockLines.last,
        '#====================================================================',
      );
      expect(parsed.copyrightBlock, sourceLines.sublist(6238).join('\n'));
      expect(source.contains(parsed.copyrightBlock), isTrue);
    });

    test('returns every ayah literally in source order', () {
      expect(parsed.ayahs.join('\n'), sourceLines.sublist(0, 6236).join('\n'));

      for (int i = 0; i < 6236; i++) {
        expect(
          parsed.ayahs[i],
          sourceLines[i],
          reason: 'ayah global index ${i + 1}',
        );
        expect(parsed.ayahs[i].trim().isEmpty, isFalse);
      }

      expect(parsed.ayahText(1), 'بِسْمِ ٱللَّهِ ٱلرَّحْمَٰنِ ٱلرَّحِيمِ');
      expect(parsed.ayahText(6236), 'مِنَ ٱلْجِنَّةِ وَٱلنَّاسِ');
      expect(parsed.ayahs.first, parsed.ayahText(1));
      expect(parsed.ayahs.last, parsed.ayahText(6236));
      expect(() => parsed.ayahText(0), throwsRangeError);
      expect(() => parsed.ayahText(6237), throwsRangeError);
    });

    test('preserves basmala cases exactly as found in the source', () {
      expect(parsed.ayahText(1), 'بِسْمِ ٱللَّهِ ٱلرَّحْمَٰنِ ٱلرَّحِيمِ');
      expect(
        parsed.ayahText(1236),
        'بَرَآءَةٌ مِّنَ ٱللَّهِ وَرَسُولِهِۦٓ إِلَى ٱلَّذِينَ عَٰهَدتُّم مِّنَ ٱلْمُشْرِكِينَ',
      );
      expect(parsed.ayahText(1236).startsWith('بِسْمِ'), isFalse);
      expect(
        parsed.ayahText(6099),
        'بِّسْمِ ٱللَّهِ ٱلرَّحْمَٰنِ ٱلرَّحِيمِ وَٱلتِّينِ وَٱلزَّيْتُونِ',
      );
      expect(
        parsed.ayahText(6126),
        'بِّسْمِ ٱللَّهِ ٱلرَّحْمَٰنِ ٱلرَّحِيمِ إِنَّآ أَنزَلْنَٰهُ فِى لَيْلَةِ ٱلْقَدْرِ',
      );
      expect(
        parsed.ayahText(6222),
        'بِسْمِ ٱللَّهِ ٱلرَّحْمَٰنِ ٱلرَّحِيمِ قُلْ هُوَ ٱللَّهُ أَحَدٌ',
      );
      expect(
        parsed.ayahText(6226),
        'بِسْمِ ٱللَّهِ ٱلرَّحْمَٰنِ ٱلرَّحِيمِ قُلْ أَعُوذُ بِرَبِّ ٱلْفَلَقِ',
      );
      expect(
        parsed.ayahText(6231),
        'بِسْمِ ٱللَّهِ ٱلرَّحْمَٰنِ ٱلرَّحِيمِ قُلْ أَعُوذُ بِرَبِّ ٱلنَّاسِ',
      );
    });

    test('rejects empty files, BOM and non-LF line endings', () {
      _expectInvalid('', 'must not be empty');
      _expectInvalid('\uFEFF$source', 'BOM');
      _expectInvalid(source.replaceAll('\n', '\r\n'), 'LF line endings');
    });

    test('rejects incomplete, truncated and extra files', () {
      _expectInvalid(
        _withLines(source, (List<String> lines) {
          lines.removeLast();
        }),
        'must contain 6266 lines',
      );
      _expectInvalid(
        _withLines(source, (List<String> lines) {
          lines.removeRange(6238, lines.length);
        }),
        'must contain 6266 lines',
      );
      _expectInvalid(
        _withLines(source, (List<String> lines) {
          lines.insert(6236, 'سطر زائد');
        }),
        'must contain 6266 lines',
      );
      _expectInvalid('$source\n', 'must contain 6266 lines');
      _expectInvalid(
        _withLines(source, (List<String> lines) {
          lines.add('سطر زائد');
        }),
        'must contain 6266 lines',
      );
      _expectInvalid(
        sourceLines.sublist(0, 6000).join('\n'),
        'must contain 6266 lines',
      );
    });

    test('rejects empty or whitespace ayah lines within 1..6236', () {
      _expectInvalid(
        _withLines(source, (List<String> lines) {
          lines[99] = '';
        }),
        'Ayah line 100 must not be empty',
      );
      _expectInvalid(
        _withLines(source, (List<String> lines) {
          lines[999] = '   ';
        }),
        'Ayah line 1000 must not be empty',
      );
      _expectInvalid(
        _withLines(source, (List<String> lines) {
          lines[0] = '';
        }),
        'Ayah line 1 must not be empty',
      );
      _expectInvalid(
        _withLines(source, (List<String> lines) {
          lines[6235] = ' ';
        }),
        'Ayah line 6236 must not be empty',
      );
    });

    test('requires exactly two empty separator lines after the ayat', () {
      _expectInvalid(
        _withLines(source, (List<String> lines) {
          lines[6236] = 'نص في السطر الفاصل';
        }),
        'Line 6237 after the ayat must be empty',
      );
      _expectInvalid(
        _withLines(source, (List<String> lines) {
          lines[6237] = 'نص في السطر الفاصل';
        }),
        'Line 6238 after the ayat must be empty',
      );
    });

    test('rejects a missing or modified Tanzil copyright block', () {
      _expectInvalid(
        _withLines(source, (List<String> lines) {
          lines[6238] = '# PLEASE DO NOT REMOVE THIS BLOCK';
        }),
        'Line 6239 does not match the expected Tanzil copyright block',
      );
      _expectInvalid(
        _withLines(source, (List<String> lines) {
          lines[6242] = lines[6242].replaceAll('2026', '2025');
        }),
        'Line 6243 does not match the expected Tanzil copyright block',
      );
      _expectInvalid(
        _withLines(source, (List<String> lines) {
          lines[6247] = lines[6247].replaceFirst('Tanzil', 'Tanzil!');
        }),
        'Line 6248 does not match the expected Tanzil copyright block',
      );
      _expectInvalid(
        _withLines(source, (List<String> lines) {
          lines[6265] = '#===================================================================';
        }),
        'Line 6266 does not match the expected Tanzil copyright block',
      );
      _expectInvalid(
        _withLines(source, (List<String> lines) {
          lines.removeAt(6239);
        }),
        'must contain 6266 lines',
      );
    });

    test('rejects invalid direct parse-result construction', () {
      expect(
        () => QuranTextParseResult(
          ayahs: parsed.ayahs.sublist(0, 6235),
          copyrightBlockLines: parsed.copyrightBlockLines,
        ),
        throwsArgumentError,
      );
      expect(
        () => QuranTextParseResult(
          ayahs: parsed.ayahs,
          copyrightBlockLines: parsed.copyrightBlockLines.sublist(0, 27),
        ),
        throwsArgumentError,
      );
    });
  });
}
