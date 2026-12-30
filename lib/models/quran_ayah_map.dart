import 'dart:convert';

/// حدود سورة واحدة في خريطة الآيات المعتمدة.
class QuranSurahBoundary {
  const QuranSurahBoundary({
    required this.number,
    required this.ayahCount,
    required this.startGlobalIndex,
  });

  final int number;
  final int ayahCount;
  final int startGlobalIndex;

  int get endGlobalIndex => startGlobalIndex + ayahCount - 1;
}

/// نطاق وحدات متتالية (جزء أو حزب أو ربع...) داخل صفحة واحدة.
class QuranUnitRange {
  const QuranUnitRange({required this.first, required this.last})
    : assert(first <= last);

  final int first;
  final int last;

  bool get isSingle => first == last;

  int get count => last - first + 1;

  bool contains(int value) => value >= first && value <= last;
}

/// بيانات مصدر خريطة الآيات المحفوظة داخل ملف الخريطة.
class QuranMapSource {
  const QuranMapSource({
    required this.title,
    required this.url,
    required this.version,
    required this.copyright,
    required this.license,
    required this.retrievedAt,
    required this.byteLength,
    required this.sha256,
  });

  final String title;
  final String url;
  final String version;
  final String copyright;
  final String license;
  final String retrievedAt;
  final int byteLength;
  final String sha256;

  factory QuranMapSource.fromJson(Object? value) {
    const String path = r'$.source';
    final Map<String, Object?> json = _jsonMap(value, path);
    final int byteLength = _requiredInt(json, 'byteLength', path);
    if (byteLength <= 0) {
      throw const FormatException('$path.byteLength must be positive');
    }
    final String sha256 = _requiredString(json, 'sha256', path);
    if (!RegExp(r'^[0-9a-f]{64}$').hasMatch(sha256)) {
      throw const FormatException(
        r'$.source.sha256 must be a 64-character lowercase hex string',
      );
    }

    return QuranMapSource(
      title: _requiredNonEmptyString(json, 'title', path),
      url: _requiredNonEmptyString(json, 'url', path),
      version: _requiredNonEmptyString(json, 'version', path),
      copyright: _requiredNonEmptyString(json, 'copyright', path),
      license: _requiredNonEmptyString(json, 'license', path),
      retrievedAt: _requiredNonEmptyString(json, 'retrievedAt', path),
      byteLength: byteLength,
      sha256: sha256,
    );
  }
}

