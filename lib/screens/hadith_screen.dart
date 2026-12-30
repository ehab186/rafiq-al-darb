import 'dart:async';
import 'dart:convert';

import 'package:flutter/services.dart'
    show
        Clipboard,
        ClipboardData,
        FilteringTextInputFormatter,
        TextInputFormatter,
        rootBundle;
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../l10n/app_strings.dart';
import '../services/adhkar_share_service.dart';
import '../theme/app_colors.dart';

/// كتاب حديث واحد في قسم «الحديث النبوي الشريف».
class HadithBook {
  const HadithBook({
    required this.id,
    required this.title,
    required this.author,
    required this.description,
    required this.asset,
    required this.hadithCount,
    required this.chapterCount,
    required this.color,
  });

  final String id;
  final String title;
  final String author;
  final String description;
  final String asset;
  final int hadithCount;
  final int chapterCount;
  final Color color;
}

const List<HadithBook> hadithBooks = <HadithBook>[
  HadithBook(
    id: 'muslim',
    title: 'صحيح مسلم',
    author: 'الإمام مسلم بن الحجاج النيسابوري',
    description:
        'المسند الصحيح المختصر، يضم سبعة وخمسين كتابًا وبابًا مسندًا كاملًا.',
    asset: 'assets/hadith/muslim.json',
    hadithCount: 7459,
    chapterCount: 57,
    color: Color(0xFF2E6C9E),
  ),
  HadithBook(
    id: 'bukhari',
    title: 'صحيح البخاري',
    author: 'الإمام محمد بن إسماعيل البخاري',
    description: 'أصح كتاب بعد القرآن الكريم، يضم سبعة وتسعين كتابًا وبابًا مسندًا كاملًا.',
    asset: 'assets/hadith/bukhari.json',
    hadithCount: 7277,
    chapterCount: 97,
    color: Color(0xFFA85A44),
  ),
  HadithBook(
    id: 'nawawi40',
    title: 'الأربعون النووية كاملة',
    author: 'الإمام يحيى بن شرف النووي',
    description:
        'اثنان وأربعون حديثًا جامعًا لأصول الدين ومكارم الأخلاق، مع الشرح والفوائد المستفيدة.',
    asset: 'assets/hadith/nawawi40.json',
    hadithCount: 42,
    chapterCount: 1,
    color: Color(0xFF2E7D5B),
  ),
];

HadithBook? hadithBookById(String? id) {
  for (final HadithBook book in hadithBooks) {
    if (book.id == id) return book;
  }
  return null;
}

class HadithChapter {
  const HadithChapter({
    required this.id,
    required this.title,
    required this.first,
    required this.last,
    required this.count,
  });

  final int id;
  final String title;
  final int first;
  final int last;
  final int count;
}

class HadithItem {
  const HadithItem({
    required this.number,
    required this.chapterId,
    required this.text,
    this.sharh,
  });

  final int number;
  final int chapterId;
  final String text;
  final String? sharh;
}

class HadithBookData {
  const HadithBookData({required this.chapters, required this.hadiths});

  final List<HadithChapter> chapters;
  final List<HadithItem> hadiths;
}

/// تحميل بيانات الكتب المدمجة مع تخزين مؤقت في الذاكرة.
abstract final class HadithData {
  static final Map<String, HadithBookData> _cache =
      <String, HadithBookData>{};

  static Future<HadithBookData> load(HadithBook book) async {
    final HadithBookData? cached = _cache[book.id];
    if (cached != null) return cached;
    final String raw = await rootBundle.loadString(book.asset);
    final Map<String, dynamic> json =
        jsonDecode(raw) as Map<String, dynamic>;
    final List<HadithChapter> chapters = <HadithChapter>[
      for (final dynamic c in json['chapters'] as List<dynamic>)
        HadithChapter(
          id: (c as Map<String, dynamic>)['id'] as int,
          title: c['title'] as String,
          first: c['first'] as int,
          last: c['last'] as int,
          count: c['count'] as int,
        ),
    ];
    final List<HadithItem> hadiths = <HadithItem>[
      for (final dynamic h in json['hadiths'] as List<dynamic>)
        HadithItem(
          number: (h as Map<String, dynamic>)['n'] as int,
          chapterId: h['c'] as int,
          text: h['t'] as String,
          sharh: h['s'] as String?,
        ),
    ];
    final HadithBookData data =
        HadithBookData(chapters: chapters, hadiths: hadiths);
    _cache[book.id] = data;
    return data;
  }
}

String hadithNumber(int value, bool ar) {
  if (!ar) return value.toString();
  const List<String> digits = <String>[
    '٠', '١', '٢', '٣', '٤', '٥', '٦', '٧', '٨', '٩',
  ];
  return value
      .toString()
      .split('')
      .map((String d) => digits[int.parse(d)])
      .join();
}

/// إزالة التشكيل من النص المشكّل أصلًا في المصدر.
String stripTashkeel(String text) {
  return text.replaceAll(RegExp(r'[\u064B-\u065F\u0670]'), '');
}

