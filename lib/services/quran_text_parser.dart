/// نتيجة تحليل نص القرآن العثماني مع كتلة حقوق Tanzil الأصلية.
class QuranTextParseResult {
  QuranTextParseResult({
    required List<String> ayahs,
    required List<String> copyrightBlockLines,
  }) : ayahs = List<String>.unmodifiable(ayahs),
       copyrightBlockLines = List<String>.unmodifiable(copyrightBlockLines) {
    if (this.ayahs.length != QuranTextParser.expectedAyahCount) {
      throw ArgumentError.value(
        this.ayahs.length,
        'ayahs',
        'Expected ${QuranTextParser.expectedAyahCount} ayat',
      );
    }
    if (this.copyrightBlockLines.length !=
        QuranTextParser.expectedCopyrightBlockLineCount) {
      throw ArgumentError.value(
        this.copyrightBlockLines.length,
        'copyrightBlockLines',
        'Expected ${QuranTextParser.expectedCopyrightBlockLineCount} lines',
      );
    }
  }

  /// نصوص الآيات الستة آلاف ومئتين وست وثلاثين كما وردت حرفيًا في المصدر.
  final List<String> ayahs;

  /// أسطر كتلة حقوق Tanzil الـ28 بعد الآيات، دون حذف أو تعديل.
  final List<String> copyrightBlockLines;

  /// كتلة حقوق Tanzil كاملة بفواصل الأسطر الأصلية.
  String get copyrightBlock => copyrightBlockLines.join('\n');

  /// النص العثماني للآية ذات الرقم العام [globalIndex] من 1 إلى 6236.
  String ayahText(int globalIndex) {
    if (globalIndex < 1 || globalIndex > ayahs.length) {
      throw RangeError.range(globalIndex, 1, ayahs.length, 'globalIndex');
    }
    return ayahs[globalIndex - 1];
  }
}

/// محلل ملف `assets/quran/uthmani.txt` وفق البنية المعتمدة من Tanzil.
///
/// يتوقع 6236 سطر آية غير فارغة، ثم سطرين فارغين، ثم كتلة الحقوق المكونة
/// من 28 سطرًا. تُعاد نصوص الآيات كما هي حرفيًا دون أي تطبيع أو حذف للتشكيل
/// أو العلامات، ولا يُعدّل ملف المصدر.
class QuranTextParser {
  const QuranTextParser();

  static const int expectedAyahCount = 6236;
  static const int expectedBlankLineCount = 2;
  static const int copyrightBlockStartLine = 6239;
  static const int expectedCopyrightBlockLineCount = 28;
  static const int expectedTotalLineCount =
      expectedAyahCount +
      expectedBlankLineCount +
      expectedCopyrightBlockLineCount;

  static const String _copyrightHeader =
      '# PLEASE DO NOT REMOVE OR CHANGE THIS COPYRIGHT BLOCK';

  static const List<String> expectedCopyrightBlockLines = <String>[
    _copyrightHeader,
    '#====================================================================',
    '#',
    '#  Tanzil Quran Text (Uthmani, Version 1.1)',
    '#  Copyright (C) 2007-2026 Tanzil Project',
    '#  License: Creative Commons Attribution 3.0',
    '#',
    '#  This copy of the Quran text is carefully produced, highly ',
    '#  verified and continuously monitored by a group of specialists ',
    '#  at Tanzil Project.',
    '#',
    '#  TERMS OF USE:',
    '#',
    '#  - Permission is granted to copy and distribute verbatim copies ',
    '#    of this text, but CHANGING IT IS NOT ALLOWED.',
    '#',
    '#  - This Quran text can be used in any website or application, ',
    '#    provided that its source (Tanzil Project) is clearly indicated, ',
    '#    and a link is made to tanzil.net to enable users to keep',
    '#    track of changes.',
    '#',
    '#  - This copyright notice shall be included in all verbatim copies ',
    '#    of the text, and shall be reproduced appropriately in all files ',
    '#    derived from or containing substantial portion of this text.',
    '#',
    '#  Please check updates at: http://tanzil.net/updates/',
    '#',
    '#====================================================================',
  ];

  /// يحلل [source] ويعيد الآيات وكتلة الحقوق، أو يرمي [FormatException].
  QuranTextParseResult parse(String source) {
    if (source.isEmpty) {
      throw const FormatException('Quran text source must not be empty');
    }
    if (source.startsWith('\uFEFF')) {
      throw const FormatException('Quran text source must not contain a BOM');
    }
    if (source.contains('\r')) {
      throw const FormatException(
        'Quran text source must use LF line endings without CR',
      );
    }

    final List<String> lines = source.split('\n');
    if (lines.isNotEmpty && lines.last.isEmpty) {
      lines.removeLast();
    }
    if (lines.length != expectedTotalLineCount) {
      throw FormatException(
        'Quran text source must contain $expectedTotalLineCount lines, '
        'got ${lines.length}',
      );
    }

    final List<String> ayahs = lines.sublist(0, expectedAyahCount);
    for (int i = 0; i < ayahs.length; i++) {
      if (ayahs[i].trim().isEmpty) {
        throw FormatException('Ayah line ${i + 1} must not be empty');
      }
    }

    for (int i = 0; i < expectedBlankLineCount; i++) {
      final int lineIndex = expectedAyahCount + i;
      if (lines[lineIndex].isNotEmpty) {
        throw FormatException(
          'Line ${lineIndex + 1} after the ayat must be empty',
        );
      }
    }

    final List<String> copyrightLines = lines.sublist(
      expectedAyahCount + expectedBlankLineCount,
    );
    if (copyrightLines.length != expectedCopyrightBlockLineCount) {
      throw FormatException(
        'Tanzil copyright block must contain '
        '$expectedCopyrightBlockLineCount lines, got ${copyrightLines.length}',
      );
    }
    for (int i = 0; i < expectedCopyrightBlockLines.length; i++) {
      if (copyrightLines[i] != expectedCopyrightBlockLines[i]) {
        throw FormatException(
          'Line ${copyrightBlockStartLine + i} does not match the expected '
          'Tanzil copyright block',
        );
      }
    }

    return QuranTextParseResult(
      ayahs: ayahs,
      copyrightBlockLines: copyrightLines,
    );
  }
}