/// موضع آية واحدة ومشتقاتها المكانية من خريطة الآيات.
class AyahLocation {
  const AyahLocation({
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

/// خريطة الآيات القرآنية المشتقة من حدود Tanzil Metadata المعتمدة.
///
/// يستخدم الرقم العام للآية من 1 إلى 6236 مفتاحًا موحدًا، ويشتق منه موضع
/// السورة والآية والصفحة والجزء والربع والحزب ونصف الحزب. لا يعتمد هذا
/// النموذج على بيانات الصفحات المختصرة في الفهرس الحالي.
class QuranAyahMap {
  QuranAyahMap._({
    required this.schemaVersion,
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
  }) : _surahStartGlobalIndex = List<int>.unmodifiable(<int>[
         for (final QuranSurahBoundary surah in surahs) surah.startGlobalIndex,
       ]);

  static const int supportedSchemaVersion = 1;
  static const int expectedAyahCount = 6236;
  static const int expectedSurahCount = 114;
  static const int expectedPageCount = 604;
  static const int expectedJuzCount = 30;
  static const int expectedQuarterCount = 240;
  static const int expectedHizbCount = 60;
  static const int expectedHalfHizbCount = 120;
  static const int _quartersPerJuz = 8;

  final int schemaVersion;
  final QuranMapSource source;
  final int ayahCount;
  final int surahCount;
  final int pageCount;
  final int juzCount;
  final int quarterCount;
  final int hizbCount;
  final int halfHizbCount;

  final List<QuranSurahBoundary> surahs;

  /// القيمة عند الفهرس `page - 1` هي الرقم العام لأول آية في الصفحة.
  final List<int> pageStartGlobalIndex;

  /// القيمة عند الفهرس `juz - 1` هي الرقم العام لأول آية في الجزء.
  final List<int> juzStartGlobalIndex;

  /// القيمة عند الفهرس `quarter - 1` هي الرقم العام لأول آية في الربع.
  final List<int> quarterStartGlobalIndex;

  final List<int> _surahStartGlobalIndex;

  factory QuranAyahMap.fromJson(String source) {
    final Object? decoded = jsonDecode(source);
    final Map<String, Object?> json = _jsonMap(decoded, r'$');

    final int schemaVersion = _requiredInt(json, 'schemaVersion', r'$');
    if (schemaVersion != supportedSchemaVersion) {
      throw FormatException(
        '\$.schemaVersion must be $supportedSchemaVersion, got $schemaVersion',
      );
    }

    final QuranMapSource sourceInfo = QuranMapSource.fromJson(json['source']);
    final int ayahCount = _requiredExpectedInt(
      json,
      'ayahCount',
      expectedAyahCount,
      r'$',
    );
    final int surahCount = _requiredExpectedInt(
      json,
      'surahCount',
      expectedSurahCount,
      r'$',
    );
    final int pageCount = _requiredExpectedInt(
      json,
      'pageCount',
      expectedPageCount,
      r'$',
    );
    final int juzCount = _requiredExpectedInt(
      json,
      'juzCount',
      expectedJuzCount,
      r'$',
    );
    final int quarterCount = _requiredExpectedInt(
      json,
      'quarterCount',
      expectedQuarterCount,
      r'$',
    );
    final int hizbCount = _requiredExpectedInt(
      json,
      'hizbCount',
      expectedHizbCount,
      r'$',
    );
    final int halfHizbCount = _requiredExpectedInt(
      json,
      'halfHizbCount',
      expectedHalfHizbCount,
      r'$',
    );

    final List<QuranSurahBoundary> surahs = _parseSurahs(
      json['surahs'],
      surahCount: surahCount,
      ayahCount: ayahCount,
    );

    final List<int> pageStarts = _requiredIntList(
      json,
      'pageStartGlobalIndex',
      pageCount,
      r'$',
    );
    _validateBoundaryStarts(pageStarts, 'pageStartGlobalIndex', ayahCount);

    final List<int> juzStarts = _requiredIntList(
      json,
      'juzStartGlobalIndex',
      juzCount,
      r'$',
    );
    _validateBoundaryStarts(juzStarts, 'juzStartGlobalIndex', ayahCount);

    final List<int> quarterStarts = _requiredIntList(
      json,
      'quarterStartGlobalIndex',
      quarterCount,
      r'$',
    );
    _validateBoundaryStarts(
      quarterStarts,
      'quarterStartGlobalIndex',
      ayahCount,
    );

    for (int i = 0; i < juzStarts.length; i++) {
      final int quarterStart = quarterStarts[i * _quartersPerJuz];
      if (juzStarts[i] != quarterStart) {
        throw FormatException(
          '\$.juzStartGlobalIndex[$i] (${juzStarts[i]}) must match '
          'quarter ${i * _quartersPerJuz + 1} start ($quarterStart)',
        );
      }
    }

    return QuranAyahMap._(
      schemaVersion: schemaVersion,
      source: sourceInfo,
      ayahCount: ayahCount,
      surahCount: surahCount,
      pageCount: pageCount,
      juzCount: juzCount,
      quarterCount: quarterCount,
      hizbCount: hizbCount,
      halfHizbCount: halfHizbCount,
      surahs: surahs,
      pageStartGlobalIndex: pageStarts,
      juzStartGlobalIndex: juzStarts,
      quarterStartGlobalIndex: quarterStarts,
    );
  }

  /// موضع الآية ذات الرقم العام [globalIndex].
  AyahLocation locate(int globalIndex) {
    _checkGlobalIndex(globalIndex);
    final int surahIndex = _unitNumber(_surahStartGlobalIndex, globalIndex);
    final QuranSurahBoundary surah = surahs[surahIndex - 1];
    final int quarter = _unitNumber(quarterStartGlobalIndex, globalIndex);

    return AyahLocation(
      globalIndex: globalIndex,
      surahNumber: surah.number,
      ayahNumber: globalIndex - surah.startGlobalIndex + 1,
      page: _unitNumber(pageStartGlobalIndex, globalIndex),
      juz: _unitNumber(juzStartGlobalIndex, globalIndex),
      quarter: quarter,
      hizb: ((quarter - 1) ~/ 4) + 1,
      halfHizb: ((quarter - 1) ~/ 2) + 1,
    );
  }

  /// بداية الصفحة [page] بالرقم العام للآية.
  int startOfPage(int page) {
    _checkPage(page);
    return pageStartGlobalIndex[page - 1];
  }

  /// نهاية الصفحة [page] بالرقم العام للآية.
  int endOfPage(int page) {
    _checkPage(page);
    return page == pageCount ? ayahCount : pageStartGlobalIndex[page] - 1;
  }

  /// رقم الصفحة التي تقع فيها الآية ذات الرقم العام [globalIndex].
  int pageOfGlobalIndex(int globalIndex) {
    _checkGlobalIndex(globalIndex);
    return _unitNumber(pageStartGlobalIndex, globalIndex);
  }

  /// سجل السورة ذات الرقم [surahNumber].
  QuranSurahBoundary surahByNumber(int surahNumber) {
    if (surahNumber < 1 || surahNumber > surahCount) {
      throw RangeError.range(surahNumber, 1, surahCount, 'surahNumber');
    }
    return surahs[surahNumber - 1];
  }

  /// الرقم العام لأول آية في السورة [surahNumber].
  int startOfSurah(int surahNumber) {
    return surahByNumber(surahNumber).startGlobalIndex;
  }

  /// صفحة بداية السورة [surahNumber].
  int pageOfSurah(int surahNumber) {
    return pageOfGlobalIndex(startOfSurah(surahNumber));
  }

  /// نطاق أرقام الأجزاء التي تمتد عليها الصفحة [page].
  QuranUnitRange juzRangeOfPage(int page) {
    final AyahLocation first = locate(startOfPage(page));
    final AyahLocation last = locate(endOfPage(page));
    return QuranUnitRange(first: first.juz, last: last.juz);
  }

  /// نطاق أرقام الأحزاب التي تمتد عليها الصفحة [page].
  QuranUnitRange hizbRangeOfPage(int page) {
    final AyahLocation first = locate(startOfPage(page));
    final AyahLocation last = locate(endOfPage(page));
    return QuranUnitRange(first: first.hizb, last: last.hizb);
  }

  /// نطاق أرقام أنصاف الأحزاب التي تمتد عليها الصفحة [page].
  QuranUnitRange halfHizbRangeOfPage(int page) {
    final AyahLocation first = locate(startOfPage(page));
    final AyahLocation last = locate(endOfPage(page));
    return QuranUnitRange(first: first.halfHizb, last: last.halfHizb);
  }

  /// نطاق أرقام الأرباع التي تمتد عليها الصفحة [page].
  QuranUnitRange quarterRangeOfPage(int page) {
    final AyahLocation first = locate(startOfPage(page));
    final AyahLocation last = locate(endOfPage(page));
    return QuranUnitRange(first: first.quarter, last: last.quarter);
  }

  void _checkGlobalIndex(int globalIndex) {
    if (globalIndex < 1 || globalIndex > ayahCount) {
      throw RangeError.range(globalIndex, 1, ayahCount, 'globalIndex');
    }
  }

  void _checkPage(int page) {
    if (page < 1 || page > pageCount) {
      throw RangeError.range(page, 1, pageCount, 'page');
    }
  }
}

List<QuranSurahBoundary> _parseSurahs(
  Object? value, {
  required int surahCount,
  required int ayahCount,
}) {
  if (value is! List<Object?>) {
    throw const FormatException(r'$.surahs must be an array');
  }
  if (value.length != surahCount) {
    throw FormatException(
      '\$.surahs must contain $surahCount items, got ${value.length}',
    );
  }

  final List<QuranSurahBoundary> result = <QuranSurahBoundary>[];
  int expectedStart = 1;
  for (int i = 0; i < value.length; i++) {
    final String path = r'$.surahs[' + '$i]';
    final Map<String, Object?> json = _jsonMap(value[i], path);
    final int number = _requiredInt(json, 'number', path);
    final int ayahInSurah = _requiredInt(json, 'ayahCount', path);
    final int startGlobalIndex = _requiredInt(json, 'startGlobalIndex', path);

    if (number != i + 1) {
      throw FormatException('$path.number must be ${i + 1}, got $number');
    }
    if (ayahInSurah <= 0) {
      throw FormatException('$path.ayahCount must be positive');
    }
    if (startGlobalIndex != expectedStart) {
      throw FormatException(
        '$path.startGlobalIndex must be $expectedStart, got $startGlobalIndex',
      );
    }

    result.add(
      QuranSurahBoundary(
        number: number,
        ayahCount: ayahInSurah,
        startGlobalIndex: startGlobalIndex,
      ),
    );
    expectedStart += ayahInSurah;
  }

  if (expectedStart - 1 != ayahCount) {
    throw FormatException(
      '\$.surahs total ayahCount must be $ayahCount, got ${expectedStart - 1}',
    );
  }

  return List<QuranSurahBoundary>.unmodifiable(result);
}

List<int> _requiredIntList(
  Map<String, Object?> json,
  String key,
  int expectedLength,
  String path,
) {
  final Object? value = json[key];
  if (value is! List<Object?>) {
    throw FormatException('$path.$key must be an array');
  }
  if (value.length != expectedLength) {
    throw FormatException(
      '$path.$key must contain $expectedLength items, got ${value.length}',
    );
  }

  final List<int> result = <int>[];
  for (int i = 0; i < value.length; i++) {
    final Object? item = value[i];
    if (item is! int) {
      throw FormatException('$path.$key[$i] must be an integer');
    }
    result.add(item);
  }
  return List<int>.unmodifiable(result);
}

void _validateBoundaryStarts(List<int> starts, String name, int ayahCount) {
  if (starts.isEmpty || starts.first != 1) {
    throw FormatException(r'$.' + '$name must start at global index 1');
  }
  for (int i = 1; i < starts.length; i++) {
    if (starts[i] <= starts[i - 1]) {
      throw FormatException(
        r'$.' + '$name[$i] must be greater than ${name}[${i - 1}]',
      );
    }
  }
  if (starts.last > ayahCount) {
    throw FormatException(
      r'$.' + '$name last value ${starts.last} exceeds ayahCount $ayahCount',
    );
  }
}

int _requiredExpectedInt(
  Map<String, Object?> json,
  String key,
  int expected,
  String path,
) {
  final int value = _requiredInt(json, key, path);
  if (value != expected) {
    throw FormatException('$path.$key must be $expected, got $value');
  }
  return value;
}

Map<String, Object?> _jsonMap(Object? value, String path) {
  if (value is! Map<Object?, Object?>) {
    throw FormatException('$path must be an object');
  }
  final Map<String, Object?> result = <String, Object?>{};
  for (final MapEntry<Object?, Object?> entry in value.entries) {
    final Object? key = entry.key;
    if (key is! String) {
      throw FormatException('$path contains a non-string key');
    }
    result[key] = entry.value;
  }
  return result;
}

int _requiredInt(Map<String, Object?> json, String key, String path) {
  final Object? value = json[key];
  if (value is! int) {
    throw FormatException('$path.$key must be an integer');
  }
  return value;
}

String _requiredString(Map<String, Object?> json, String key, String path) {
  final Object? value = json[key];
  if (value is! String) {
    throw FormatException('$path.$key must be a string');
  }
  return value;
}

String _requiredNonEmptyString(
  Map<String, Object?> json,
  String key,
  String path,
) {
  final String value = _requiredString(json, key, path);
  if (value.trim().isEmpty) {
    throw FormatException('$path.$key must not be empty');
  }
  return value;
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