String normalizeArabic(String text) {
  return stripTashkeel(text)
      .replaceAll(RegExp(r'[إأآ]'), 'ا')
      .replaceAll('ى', 'ي')
      .replaceAll('ة', 'ه')
      .trim();
}

/// حفظ آخر موضع قراءة حديث: الكتاب والباب ورقم الحديث.
Future<void> saveHadithLastRead(
  String bookId,
  int chapterId,
  int hadithNumber,
) async {
  final SharedPreferences prefs = await SharedPreferences.getInstance();
  await prefs.setString('hadith_last_book', bookId);
  await prefs.setInt('hadith_last_chapter', chapterId);
  await prefs.setInt('hadith_last_number', hadithNumber);
}

/// قسم «الحديث النبوي الشريف»: أمهات كتب الحديث المعتمدة،
/// ومتابعة قراءة الحديث، وبحث في الكتب والأحاديث.
class HadithScreen extends StatefulWidget {
  const HadithScreen({super.key, this.initialBookId, this.resumeLast = false});

  /// كتاب يفتح مباشرة (من الأمر الصوتي باسمه).
  final String? initialBookId;

  /// استئناف آخر قراءة مباشرة (من الأمر الصوتي).
  final bool resumeLast;

  @override
  State<HadithScreen> createState() => _HadithScreenState();
}

class _HadithScreenState extends State<HadithScreen> {
  String _query = '';
  bool _searching = false;
  List<_SearchHit> _hits = <_SearchHit>[];
  String? _lastBookId;
  int _lastChapterId = 0;
  int _lastNumber = 0;
  bool _openedInitial = false;

  @override
  void initState() {
    super.initState();
    unawaited(_loadLast());
  }

