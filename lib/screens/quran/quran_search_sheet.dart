import 'package:flutter/services.dart' show rootBundle;
import 'package:material_ui/material_ui.dart';

import '../../l10n/app_strings.dart';
import '../../models/quran_ayah_map.dart';
import '../../services/quran_repository.dart';

const Color _sheetBackground = Color(0xFFF3ECDC);
const Color _cardBackground = Color(0xFFF7F0E2);
const Color _ink = Color(0xFF132A24);
const Color _secondaryInk = Color(0xFF4C5F55);
const Color _gold = Color(0xFF7A5518);

/// بحث نصي دقيق في آيات القرآن الكريم: المطابقة في `clean.txt`
/// مع تجاهل التشكيل وتطبيع الهمزات والألفات، والعرض من النص
/// العثماني المعتمد حرفيًا. يعيد رقم صفحة الآية المختارة.
Future<int?> showQuranSearchSheet(BuildContext context) {
  return showModalBottomSheet<int>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    // تلتين الشاشة بس عشان يبان المصحف فوق الشيت.
    constraints: BoxConstraints(
      maxHeight: MediaQuery.sizeOf(context).height * 2 / 3,
    ),
    backgroundColor: _sheetBackground,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (BuildContext sheetContext) => SizedBox(
      height: MediaQuery.sizeOf(sheetContext).height * 2 / 3,
      child: const _QuranSearchSheet(),
    ),
  );
}

/// تطبيع نص البحث والمطابقة: حذف التشكيل والتطويل، وتوحيد
/// الهمزات والألفات والتاء المربوطة والألف المقصورة.
String quranSearchNormalize(String input) {
  final StringBuffer out = StringBuffer();
  for (final int rune in input.runes) {
    // التشكيل وعلامات الوقف القرآنية والتطويل.
    if ((rune >= 0x064B && rune <= 0x065F) ||
        rune == 0x0670 ||
        (rune >= 0x06D6 && rune <= 0x06ED) ||
        rune == 0x0640) {
      continue;
    }
    switch (rune) {
      case 0x0622: // آ
      case 0x0623: // أ
      case 0x0625: // إ
      case 0x0671: // ٱ
        out.writeCharCode(0x0627); // ا
      case 0x0624: // ؤ
        out.writeCharCode(0x0648); // و
      case 0x0626: // ئ
      case 0x0649: // ى
        out.writeCharCode(0x064A); // ي
      case 0x0629: // ة
        out.writeCharCode(0x0647); // ه
      default:
        out.writeCharCode(rune);
    }
  }
  return out
      .toString()
      .replaceAll(RegExp(r'[^\u0621-\u064A0-9 ]'), ' ')
      .replaceAll(RegExp(r'\s+'), ' ')
      .trim();
}

String _arabicDigits(int value) {
  const String digits = '٠١٢٣٤٥٦٧٨٩';
  return value
      .toString()
      .split('')
      .map((String c) => digits[int.parse(c)])
      .join();
}

class _SearchHit {
  const _SearchHit({
    required this.uthmaniText,
    required this.surahNameAr,
    required this.surahNameEn,
    required this.location,
  });

  final String uthmaniText;
  final String surahNameAr;
  final String surahNameEn;
  final AyahLocation location;
}

class _SearchData {
  const _SearchData({required this.data, required this.normalizedClean});

  final QuranData data;
  final List<String> normalizedClean;
}

class _QuranSearchSheet extends StatefulWidget {
  const _QuranSearchSheet();

  @override
  State<_QuranSearchSheet> createState() => _QuranSearchSheetState();
}

class _QuranSearchSheetState extends State<_QuranSearchSheet> {
  static Future<_SearchData>? _cache;
  static const int _maxResults = 300;