  Future<void> _loadLast() async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    if (!mounted) return;
    setState(() {
      _lastBookId = prefs.getString('hadith_last_book');
      _lastChapterId = prefs.getInt('hadith_last_chapter') ?? 0;
      _lastNumber = prefs.getInt('hadith_last_number') ?? 0;
    });
    if (_openedInitial) return;
    _openedInitial = true;
    if (widget.resumeLast && _lastBookId != null) {
      unawaited(_resume());
    } else if (widget.initialBookId != null) {
      final HadithBook? book = hadithBookById(widget.initialBookId);
      if (book != null) unawaited(_openBook(book));
    }
  }

  Future<void> _resume() async {
    final HadithBook? book = hadithBookById(_lastBookId);
    if (book == null || !mounted) return;
    final HadithBookData data = await HadithData.load(book);
    if (!mounted) return;
    HadithChapter chapter = data.chapters.first;
    for (final HadithChapter c in data.chapters) {
      if (c.id == _lastChapterId) chapter = c;
    }
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => HadithChapterScreen(
          book: book,
          data: data,
          chapter: chapter,
          initialHadithNumber: _lastNumber,
        ),
      ),
    );
    unawaited(_loadLast());
  }

  Future<void> _openBook(HadithBook book) async {
    if (book.id == 'nawawi40') {
      final HadithBookData data = await HadithData.load(book);
      if (!mounted) return;
      await Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => HadithChapterScreen(
            book: book,
            data: data,
            chapter: data.chapters.first,
            isNawawi: true,
          ),
        ),
      );
    } else {
      await Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => HadithChaptersScreen(book: book),
        ),
      );
    }
    unawaited(_loadLast());
  }

  Future<void> _search(String query) async {
    setState(() {
      _query = query;
      _hits = <_SearchHit>[];
    });
    final String q = normalizeArabic(query);
    if (q.length < 3) return;
    setState(() => _searching = true);
    final List<_SearchHit> hits = <_SearchHit>[];
    for (final HadithBook book in hadithBooks) {
      final HadithBookData data = await HadithData.load(book);
      for (final HadithItem h in data.hadiths) {
        if (normalizeArabic(h.text).contains(q)) {
          hits.add(_SearchHit(book: book, data: data, hadith: h));
          if (hits.length >= 60) break;
        }
      }
      if (hits.length >= 60) break;
    }
    if (!mounted) return;
    setState(() {
      _searching = false;
      _hits = hits;
    });
  }

  @override
  Widget build(BuildContext context) {
    final bool ar = AppStrings.of(context).isArabic;
    final bool dark = Theme.of(context).brightness == Brightness.dark;
    final Color bg = dark ? AppColors.deepGreen : const Color(0xFFF7F0E2);
    final Color title = dark ? AppColors.cream : const Color(0xFF1D3A4D);
    final HadithBook? lastBook = hadithBookById(_lastBookId);
    final String q = normalizeArabic(_query);
    final List<HadithBook> books = hadithBooks
        .where(
          (HadithBook b) =>
              q.length < 3 ||
              normalizeArabic(b.title).contains(q) ||
              normalizeArabic(b.author).contains(q),
        )
        .toList();

    return Scaffold(
      backgroundColor: bg,
      appBar: AppBar(
        backgroundColor: bg,
        foregroundColor: title,
        elevation: 0,
        title: Row(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            const Icon(Icons.article_rounded, color: Color(0xFFA85A44)),
            const SizedBox(width: 8),
            Text(
              ar ? 'الحديث النبوي الشريف' : 'Prophetic Hadith',
              style: const TextStyle(fontSize: 23, fontWeight: FontWeight.bold),
            ),
          ],
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(14, 6, 14, 24),
        children: <Widget>[
          TextField(
            onChanged: (String v) => unawaited(_search(v)),
            decoration: InputDecoration(
              hintText: ar
                  ? 'ابحث عن كتاب أو حديث'
                  : 'Search a book or hadith',
              prefixIcon: const Icon(Icons.search_rounded),
              filled: true,
              fillColor: dark
                  ? AppColors.forestGreen
                  : const Color(0xFFFFFCF5),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: const BorderSide(color: AppColors.gold),
              ),
            ),
          ),
          if (_searching)
            const Padding(
              padding: EdgeInsets.all(18),
              child: Center(child: CircularProgressIndicator()),
            ),
          if (_hits.isNotEmpty) ...<Widget>[
            const SizedBox(height: 12),
            for (final _SearchHit hit in _hits)
              Card(
                color: dark
                    ? AppColors.forestGreen
                    : const Color(0xFFFFFCF5),
                child: ListTile(
                  title: Text(
                    '${hit.book.title} - ${ar ? 'الحديث' : 'Hadith'} '
                    '${hadithNumber(hit.hadith.number, ar)}',
                    style: TextStyle(
                      color: title,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  subtitle: Text(
                    stripTashkeel(hit.hadith.text),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  onTap: () async {
                    HadithChapter chapter = hit.data.chapters.first;
                    for (final HadithChapter c in hit.data.chapters) {
                      if (c.id == hit.hadith.chapterId) chapter = c;
                    }
                    await Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => HadithChapterScreen(
                          book: hit.book,
                          data: hit.data,
                          chapter: chapter,
                          initialHadithNumber: hit.hadith.number,
                          isNawawi: hit.book.id == 'nawawi40',
                        ),
                      ),
                    );
                    unawaited(_loadLast());
                  },
                ),
              ),
          ],
          if (lastBook != null) ...<Widget>[
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: dark
                    ? AppColors.forestGreen
                    : const Color(0xFFFFFCF5),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: AppColors.gold, width: 2),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    ar
                        ? 'متابعة قراءة الحديث (${lastBook.title})'
                        : 'Continue reading (${lastBook.title})',
                    style: TextStyle(
                      color: title,
                      fontSize: 17,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    ar
                        ? 'توقفت عند الحديث رقم '
                            '${hadithNumber(_lastNumber, ar)} - ${lastBook.title}'
                        : 'Stopped at hadith ${_lastNumber} - ${lastBook.title}',
                    style: TextStyle(color: title),
                  ),
                  const SizedBox(height: 10),
                  FilledButton.icon(
                    onPressed: () => unawaited(_resume()),
                    icon: const Icon(Icons.play_arrow_rounded),
                    label: Text(
                      ar ? 'استئناف القراءة الآن' : 'Resume reading now',
                    ),
                  ),
                ],
              ),
            ),
          ],
          const SizedBox(height: 16),
          Text(
            ar
                ? 'أمهات كتب الحديث النبوي المعتمدة'
                : 'Mother books of Prophetic Hadith',
            style: TextStyle(
              color: title,
              fontSize: 19,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 10),
          for (final HadithBook book in books)
            _BookCard(
              book: book,
              ar: ar,
              dark: dark,
              titleColor: title,
              onTap: () => unawaited(_openBook(book)),
            ),
        ],
      ),
    );
  }
}

class _SearchHit {
  const _SearchHit({
    required this.book,
    required this.data,
    required this.hadith,
  });

  final HadithBook book;
  final HadithBookData data;
  final HadithItem hadith;
}

class _BookCard extends StatelessWidget {
  const _BookCard({
    required this.book,
    required this.ar,
    required this.dark,
    required this.titleColor,
    required this.onTap,
  });

  final HadithBook book;
  final bool ar;
  final bool dark;
  final Color titleColor;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: dark ? AppColors.forestGreen : const Color(0xFFFFFCF5),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.gold),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Row(
                children: <Widget>[
                  const Icon(
                    Icons.picture_as_pdf_rounded,
                    color: Color(0xFFC6363E),
                    size: 34,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      book.title,
                      style: TextStyle(
                        color: titleColor,
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  Icon(Icons.arrow_forward_ios_rounded, color: titleColor),
                ],
              ),
              const SizedBox(height: 4),
              Text(
                book.author,
                style: const TextStyle(
                  color: AppColors.gold,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 4),
              Text(book.description, style: TextStyle(color: titleColor)),
              const SizedBox(height: 10),
              Row(
                children: <Widget>[
                  _MiniBox(
                    text:
                        '${hadithNumber(book.hadithCount, ar)} '
                        '${ar ? 'حديثًا' : 'hadiths'}',
                    color: book.color,
                  ),
                  const SizedBox(width: 8),
                  _MiniBox(
                    text: book.id == 'nawawi40'
                        ? (ar ? 'مع الشرح والفوائد' : 'With explanation')
                        : '${hadithNumber(book.chapterCount, ar)} '
                              '${ar ? 'كتابًا وبابًا' : 'books'}',
                    color: const Color(0xFF845CC4),
                  ),
                  const SizedBox(width: 8),
                  _MiniBox(
                    text: ar ? 'تصفح الأبواب' : 'Browse chapters',
                    color: const Color(0xFF2E7D5B),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _MiniBox extends StatelessWidget {
  const _MiniBox({required this.text, required this.color});

  final String text;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 7, horizontal: 4),
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(10),
        ),
        child: Text(
          text,
          textAlign: TextAlign.center,
          style: const TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.bold,
            fontSize: 13,
          ),
        ),
      ),
    );
  }
}

/// فهرس أبواب كتاب حديث: هيدر ثابت وبحث ومستطيلات مرقمة،
/// وآخر قراءة مميز بدايرة صفرا وإطار ذهبي.
class HadithChaptersScreen extends StatefulWidget {
  const HadithChaptersScreen({super.key, required this.book});

  final HadithBook book;

  @override
  State<HadithChaptersScreen> createState() => _HadithChaptersScreenState();
}

class _HadithChaptersScreenState extends State<HadithChaptersScreen> {
  HadithBookData? _data;
  String _query = '';
  int _lastChapterId = -1;
  int _lastNumber = 0;

  @override
  void initState() {
    super.initState();
    unawaited(_load());
  }

  Future<void> _load() async {
    final HadithBookData data = await HadithData.load(widget.book);
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    if (!mounted) return;
    setState(() {
      _data = data;
      if (prefs.getString('hadith_last_book') == widget.book.id) {
        _lastChapterId = prefs.getInt('hadith_last_chapter') ?? -1;
        _lastNumber = prefs.getInt('hadith_last_number') ?? 0;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final bool ar = AppStrings.of(context).isArabic;
    final bool dark = Theme.of(context).brightness == Brightness.dark;
    final Color bg = dark ? AppColors.deepGreen : const Color(0xFFF7F0E2);
    final Color title = dark ? AppColors.cream : const Color(0xFF1D3A4D);
    final HadithBookData? data = _data;
    final String q = normalizeArabic(_query);
    final List<HadithChapter> chapters = data == null
        ? <HadithChapter>[]
        : data.chapters
              .where(
                (HadithChapter c) =>
                    q.isEmpty || normalizeArabic(c.title).contains(q),
              )
              .toList();

    return Scaffold(
      backgroundColor: bg,
      appBar: AppBar(
        backgroundColor: bg,
        foregroundColor: title,
        elevation: 0,
        toolbarHeight: 84,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.center,
          children: <Widget>[
            Text(
              widget.book.title,
              softWrap: true,
              maxLines: 2,
              style: const TextStyle(fontSize: 21, fontWeight: FontWeight.bold),
            ),
            Text(
              ar
                  ? 'فهرس الأبواب والكتب '
                        '${hadithNumber(widget.book.chapterCount, ar)} بابًا'
                  : 'Index of ${widget.book.chapterCount} books',
              style: const TextStyle(fontSize: 13),
            ),
          ],
        ),
      ),
      body: data == null
          ? const Center(child: CircularProgressIndicator())
          : Column(
              children: <Widget>[
                Padding(
                  padding: const EdgeInsets.fromLTRB(14, 6, 14, 8),
                  child: TextField(
                    onChanged: (String v) => setState(() => _query = v),
                    decoration: InputDecoration(
                      hintText: ar
                          ? 'ابحث في أبواب ${widget.book.title}'
                          : 'Search chapters',
                      prefixIcon: const Icon(Icons.search_rounded),
                      filled: true,
                      fillColor: dark
                          ? AppColors.forestGreen
                          : const Color(0xFFFFFCF5),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: const BorderSide(color: AppColors.gold),
                      ),
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: <Widget>[
                      Text(
                        ar
                            ? 'الأبواب (${hadithNumber(widget.book.chapterCount, ar)})'
                            : 'Books (${widget.book.chapterCount})',
                        style: TextStyle(
                          color: title,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      Text(
                        ar
                            ? 'إجمالي ${hadithNumber(widget.book.hadithCount, ar)} حديثًا'
                            : 'Total ${widget.book.hadithCount} hadiths',
                        style: TextStyle(color: title),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 8),
                Expanded(
                  child: ListView.builder(
                    padding: const EdgeInsets.fromLTRB(14, 0, 14, 24),
                    itemCount: chapters.length,
                    itemBuilder: (BuildContext context, int index) {
                      final HadithChapter chapter = chapters[index];
                      final bool isLast = chapter.id == _lastChapterId;
                      return Container(
                        margin: const EdgeInsets.only(bottom: 10),
                        decoration: BoxDecoration(
                          color: dark
                              ? AppColors.forestGreen
                              : const Color(0xFFFFFCF5),
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                            color: isLast
                                ? AppColors.gold
                                : AppColors.gold.withValues(alpha: 0.5),
                            width: isLast ? 3 : 1,
                          ),
                        ),
                        child: InkWell(
                          borderRadius: BorderRadius.circular(16),
                          onTap: () async {
                            await Navigator.of(context).push(
                              MaterialPageRoute<void>(
                                builder: (_) => HadithChapterScreen(
                                  book: widget.book,
                                  data: data,
                                  chapter: chapter,
                                  initialHadithNumber: isLast
                                      ? _lastNumber
                                      : chapter.first,
                                ),
                              ),
                            );
                            unawaited(_load());
                          },
                          child: Padding(
                            padding: const EdgeInsets.all(12),
                            child: Row(
                              children: <Widget>[
                                CircleAvatar(
                                  radius: 22,
                                  backgroundColor: isLast
                                      ? const Color(0xFFF2C230)
                                      : widget.book.color,
                                  child: Text(
                                    hadithNumber(chapter.id, ar),
                                    style: TextStyle(
                                      color: isLast
                                          ? Colors.black
                                          : Colors.white,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: <Widget>[
                                      Text(
                                        chapter.title,
                                        style: TextStyle(
                                          color: title,
                                          fontSize: 17,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                      Text(
                                        ar
                                            ? 'الأحاديث من '
                                                  '${hadithNumber(chapter.first, ar)} '
                                                  'إلى ${hadithNumber(chapter.last, ar)}'
                                            : 'Hadiths ${chapter.first} - ${chapter.last}',
                                        style: TextStyle(color: title),
                                      ),
                                      if (isLast)
                                        const Text(
                                          'آخر قراءة',
                                          style: TextStyle(
                                            color: AppColors.gold,
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                    ],
                                  ),
                                ),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 4,
                                  ),
                                  decoration: BoxDecoration(
                                    color: widget.book.color,
                                    borderRadius: BorderRadius.circular(9),
                                  ),
                                  child: Text(
                                    '${hadithNumber(chapter.count, ar)} '
                                    '${ar ? 'حديثًا' : ''}',
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontWeight: FontWeight.bold,
                                      fontSize: 12,
                                    ),
                                  ),
                                ),
                                Icon(
                                  Icons.arrow_forward_ios_rounded,
                                  color: title,
                                ),
                              ],
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ],
            ),
    );
  }
}


/// حرفا T متداخلان لحجم الخط: واحدة كبيرة وواحدة أصغر،
/// وراس اللي فوق أعلى من راس اللي تحت.
class _OverlappingTtIcon extends StatelessWidget {
  const _OverlappingTtIcon();

  @override
  Widget build(BuildContext context) {
    return const SizedBox(
      width: 30,
      height: 26,
      child: Stack(
        clipBehavior: Clip.none,
        children: <Widget>[
          PositionedDirectional(
            start: 0,
            top: 0,
            child: Text(
              'T',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14, height: 1),
            ),
          ),
          PositionedDirectional(
            end: 0,
            bottom: 0,
            child: Text(
              'T',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 22, height: 1),
            ),
          ),
        ],
      ),
    );
  }
}

/// صفحة باب: هيدر رئيسي ثابت، وزرار تشكيل فوق، وحرفا TT لحجم الخط،
/// وعلامة الانتقال لرقم حديث، والأحاديث صفحات لازقة ببعضها.
class HadithChapterScreen extends StatefulWidget {
  const HadithChapterScreen({
    super.key,
    required this.book,
    required this.data,
    required this.chapter,
    this.initialHadithNumber,
    this.isNawawi = false,
  });

  final HadithBook book;
  final HadithBookData data;
  final HadithChapter chapter;
  final int? initialHadithNumber;
  final bool isNawawi;

  @override
  State<HadithChapterScreen> createState() => _HadithChapterScreenState();
}

class _HadithChapterScreenState extends State<HadithChapterScreen> {
  final ScrollController _scroll = ScrollController();
  final Map<int, GlobalKey> _keys = <int, GlobalKey>{};
  Set<String> _favorites = <String>{};
  Set<int> _openSharh = <int>{};
  double _fontSize = 20;

  /// التشكيل شغال افتراضيًا عشان الحديث يتقرأ صح،
  /// والدوس على زرار التشكيل يشيله ويرجعه.
  bool _tashkeel = true;
  int _lastNumber = 0;
  String _query = '';

  List<HadithItem> get _items {
    List<HadithItem> items = widget.data.hadiths
        .where((HadithItem h) => h.chapterId == widget.chapter.id)
        .toList();
    if (widget.isNawawi && _query.trim().isNotEmpty) {
      final String q = normalizeArabic(_query);
      items = items
          .where((HadithItem h) => normalizeArabic(h.text).contains(q))
          .toList();
    }
    return items;
  }

  @override
  void initState() {
    super.initState();
    unawaited(_load());
  }

  Future<void> _load() async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    if (!mounted) return;
    setState(() {
      _favorites =
          (prefs.getStringList('hadith_favorites') ?? <String>[]).toSet();
      _fontSize = prefs.getDouble('hadith_font_size') ?? 20;
      _tashkeel = prefs.getBool('hadith_tashkeel') ?? true;
      if (prefs.getString('hadith_last_book') == widget.book.id) {
        _lastNumber = prefs.getInt('hadith_last_number') ?? 0;
      }
    });
    final int initial = widget.initialHadithNumber ?? widget.chapter.first;
    await saveHadithLastRead(widget.book.id, widget.chapter.id, initial);
    if (mounted) setState(() => _lastNumber = initial);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      unawaited(_scrollToHadith(initial, animate: false));
    });
  }

  Future<void> _scrollToHadith(int number, {bool animate = true}) async {
    final List<HadithItem> items = _items;
    final int index = items.indexWhere(
      (HadithItem h) => h.number == number,
    );
    if (index < 0) return;
    if (_scroll.hasClients && items.length > 1) {
      final double target =
          _scroll.position.maxScrollExtent * index / (items.length - 1);
      _scroll.jumpTo(target.clamp(0, _scroll.position.maxScrollExtent));
    }
    await Future<void>.delayed(const Duration(milliseconds: 60));
    final BuildContext? itemContext = _keys[number]?.currentContext;
    if (itemContext != null && itemContext.mounted) {
      await Scrollable.ensureVisible(
        itemContext,
        duration: animate
            ? const Duration(milliseconds: 350)
            : Duration.zero,
        alignment: 0.02,
      );
    }
  }

  Future<void> _markLast(int number) async {
    setState(() => _lastNumber = number);
    await saveHadithLastRead(widget.book.id, widget.chapter.id, number);
  }

  String _displayText(HadithItem hadith) {
    return _tashkeel ? hadith.text : stripTashkeel(hadith.text);
  }

  String _fullText(HadithItem hadith, bool ar) {
    return '${widget.book.title} - ${widget.chapter.title}\n'
        '${ar ? 'الحديث رقم' : 'Hadith'} '
        '${hadithNumber(hadith.number, ar)}\n${_displayText(hadith)}';
  }

  Future<void> _toggleFavorite(HadithItem hadith) async {
    final String key = '${widget.book.id}:${hadith.number}';
    setState(() {
      if (_favorites.contains(key)) {
        _favorites.remove(key);
      } else {
        _favorites.add(key);
      }
    });
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    await prefs.setStringList('hadith_favorites', _favorites.toList());
  }

  Future<void> _toggleTashkeel() async {
    setState(() => _tashkeel = !_tashkeel);
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    await prefs.setBool('hadith_tashkeel', _tashkeel);
  }

  Future<void> _fontDialog(bool ar) async {
    final double original = _fontSize;
    double value = _fontSize;
    bool confirmed = false;
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (BuildContext sheetContext) {
        return StatefulBuilder(
          builder: (BuildContext context, StateSetter setSheetState) {
            return SafeArea(
              child: Padding(
                padding: EdgeInsets.fromLTRB(
                  20,
                  16,
                  20,
                  16 + MediaQuery.of(context).viewInsets.bottom,
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    Text(
                      ar ? 'حجم خط الأحاديث' : 'Hadith font size',
                      style: const TextStyle(
                        fontSize: 19,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      ar ? 'إنما الأعمال بالنيات' : 'Sample text',
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: value),
                    ),
                    Slider(
                      value: value,
                      min: 16,
                      max: 32,
                      divisions: 16,
                      label: value.round().toString(),
                      onChanged: (double v) {
                        setSheetState(() => value = v);
                        // معاينة حية على الحديث نفسه ورا المربع السفلي.
                        setState(() => _fontSize = v);
                      },
                    ),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: <Widget>[
                        TextButton(
                          onPressed: () => Navigator.of(sheetContext).pop(),
                          child: Text(ar ? 'إلغاء' : 'Cancel'),
                        ),
                        const SizedBox(width: 8),
                        FilledButton(
                          onPressed: () async {
                            confirmed = true;
                            final SharedPreferences prefs =
                                await SharedPreferences.getInstance();
                            await prefs.setDouble('hadith_font_size', value);
                            if (sheetContext.mounted) {
                              Navigator.of(sheetContext).pop();
                            }
                          },
                          child: Text(ar ? 'موافق' : 'OK'),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
    if (!confirmed && mounted) {
      setState(() => _fontSize = original);
    }
  }

  Future<void> _jumpDialog(bool ar) async {
    final TextEditingController controller = TextEditingController();
    final int? number = await showDialog<int>(
      context: context,
      builder: (BuildContext dialogContext) {
        return AlertDialog(
          title: Text(
            ar
                ? 'الانتقال لرقم حديث في هذا الباب'
                : 'Go to a hadith in this chapter',
            style: const TextStyle(fontWeight: FontWeight.bold),
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(
                ar
                    ? 'أرقام الأحاديث من '
                          '${hadithNumber(widget.chapter.first, ar)} إلى '
                          '${hadithNumber(widget.chapter.last, ar)}'
                    : 'Hadith numbers ${widget.chapter.first} - '
                          '${widget.chapter.last}',
              ),
              const SizedBox(height: 12),
              TextField(
                controller: controller,
                autofocus: true,
                keyboardType: TextInputType.number,
                inputFormatters: <TextInputFormatter>[
                  FilteringTextInputFormatter.digitsOnly,
                ],
                decoration: InputDecoration(
                  hintText: ar ? 'ادخل رقم الحديث' : 'Enter hadith number',
                  border: const OutlineInputBorder(),
                ),
              ),
            ],
          ),
          actions: <Widget>[
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: Text(ar ? 'إلغاء' : 'Cancel'),
            ),
            FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: const Color(0xFFF2C230),
                foregroundColor: Colors.black,
              ),
              onPressed: () {
                final int? value = int.tryParse(controller.text.trim());
                Navigator.of(dialogContext).pop(value);
              },
              child: Text(ar ? 'انتقال' : 'Go'),
            ),
          ],
        );
      },
    );
    if (number == null || !mounted) return;
    if (number < widget.chapter.first || number > widget.chapter.last) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            ar
                ? 'الرقم خارج أحاديث هذا الباب'
                : 'Number is outside this chapter',
          ),
        ),
      );
      return;
    }
    await _markLast(number);
    await _scrollToHadith(number);
  }

  @override
  Widget build(BuildContext context) {
    final bool ar = AppStrings.of(context).isArabic;
    final bool dark = Theme.of(context).brightness == Brightness.dark;
    final Color bg = dark ? AppColors.deepGreen : const Color(0xFFF7F0E2);
    final Color title = dark ? AppColors.cream : const Color(0xFF1D3A4D);
    final List<HadithItem> items = _items;

    return Scaffold(
      backgroundColor: bg,
      appBar: AppBar(
        backgroundColor: bg,
        foregroundColor: title,
        elevation: 0,
        toolbarHeight: 92,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.center,
          children: <Widget>[
            Text(
              widget.isNawawi ? widget.book.title : widget.chapter.title,
              softWrap: true,
              maxLines: 3,
              style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
            ),
            Text(
              widget.isNawawi
                  ? (ar
                        ? 'اثنان وأربعون حديثًا جامعًا مع الشرح والفوائد المستفيدة'
                        : '42 hadiths with explanation and benefits')
                  : '${widget.book.title} - '
                        '${hadithNumber(widget.chapter.count, ar)} '
                        '${ar ? 'حديثًا' : 'hadiths'}',
              softWrap: true,
              maxLines: 2,
              style: const TextStyle(fontSize: 13),
            ),
          ],
        ),
        actions: <Widget>[
          TextButton.icon(
            style: TextButton.styleFrom(
              padding: const EdgeInsets.symmetric(horizontal: 6),
              minimumSize: const Size(0, 36),
              visualDensity: VisualDensity.compact,
            ),
            onPressed: () => unawaited(_toggleTashkeel()),
            icon: Icon(
              Icons.spellcheck_rounded,
              color: _tashkeel ? AppColors.gold : title,
            ),
            label: Text(
              ar ? 'التشكيل' : 'Tashkeel',
              style: TextStyle(
                color: _tashkeel ? AppColors.gold : title,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          IconButton(
            padding: const EdgeInsets.all(4),
            constraints: const BoxConstraints(minWidth: 36, minHeight: 36),
            visualDensity: VisualDensity.compact,
            tooltip: ar ? 'الانتقال لرقم حديث' : 'Go to hadith',
            onPressed: () => unawaited(_jumpDialog(ar)),
            icon: const Icon(Icons.tag_rounded),
          ),
          IconButton(
            padding: const EdgeInsets.all(4),
            constraints: const BoxConstraints(minWidth: 36, minHeight: 36),
            visualDensity: VisualDensity.compact,
            tooltip: ar ? 'حجم الخط' : 'Font size',
            onPressed: () => unawaited(_fontDialog(ar)),
            icon: const _OverlappingTtIcon(),
          ),
        ],
      ),
      body: Column(
        children: <Widget>[
          if (widget.isNawawi)
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 6, 14, 8),
              child: TextField(
                onChanged: (String v) => setState(() => _query = v),
                decoration: InputDecoration(
                  hintText: ar
                      ? 'ابحث في الأربعون النووية'
                      : 'Search the Forty Nawawi',
                  prefixIcon: const Icon(Icons.search_rounded),
                  filled: true,
                  fillColor: dark
                      ? AppColors.forestGreen
                      : const Color(0xFFFFFCF5),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: const BorderSide(color: AppColors.gold),
                  ),
                ),
              ),
            ),
          Expanded(
            child: ListView.builder(
              controller: _scroll,
              padding: const EdgeInsets.fromLTRB(14, 6, 14, 24),
              itemCount: items.length,
              itemBuilder: (BuildContext context, int index) {
                final HadithItem hadith = items[index];
                final bool isLast = hadith.number == _lastNumber;
                final bool isFavorite = _favorites.contains(
                  '${widget.book.id}:${hadith.number}',
                );
                final GlobalKey key =
                    _keys.putIfAbsent(hadith.number, () => GlobalKey());
                return Container(
                  key: key,
                  margin: const EdgeInsets.only(bottom: 12),
                  decoration: BoxDecoration(
                    color: dark
                        ? AppColors.forestGreen
                        : const Color(0xFFFFFCF5),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: AppColors.gold,
                      width: isLast ? 3 : 1,
                    ),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Row(
                          children: <Widget>[
                            Flexible(
                              child: FittedBox(
                                fit: BoxFit.scaleDown,
                                alignment: AlignmentDirectional.centerStart,
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: <Widget>[
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 10,
                                        vertical: 4,
                                      ),
                                      decoration: BoxDecoration(
                                        color: widget.book.color,
                                        borderRadius: BorderRadius.circular(9),
                                      ),
                                      child: Text(
                                        '${ar ? 'الحديث رقم' : 'Hadith'} '
                                        '${hadithNumber(hadith.number, ar)}',
                                        style: const TextStyle(
                                          color: Colors.white,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                    ),
                                    if (isLast) ...<Widget>[
                                      const SizedBox(width: 8),
                                      const Text(
                                        'آخر قراءة',
                                        style: TextStyle(
                                          color: AppColors.gold,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                    ],
                                  ],
                                ),
                              ),
                            ),
                            IconButton(
                              padding: const EdgeInsets.all(4),
                              constraints: const BoxConstraints(
                                minWidth: 36,
                                minHeight: 36,
                              ),
                              visualDensity: VisualDensity.compact,
                              tooltip: ar ? 'المفضلة' : 'Favorite',
                              onPressed: () =>
                                  unawaited(_toggleFavorite(hadith)),
                              icon: Icon(
                                isFavorite
                                    ? Icons.favorite_rounded
                                    : Icons.favorite_border_rounded,
                                color: const Color(0xFFC6363E),
                              ),
                            ),
                            IconButton(
                              padding: const EdgeInsets.all(4),
                              constraints: const BoxConstraints(minWidth: 36, minHeight: 36),
                              visualDensity: VisualDensity.compact,
                              tooltip: ar ? 'نسخ' : 'Copy',
                              onPressed: () async {
                                await _markLast(hadith.number);
                                await Clipboard.setData(
                                  ClipboardData(text: _fullText(hadith, ar)),
                                );
                                if (!context.mounted) return;
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Text(
                                      ar ? 'اتنسخ الحديث' : 'Hadith copied',
                                    ),
                                  ),
                                );
                              },
                              icon: Icon(Icons.copy_rounded, color: title),
                            ),
                            IconButton(
                              padding: const EdgeInsets.all(4),
                              constraints: const BoxConstraints(minWidth: 36, minHeight: 36),
                              visualDensity: VisualDensity.compact,
                              tooltip: ar ? 'مشاركة' : 'Share',
                              onPressed: () async {
                                await _markLast(hadith.number);
                                await const AdhkarShareService().shareText(
                                  _fullText(hadith, ar),
                                );
                              },
                              icon: Icon(Icons.share_rounded, color: title),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        InkWell(
                          onTap: () => unawaited(_markLast(hadith.number)),
                          child: Text(
                            _displayText(hadith),
                            style: TextStyle(
                              color: title,
                              fontSize: _fontSize,
                              height: 1.9,
                            ),
                          ),
                        ),
                        if (hadith.sharh != null) ...<Widget>[
                          const SizedBox(height: 12),
                          Container(
                            decoration: BoxDecoration(
                              color: dark
                                  ? AppColors.deepGreen
                                  : const Color(0xFFF1E8D2),
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(color: AppColors.gold),
                            ),
                            child: Column(
                              children: <Widget>[
                                ListTile(
                                  title: Text(
                                    ar
                                        ? 'الشرح والفوائد المستفيدة'
                                        : 'Explanation and benefits',
                                    style: TextStyle(
                                      color: title,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                  trailing: Icon(
                                    _openSharh.contains(hadith.number)
                                        ? Icons.expand_less_rounded
                                        : Icons.expand_more_rounded,
                                    color: title,
                                  ),
                                  onTap: () {
                                    setState(() {
                                      if (_openSharh.contains(
                                        hadith.number,
                                      )) {
                                        _openSharh.remove(hadith.number);
                                      } else {
                                        _openSharh.add(hadith.number);
                                      }
                                    });
                                    unawaited(_markLast(hadith.number));
                                  },
                                ),
                                if (_openSharh.contains(hadith.number))
                                  Padding(
                                    padding: const EdgeInsets.fromLTRB(
                                      14,
                                      0,
                                      14,
                                      14,
                                    ),
                                    child: Text(
                                      _tashkeel
                                          ? hadith.sharh!
                                          : stripTashkeel(hadith.sharh!),
                                      style: TextStyle(
                                        color: title,
                                        fontSize: _fontSize - 2,
                                        height: 1.8,
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