  final TextEditingController _controller = TextEditingController();
  _SearchData? _data;
  List<_SearchHit> _results = const <_SearchHit>[];
  int _totalMatches = 0;
  bool _loading = true;
  bool _failed = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    try {
      _cache ??= _loadData();
      final _SearchData data = await _cache!;
      if (!mounted) return;
      setState(() {
        _data = data;
        _loading = false;
      });
      _search(_controller.text);
    } on Object {
      _cache = null;
      if (!mounted) return;
      setState(() {
        _loading = false;
        _failed = true;
      });
    }
  }

  static Future<_SearchData> _loadData() async {
    final List<Object> loaded = await Future.wait<Object>(<Future<Object>>[
      QuranRepository().load(),
      rootBundle.loadString('assets/quran/clean.txt'),
    ]);
    final QuranData data = loaded[0] as QuranData;
    final List<String> lines = (loaded[1] as String).split('\n');
    if (lines.length < data.ayahCount) {
      throw const FormatException('clean.txt shorter than ayah count');
    }
    final List<String> normalized = <String>[
      for (int i = 0; i < data.ayahCount; i++)
        quranSearchNormalize(lines[i]),
    ];
    return _SearchData(data: data, normalizedClean: normalized);
  }

  void _search(String raw) {
    final _SearchData? data = _data;
    final String query = quranSearchNormalize(raw);
    if (data == null || query.length < 2) {
      setState(() {
        _results = const <_SearchHit>[];
        _totalMatches = 0;
      });
      return;
    }
    final List<_SearchHit> hits = <_SearchHit>[];
    int total = 0;
    for (int i = 0; i < data.normalizedClean.length; i++) {
      if (!data.normalizedClean[i].contains(query)) continue;
      total++;
      if (hits.length >= _maxResults) continue;
      final int globalIndex = i + 1;
      final AyahLocation location = data.data.ayahMap.locate(globalIndex);
      final surah = data.data.index.surahs[location.surahNumber - 1];
      hits.add(
        _SearchHit(
          uthmaniText: data.data.text.ayahText(globalIndex),
          surahNameAr: surah.nameAr,
          surahNameEn: surah.nameEn,
          location: location,
        ),
      );
    }
    setState(() {
      _results = hits;
      _totalMatches = total;
    });
  }

  @override
  Widget build(BuildContext context) {
    final AppStrings strings = AppStrings.of(context);
    final bool isArabic = strings.isArabic;
    final bool hasQuery = quranSearchNormalize(_controller.text).length >= 2;

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Row(
              children: <Widget>[
                Expanded(
                  child: Text(
                    isArabic
                        ? 'البحث في القرآن الكريم'
                        : 'Search the Holy Quran',
                    style: const TextStyle(
                      color: _ink,
                      fontSize: 20,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                IconButton(
                  onPressed: () => Navigator.of(context).pop(),
                  tooltip: strings.close,
                  icon: const Icon(
                    Icons.close_rounded,
                    size: 28,
                    color: _ink,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _controller,
              autofocus: true,
              textDirection: TextDirection.rtl,
              style: const TextStyle(
                color: _ink,
                fontSize: 17,
                fontWeight: FontWeight.w600,
              ),
              cursorColor: _gold,
              decoration: InputDecoration(
                hintText: isArabic
                    ? 'ابحث عن آية أو كلمة قرآنية'
                    : 'Search for an ayah or a Quranic word',
                hintStyle: const TextStyle(color: _secondaryInk),
                prefixIcon: const Icon(Icons.search_rounded, color: _gold),
                suffixIcon: _controller.text.isEmpty
                    ? null
                    : IconButton(
                        onPressed: () {
                          _controller.clear();
                          _search('');
                        },
                        tooltip: isArabic ? 'مسح' : 'Clear',
                        icon: const Icon(
                          Icons.close_rounded,
                          color: _secondaryInk,
                        ),
                      ),
                filled: true,
                fillColor: _cardBackground,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                  borderSide: const BorderSide(color: Color(0xFFA6977C)),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                  borderSide: const BorderSide(color: Color(0xFFA6977C)),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                  borderSide: const BorderSide(color: _gold, width: 1.6),
                ),
              ),
              onChanged: _search,
            ),
            const SizedBox(height: 12),
            Expanded(child: _buildBody(isArabic, hasQuery)),
          ],
        ),
      ),
    );
  }

  Widget _buildBody(bool isArabic, bool hasQuery) {
    if (_loading) {
      return const Center(child: CircularProgressIndicator(color: _gold));
    }
    if (_failed) {
      return Center(
        child: Text(
          isArabic
              ? 'تعذّر تحميل نص البحث، حاول مرة أخرى'
              : 'Could not load the search text, please retry',
          style: const TextStyle(color: _secondaryInk, fontSize: 15),
        ),
      );
    }
    if (!hasQuery) {
      return Center(
        child: Text(
          isArabic
              ? 'اكتب كلمة أو آية للبحث في المصحف الشريف'
              : 'Type a word or an ayah to search the mushaf',
          textAlign: TextAlign.center,
          style: const TextStyle(color: _secondaryInk, fontSize: 16),
        ),
      );
    }
    if (_results.isEmpty) {
      return Center(
        child: Text(
          isArabic
              ? 'لا توجد نتائج مطابقة'
              : 'No matching results',
          style: const TextStyle(color: _secondaryInk, fontSize: 16),
        ),
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Text(
          isArabic
              ? 'عدد النتائج: ${_arabicDigits(_totalMatches)}'
                  '${_totalMatches > _results.length ? ' (تُعرض أول ${_arabicDigits(_results.length)})' : ''}'
              : 'Results: $_totalMatches'
                  '${_totalMatches > _results.length ? ' (showing first ${_results.length})' : ''}',
          style: const TextStyle(
            color: _secondaryInk,
            fontSize: 13,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 6),
        Expanded(
          child: ListView.separated(
            itemCount: _results.length,
            separatorBuilder: (BuildContext context, int index) =>
                const Divider(height: 1, color: Color(0xFFA6977C)),
            itemBuilder: (BuildContext context, int index) {
              final _SearchHit hit = _results[index];
              final AyahLocation loc = hit.location;
              return InkWell(
                onTap: () => Navigator.of(context).pop(loc.page),
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: <Widget>[
                      Text(
                        hit.uthmaniText,
                        textDirection: TextDirection.rtl,
                        style: const TextStyle(
                          color: _ink,
                          fontSize: 21,
                          height: 1.9,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        isArabic
                            ? 'سورة ${hit.surahNameAr} • آية (${_arabicDigits(loc.ayahNumber)}) • صفحة ${_arabicDigits(loc.page)}'
                            : 'Surah ${hit.surahNameEn} • Ayah (${loc.ayahNumber}) • Page ${loc.page}',
                        textDirection:
                            isArabic ? TextDirection.rtl : TextDirection.ltr,
                        style: const TextStyle(
                          color: _gold,
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}
