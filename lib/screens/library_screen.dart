import 'dart:async';

import 'package:flutter/services.dart'
    show Clipboard, ClipboardData, rootBundle;
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../l10n/app_strings.dart';
import '../services/adhkar_share_service.dart';
import '../theme/app_colors.dart';

/// قسم المكتبة الإسلامية: أمهات الكتب الإسلامية.
/// كل الكتب المعروضة مدمجة بنصوص مرخصة وتُقرأ داخل التطبيق؛
/// الكتب غير المرخصة لا تظهر في القسم بقرار المستخدم.
/// المصادر والحقوق موثقة في assets/library/LIBRARY_SOURCE.md.
/// منفذ أوامر صوتية داخل قارئ الكتاب المفتوح حاليًا (المظاهر، الفصول،
/// حجم الخط، التمرير التلقائي) حتى ينفذ الأمر في مكانه.
final ValueNotifier<void Function(String)?> libraryReaderVoiceAction =
    ValueNotifier<void Function(String)?>(null);

class LibraryScreen extends StatefulWidget {
  const LibraryScreen({super.key, this.openBookTitle, this.openReaderTool});

  /// اسم كتاب يُفتح مباشرة عند الدخول (للأمر الصوتي «افتح كتاب...»).
  final String? openBookTitle;

  /// فرع قارئ يُفتح بعد فتح الكتاب: appearance/chapters/font/autoscroll.
  final String? openReaderTool;

  @override
  State<LibraryScreen> createState() => _LibraryScreenState();
}

class _LibraryBook {
  const _LibraryBook({
    required this.id,
    required this.title,
    required this.author,
    required this.blurb,
    required this.asset,
  });

  final String id;
  final String title;
  final String author;
  final String blurb;

  /// ملف النص المدمج المرخص.
  final String asset;
}

/// أسماء الكتب المدمجة، تستخدمها الأوامر الصوتية لفتح كتاب بالاسم.
List<String> get libraryBookTitles =>
    _books.map((_LibraryBook b) => b.title).toList();

/// اسم آخر كتاب كان المستخدم يقرأه، للأمر الصوتي «افتح آخر كتاب قرأته».
Future<String?> libraryLastBookTitle() async {
  final SharedPreferences prefs = await SharedPreferences.getInstance();
  final String? lastId = prefs.getString('library_last_book');
  if (lastId == null) return null;
  for (final _LibraryBook book in _books) {
    if (book.id == lastId) return book.title;
  }
  return null;
}

/// كتاب مفضل يعرضه قسم المفضلة.
class LibraryFavoriteBook {
  const LibraryFavoriteBook({
    required this.id,
    required this.title,
    required this.author,
  });

  final String id;
  final String title;
  final String author;
}

/// الكتب المفضلة المحفوظة، لقسم المفضلة.
Future<List<LibraryFavoriteBook>> libraryFavoriteBooks() async {
  final SharedPreferences prefs = await SharedPreferences.getInstance();
  final Set<String> ids =
      (prefs.getStringList('library_favorite_books') ?? <String>[]).toSet();
  return <LibraryFavoriteBook>[
    for (final _LibraryBook book in _books)
      if (ids.contains(book.id))
        LibraryFavoriteBook(
          id: book.id,
          title: book.title,
          author: book.author,
        ),
  ];
}

/// إلغاء تفضيل كتاب من قسم المفضلة.
Future<void> removeLibraryFavoriteBook(String id) async {
  final SharedPreferences prefs = await SharedPreferences.getInstance();
  final Set<String> ids =
      (prefs.getStringList('library_favorite_books') ?? <String>[]).toSet()
        ..remove(id);
  await prefs.setStringList('library_favorite_books', ids.toList());
}

const List<_LibraryBook> _books = <_LibraryBook>[
  _LibraryBook(
    id: 'qisas_anbiya',
    title: 'قصص الأنبياء',
    author: 'الحافظ ابن كثير',
    blurb: 'العرض الأوفى والأوثق لسير أنبياء الله ورسله والدروس المستفادة من دعواتهم.',
    asset: 'assets/library/qisas_anbiya.txt',
  ),
  _LibraryBook(
    id: 'sira_ibn_hisham',
    title: 'السيرة النبوية',
    author: 'ابن هشام',
    blurb: 'أصل كتب السيرة، سيرة النبي ﷺ من المولد إلى الوفاة برواية ابن إسحاق وتهذيب ابن هشام.',
    asset: 'assets/library/sira_ibn_hisham.txt',
  ),
  _LibraryBook(
    id: 'shamail_tirmidhi',
    title: 'الشمائل المحمدية',
    author: 'الإمام الترمذي',
    blurb: 'أوصاف النبي ﷺ الخَلقية والخُلقية وأحواله في لباسه وطعامه ومجلسه.',
    asset: 'assets/library/shamail_tirmidhi.txt',
  ),
  _LibraryBook(
    id: 'riyad_salihin',
    title: 'رياض الصالحين',
    author: 'الإمام النووي',
    blurb: 'أحاديث مختارة في الأخلاق والآداب والأذكار مرتبة على أبواب عملية.',
    asset: 'assets/library/riyad_salihin.txt',
  ),
  _LibraryBook(
    id: 'arbain_nawawiyya',
    title: 'الأربعون النووية',
    author: 'الإمام النووي',
    blurb: 'أربعون حديثًا جامعة لقواعد الإسلام الكبرى اختارها الإمام النووي.',
    asset: 'assets/library/arbain_nawawiyya.txt',
  ),
  _LibraryBook(
    id: 'kalim_tayyib',
    title: 'الكلم الطيب',
    author: 'شيخ الإسلام ابن تيمية',
    blurb: 'أذكار وأدعية مأثورة عن النبي ﷺ في أحوال اليوم والليلة.',
    asset: 'assets/library/kalim_tayyib.txt',
  ),
  _LibraryBook(
    id: 'wabil_sayyib',
    title: 'الوابل الصيب من الكلم الطيب',
    author: 'الإمام ابن قيم الجوزية',
    blurb: 'في فضل الذكر وأحوال الذاكرين وما يحيي به القلب.',
    asset: 'assets/library/wabil_sayyib.txt',
  ),
  _LibraryBook(
    id: 'da_wa_dawa',
    title: 'الداء والدواء',
    author: 'الإمام ابن قيم الجوزية',
    blurb: 'الجواب الكافي عن أثر المعاصي في القلب وطريق التوبة والشفاء منها.',
    asset: 'assets/library/da_wa_dawa.txt',
  ),
  _LibraryBook(
    id: 'madarij_salikin',
    title: 'مدارج السالكين',
    author: 'الإمام ابن قيم الجوزية',
    blurb: 'شرح منازل إياك نعبد وإياك نستعين في تزكية النفس والسير إلى الله.',
    asset: 'assets/library/madarij_salikin.txt',
  ),
  _LibraryBook(
    id: 'mukhtasar_minhaj',
    title: 'مختصر منهاج القاصدين',
    author: 'نجم الدين أحمد بن عبد الرحمن بن قدامة المقدسي',
    blurb: 'مختصر إحياء علوم الدين في تزكية النفس وأعمال القلوب.',
    asset: 'assets/library/mukhtasar_minhaj.txt',
  ),
  _LibraryBook(
    id: 'hikam_ataiyya',
    title: 'الحكم العطائية',
    author: 'ابن عطاء الله السكندري',
    blurb: 'حكم موجزة في التصوف وتزكية النفس ومعرفة الله.',
    asset: 'assets/library/hikam_ataiyya.txt',
  ),
  _LibraryBook(
    id: 'tibyan_quran',
    title: 'التبيان في آداب حملة القرآن',
    author: 'الإمام النووي',
    blurb: 'آداب تلاوة القرآن وحفظه وتعليمه وما ينبغي لحامله.',
    asset: 'assets/library/tibyan_quran.txt',
  ),
  _LibraryBook(
    id: 'iqtida_ilm_amal',
    title: 'اقتضاء العلم العمل',
    author: 'الخطيب البغدادي',
    blurb: 'في وجوب العمل بالعلم وذم من تعلم ولم يعمل.',
    asset: 'assets/library/iqtida_ilm_amal.txt',
  ),
  _LibraryBook(
    id: 'adab_dunya_din',
    title: 'أدب الدنيا والدين',
    author: 'الإمام الماوردي',
    blurb: 'أدب النفس والعلم والدين والدنيا في أبواب جامعة لصلاح الحالين.',
    asset: 'assets/library/adab_dunya_din.txt',
  ),
  _LibraryBook(
    id: 'bulugh_maram',
    title: 'بلوغ المرام من أدلة الأحكام',
    author: 'الحافظ ابن حجر العسقلاني',
    blurb: 'أحاديث الأحكام الفقهية مرتبة على أبواب الفقه مع بيان درجتها.',
    asset: 'assets/library/bulugh_maram.txt',
  ),
  _LibraryBook(
    id: 'tarikh_khulafa',
    title: 'تاريخ الخلفاء',
    author: 'الإمام السيوطي',
    blurb: 'سير الخلفاء من أبي بكر الصديق إلى آخر خلفاء بني العباس بمصر.',
    asset: 'assets/library/tarikh_khulafa.txt',
  ),
  _LibraryBook(
    id: 'sifat_safwa',
    title: 'صفة الصفوة',
    author: 'الإمام ابن الجوزي',
    blurb: 'تراجم صفوة الأولياء والصالحين من الصحابة والتابعين ومن بعدهم.',
    asset: 'assets/library/sifat_safwa.txt',
  ),
];

class _LibraryScreenState extends State<LibraryScreen> {
  String _query = '';
  _LibraryBook? _lastBook;
  Set<String> _favorites = <String>{};

  @override
  void initState() {
    super.initState();
    _loadState();
    final String? wanted = widget.openBookTitle;
    if (wanted != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        for (final _LibraryBook book in _books) {
          if (book.title == wanted && mounted) {
            _open(book);
            break;
          }
        }
      });
    }
  }

  Future<void> _loadState() async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    final String? lastId = prefs.getString('library_last_book');
    if (!mounted) return;
    setState(() {
      _favorites =
          (prefs.getStringList('library_favorite_books') ?? <String>[])
              .toSet();
      _lastBook = null;
      for (final _LibraryBook b in _books) {
        if (b.id == lastId) _lastBook = b;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final bool dark = Theme.of(context).brightness == Brightness.dark;
    final Color bg = dark ? AppColors.deepGreen : const Color(0xFFF7F0E2);
    final Color card = dark ? AppColors.forestGreen : const Color(0xFF2E6C9E);
    final Color onCard = AppColors.cream;
    final Color sub = dark ? const Color(0xFFCBBF9F) : const Color(0xFFD7E7F3);
    final Color title = dark ? AppColors.cream : const Color(0xFF1D3A4D);

    final String q = _query.trim();
    final List<_LibraryBook> shown = q.isEmpty
        ? _books
        : _books
            .where((_LibraryBook b) =>
                b.title.contains(q) || b.author.contains(q) || b.blurb.contains(q))
            .toList();

    return Scaffold(
      backgroundColor: bg,
      appBar: AppBar(
        backgroundColor: bg,
        foregroundColor: title,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        title: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Icon(Icons.library_books_rounded, color: AppColors.gold, size: 28),
            const SizedBox(width: 10),
            Text(
              'المكتبة الإسلامية',
              style: TextStyle(
                color: title,
                fontSize: 24,
                fontWeight: FontWeight.w800,
              ),
            ),
          ],
        ),
        centerTitle: true,
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(14, 6, 14, 24),
        children: <Widget>[
          if (_lastBook != null) ...<Widget>[
            Material(
              color: card,
              borderRadius: BorderRadius.circular(16),
              child: Container(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: AppColors.gold, width: 1.4),
                ),
                padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
                child: Row(
                  children: <Widget>[
                    const Icon(Icons.play_circle_fill_rounded,
                        color: AppColors.gold, size: 34),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'متابعة قراءة الكتاب (${_lastBook!.title})',
                        style: TextStyle(
                          color: onCard,
                          fontSize: 16.5,
                          fontWeight: FontWeight.w800,
                          height: 1.35,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    FilledButton(
                      onPressed: () => _open(_lastBook!),
                      style: FilledButton.styleFrom(
                        backgroundColor: AppColors.gold,
                        foregroundColor: const Color(0xFF132A24),
                      ),
                      child: const Text('متابعة',
                          style: TextStyle(fontWeight: FontWeight.w800)),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 14),
          ],
          TextField(
            onChanged: (String v) => setState(() => _query = v),
            style: TextStyle(color: title, fontSize: 16),
            decoration: InputDecoration(
              hintText: 'ابحث عن كتاب أو مؤلف',
              hintStyle: TextStyle(color: title.withValues(alpha: 0.55)),
              prefixIcon: Icon(Icons.search_rounded, color: title.withValues(alpha: 0.7)),
              filled: true,
              fillColor: dark
                  ? AppColors.forestGreen
                  : const Color(0xFFFFFEFA),
              isDense: true,
              contentPadding:
                  const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: BorderSide(color: AppColors.gold.withValues(alpha: 0.7)),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: BorderSide(color: AppColors.gold.withValues(alpha: 0.7)),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: const BorderSide(color: AppColors.gold, width: 1.6),
              ),
            ),
          ),
          const SizedBox(height: 16),
          Text(
            'أمهات الكتب الإسلامية (${_arabicNum(_books.length)} كتابًا)',
            style: TextStyle(
              color: title,
              fontSize: 19,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 12),
          for (final _LibraryBook book in shown) ...<Widget>[
            _BookCard(
              book: book,
              card: card,
              onCard: onCard,
              sub: sub,
              isFavorite: _favorites.contains(book.id),
              isLastRead: _lastBook != null && book.id == _lastBook!.id,
              onTap: () => _open(book),
            ),
            const SizedBox(height: 10),
          ],
          if (shown.isEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 40),
              child: Text(
                'لا توجد نتائج مطابقة لبحثك',
                textAlign: TextAlign.center,
                style: TextStyle(color: title, fontSize: 16),
              ),
            ),
        ],
      ),
    );
  }

  Future<void> _open(_LibraryBook book) async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (BuildContext context) =>
            _BookReaderScreen(book: book, initialTool: widget.openReaderTool),
      ),
    );
    _loadState();
  }
}

String _arabicNum(int n) {
  const String digits = '٠١٢٣٤٥٦٧٨٩';
  return n.toString().split('').map((String c) {
    final int? d = int.tryParse(c);
    return d == null ? c : digits[d];
  }).join();
}

class _BookCard extends StatelessWidget {
  const _BookCard({
    required this.book,
    required this.card,
    required this.onCard,
    required this.sub,
    required this.isFavorite,
    required this.isLastRead,
    required this.onTap,
  });

  final _LibraryBook book;
  final Color card;
  final Color onCard;
  final Color sub;
  final bool isFavorite;

  /// آخر كتاب كان بيقراه وهنرجع له: مستطيله مميز بإطار ذهبي واضح.
  final bool isLastRead;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: card,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: isLastRead
                  ? AppColors.gold
                  : AppColors.gold.withValues(alpha: 0.65),
              width: isLastRead ? 3 : 1,
            ),
            boxShadow: isLastRead
                ? <BoxShadow>[
                    BoxShadow(
                      color: AppColors.gold.withValues(alpha: 0.45),
                      blurRadius: 10,
                      spreadRadius: 1,
                    ),
                  ]
                : null,
          ),
          padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Container(
                width: 46,
                height: 56,
                decoration: BoxDecoration(
                  color: const Color(0xFFC6363E),
                  borderRadius: BorderRadius.circular(8),
                ),
                alignment: Alignment.center,
                child: const Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: <Widget>[
                    Icon(Icons.picture_as_pdf_rounded,
                        color: Colors.white, size: 24),
                    Text(
                      'PDF',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 10,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Row(
                      children: <Widget>[
                        Expanded(
                          child: Text(
                            book.title,
                            style: TextStyle(
                              color: onCard,
                              fontSize: 17.5,
                              fontWeight: FontWeight.w800,
                              height: 1.25,
                            ),
                          ),
                        ),
                        if (isFavorite)
                          const Icon(Icons.favorite_rounded,
                              color: Color(0xFFE35D6A), size: 20),
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      book.author,
                      style: TextStyle(
                        color: AppColors.gold,
                        fontSize: 13.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      book.blurb,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(color: sub, fontSize: 13, height: 1.4),
                    ),
                    const SizedBox(height: 6),
                    Row(
                      children: <Widget>[
                        const Icon(
                          Icons.menu_book_rounded,
                          size: 15,
                          color: Color(0xFF9BD189),
                        ),
                        const SizedBox(width: 5),
                        const Text(
                          'متاح للقراءة داخل التطبيق',
                          style: TextStyle(
                            color: Color(0xFF9BD189),
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// مظهر قراءة واحد من أربعة زي دواير المصحف: دافئ، خافت
/// (الافتراضي)، أخضر هادئ، وكريمي بلون الصفحة الرئيسية في الوضع الفاتح.
class _ReaderAppearance {
  const _ReaderAppearance({
    required this.nameAr,
    required this.nameEn,
    required this.background,
    required this.ink,
    required this.accent,
    required this.bar,
    required this.barInk,
  });

  final String nameAr;
  final String nameEn;
  final Color background;
  final Color ink;
  final Color accent;
  final Color bar;
  final Color barInk;

  static const List<_ReaderAppearance> all = <_ReaderAppearance>[
    _ReaderAppearance(
      nameAr: 'دافئ',
      nameEn: 'Warm',
      background: Color(0xFFF1DFBA),
      ink: Color(0xFF33291A),
      accent: Color(0xFF8A6220),
      bar: Color(0xFFE7D5AC),
      barInk: Color(0xFF33291A),
    ),
    _ReaderAppearance(
      nameAr: 'خافت',
      nameEn: 'Dim',
      background: Color(0xFF182420),
      ink: Color(0xFFD9CFB8),
      accent: AppColors.gold,
      bar: Color(0xFF22332C),
      barInk: Color(0xFFEDE4CC),
    ),
    _ReaderAppearance(
      nameAr: 'أخضر هادئ',
      nameEn: 'Sage',
      background: Color(0xFFCFE3C2),
      ink: AppColors.deepGreen,
      accent: Color(0xFF2F6B4F),
      bar: Color(0xFFB9D2A6),
      barInk: AppColors.deepGreen,
    ),
    _ReaderAppearance(
      nameAr: 'كريمي',
      nameEn: 'Cream',
      background: Color(0xFFE6DBC7),
      ink: Color(0xFF132A24),
      accent: Color(0xFF7A5518),
      bar: Color(0xFFF7F0E2),
      barInk: Color(0xFF132A24),
    ),
  ];

  /// الافتراضي هو الخافت.
  static const int defaultIndex = 1;
}

/// قارئ الكتب: صفحات مربوطة ببعضها بتمرير متصل، في نهاية كل صفحة
/// خط ورقم الصفحة زي المصحف، وتمرير تلقائي بسرعاته، وقائمة فصول
/// حقيقية، وآخر موضع محفوظ لكل كتاب.
class _BookReaderScreen extends StatefulWidget {
  const _BookReaderScreen({required this.book, this.initialTool});

  final _LibraryBook book;

  /// فرع يُفتح عند الدخول بأمر صوتي: appearance/chapters/font/autoscroll.
  final String? initialTool;

  @override
  State<_BookReaderScreen> createState() => _BookReaderScreenState();
}

class _Chapter {
  const _Chapter(this.title, this.pages);
  final String title;
  final List<String> pages;
}

/// عنصر واحد في التمرير المتصل: صفحة واحدة من فصل،
/// وعنوان الفصل يظهر فوق أول صفحة منه.
class _ReaderItem {
  const _ReaderItem({
    required this.chapter,
    required this.page,
    required this.text,
    required this.chapterTitle,
  });
  final int chapter;
  final int page;
  final String text;
  final String? chapterTitle;
}

class _BookReaderScreenState extends State<_BookReaderScreen> {
  List<_Chapter>? _chapters;
  List<_ReaderItem> _items = const <_ReaderItem>[];
  List<GlobalKey> _itemKeys = const <GlobalKey>[];
  String? _error;
  double _fontSize = 20;
  final ScrollController _scroll = ScrollController();

  Timer? _autoTimer;
  bool _autoPlaying = false;
  int _autoSpeed = 1;
  int _appearance = _ReaderAppearance.defaultIndex;
  bool _isFavorite = false;

  String get _posKey => 'library_scroll_${widget.book.id}';
  String get _fontKey => 'library_font_size';
  String get _speedKey => 'library_auto_speed';
  String get _appearanceKey => 'library_reader_appearance';

  void Function(String)? _voiceHandler;

  @override
  void initState() {
    super.initState();
    _scroll.addListener(_onScroll);
    _voiceHandler = _handleVoiceAction;
    libraryReaderVoiceAction.value = _voiceHandler;
    _load();
  }

  /// تنفيذ أمر صوتي داخل قارئ الكتاب المفتوح.
  void _handleVoiceAction(String action) {
    if (!mounted) return;
    switch (action) {
      case 'appearance':
        _appearanceSheet();
      case 'chapters':
        if (_chapters != null) _pickChapter();
      case 'font':
        _fontSheet();
      case 'autoscroll':
        _toggleAuto();
      case 'autoscroll_stop':
        _stopAuto();
    }
  }

  @override
  void dispose() {
    if (libraryReaderVoiceAction.value == _voiceHandler) {
      libraryReaderVoiceAction.value = null;
    }
    _autoTimer?.cancel();
    _scroll.removeListener(_onScroll);
    _savePos();
    _scroll.dispose();
    super.dispose();
  }

  void _onScroll() {
    // حفظ الموضع أثناء التمرير حتى يرجع له لو خرج فجأة.
    _savePosThrottled();
  }

  DateTime _lastSave = DateTime.fromMillisecondsSinceEpoch(0);
  void _savePosThrottled() {
    final DateTime now = DateTime.now();
    if (now.difference(_lastSave).inSeconds < 2) return;
    _lastSave = now;
    _savePos();
  }

  Future<void> _savePos() async {
    if (!_scroll.hasClients) return;
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    await prefs.setDouble(_posKey, _scroll.offset);
  }

  Future<void> _load() async {
    try {
      final String raw = await rootBundle.loadString(widget.book.asset);
      final List<_Chapter> chapters = _parse(raw);
      final List<_ReaderItem> items = <_ReaderItem>[];
      for (int c = 0; c < chapters.length; c++) {
        for (int p = 0; p < chapters[c].pages.length; p++) {
          items.add(_ReaderItem(
            chapter: c,
            page: p,
            text: chapters[c].pages[p],
            chapterTitle: p == 0 ? chapters[c].title : null,
          ));
        }
      }
      final SharedPreferences prefs = await SharedPreferences.getInstance();
      await prefs.setString('library_last_book', widget.book.id);
      final double savedOffset = prefs.getDouble(_posKey) ?? 0;
      if (!mounted) return;
      setState(() {
        _chapters = chapters;
        _items = items;
        _itemKeys =
            List<GlobalKey>.generate(items.length, (_) => GlobalKey());
        _fontSize = prefs.getDouble(_fontKey) ?? 20;
        _autoSpeed = (prefs.getInt(_speedKey) ?? 1).clamp(1, 10);
        _appearance = (prefs.getInt(_appearanceKey) ??
                _ReaderAppearance.defaultIndex)
            .clamp(0, _ReaderAppearance.all.length - 1);
        _isFavorite = (prefs.getStringList('library_favorite_books') ??
                <String>[])
            .contains(widget.book.id);
      });
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (_scroll.hasClients && savedOffset > 0) {
          final double max = _scroll.position.maxScrollExtent;
          _scroll.jumpTo(savedOffset.clamp(0, max));
        }
        final String? tool = widget.initialTool;
        if (tool != null && mounted) _handleVoiceAction(tool);
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _error = 'تعذر فتح الكتاب، حاول مرة أخرى');
    }
  }

  /// تحويل نص OpenITI (mARkdown) إلى فصول وصفحات نظيفة للقراءة.
  /// بعض الكتب عناوينها بـ ### وبعضها (زي قصص الأنبياء) سطور تبدأ
  /// بـ باب/ذكر/قصة/فصل، فلو ما فيش عناوين ### كفاية نستخدم التانية.
  List<_Chapter> _parse(String raw) {
    final List<String> lines = raw.split('\n');
    final int hashHeadings =
        lines.where((String l) => l.trim().startsWith('###')).length;
    final bool altHeadings = hashHeadings <= 1;
    final RegExp altRe = RegExp(r'^#\s+(باب|ذكر|قصة|فصل)\s');

    final List<_Chapter> chapters = <_Chapter>[];
    String title = 'بداية الكتاب';
    final StringBuffer body = StringBuffer();

    void flush() {
      final String text = body.toString().trim();
      body.clear();
      if (text.isEmpty) return;
      chapters.add(_Chapter(title, _paginate(text)));
    }

    bool inMeta = false;
    for (final String line in lines) {
      final String t = line.trim();
      if (t.contains('OpenITI#')) continue;
      if (t.startsWith('#META#Header#End#')) {
        inMeta = false;
        continue;
      }
      if (t.startsWith('#META#')) {
        inMeta = true;
        continue;
      }
      if (inMeta) continue;
      if (t.isEmpty || t.startsWith('~~')) {
        if (t.startsWith('~~')) {
          body.write('${t.substring(2).trim()} ');
        }
        continue;
      }
      if (t.startsWith('###')) {
        flush();
        title = _cleanInline(t.replaceAll(RegExp(r'^#+\s*\|*\s*'), ''));
        if (title.isEmpty) title = 'فصل';
        final RegExpMatch? numOnly =
            RegExp(r'^(\d+)\s*-?$').firstMatch(title);
        if (numOnly != null) title = 'حديث ${numOnly.group(1)}';
        continue;
      }
      if (altHeadings && altRe.hasMatch(t)) {
        flush();
        final String clean =
            _cleanInline(t.replaceAll(RegExp(r'^#+\s*'), ''));
        title = _shortTitle(clean);
        // السطر نفسه بداية متن الفصل، فيفضل في الجسم زي ما هو.
        body.writeln('$clean\n');
        continue;
      }
      if (t.startsWith('#')) {
        final String clean =
            _cleanInline(t.replaceAll(RegExp(r'^#+\s*\|*\s*'), ''));
        if (clean.isNotEmpty) body.writeln('$clean\n');
        continue;
      }
      body.writeln('${_cleanInline(t)}\n');
    }
    flush();
    if (chapters.isEmpty) {
      chapters.add(const _Chapter('الكتاب', <String>['لا يوجد نص متاح']));
    }
    return chapters;
  }

  /// عنوان فصل قصير من أول سطر: يقف عند بداية المتن المعتادة.
  String _shortTitle(String s) {
    String t = s;
    for (final String marker in <String>[
      ' قال الله تعالى',
      ' قال الإمام',
      ' قال البخاري',
      ' هو ',
      ' وهي ',
      ' وهو ',
      ' قال ',
      ' ومما ',
      ' قد ',
    ]) {
      final int i = t.indexOf(marker);
      if (i > 8) {
        t = t.substring(0, i);
        break;
      }
    }
    t = t.replaceAll(RegExp(r'\s*\(\d+\)\s*$'), '').trim();
    if (t.length > 70) t = '${t.substring(0, 70).trim()}…';
    return t.isEmpty ? 'فصل' : t;
  }

  String _cleanInline(String s) {
    return s
        .replaceAll(RegExp(r'PageV\d+P\d+'), '')
        .replaceAll(RegExp(r'@\w+@'), '')
        .replaceAll(RegExp(r'\bms\d+\b'), '')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
  }

  List<String> _paginate(String text) {
    const int size = 2600;
    final List<String> pages = <String>[];
    int start = 0;
    while (start < text.length) {
      int end = start + size;
      if (end >= text.length) {
        pages.add(text.substring(start).trim());
        break;
      }
      final int cut = text.lastIndexOf('\n', end);
      if (cut > start + size ~/ 2) end = cut;
      pages.add(text.substring(start, end).trim());
      start = end;
    }
    return pages.where((String p) => p.isNotEmpty).toList();
  }

  // ---------- التمرير التلقائي ----------

  void _toggleAuto() {
    if (_autoPlaying) {
      _stopAuto();
    } else {
      _startAuto();
    }
  }

  void _startAuto() {
    _autoTimer?.cancel();
    setState(() => _autoPlaying = true);
    _autoTimer = Timer.periodic(const Duration(milliseconds: 50), (_) {
      if (!_scroll.hasClients) return;
      final double max = _scroll.position.maxScrollExtent;
      final double step = 0.3 * _autoSpeed * _autoSpeed / 2 + 0.15;
      final double next = _scroll.offset + step;
      if (next >= max) {
        _scroll.jumpTo(max);
        _stopAuto();
        return;
      }
      _scroll.jumpTo(next);
    });
  }

  void _stopAuto() {
    _autoTimer?.cancel();
    _autoTimer = null;
    if (mounted && _autoPlaying) {
      setState(() => _autoPlaying = false);
    } else {
      _autoPlaying = false;
    }
    _savePos();
  }

  Future<void> _changeSpeed(int delta) async {
    final int next = (_autoSpeed + delta).clamp(1, 10);
    if (next == _autoSpeed) return;
    setState(() => _autoSpeed = next);
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_speedKey, next);
  }

  // ---------- النسخ والمشاركة والمفضلة ----------

  /// نص الصفحة اللي واقف عليها القارئ دلوقتي تقريبًا من موضع التمرير.
  String _currentPageText() {
    if (_items.isEmpty) return '';
    int index = 0;
    if (_scroll.hasClients && _scroll.position.maxScrollExtent > 0) {
      index = (_scroll.offset /
              _scroll.position.maxScrollExtent *
              _items.length)
          .floor()
          .clamp(0, _items.length - 1);
    }
    final _ReaderItem item = _items[index];
    final StringBuffer b = StringBuffer()
      ..writeln(widget.book.title)
      ..writeln(widget.book.author);
    if (item.chapterTitle != null) b.writeln(item.chapterTitle);
    b
      ..writeln()
      ..write(item.text);
    return b.toString();
  }

  Future<void> _copyPage() async {
    await Clipboard.setData(ClipboardData(text: _currentPageText()));
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('اتنسخ نص الصفحة')),
    );
  }

  Future<void> _sharePage() async {
    final bool ok =
        await const AdhkarShareService().shareText(_currentPageText());
    if (!mounted || ok) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('تعذرت المشاركة، جرب النسخ')),
    );
  }

  Future<void> _toggleFavorite() async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    final Set<String> favs =
        (prefs.getStringList('library_favorite_books') ?? <String>[]).toSet();
    if (_isFavorite) {
      favs.remove(widget.book.id);
    } else {
      favs.add(widget.book.id);
    }
    await prefs.setStringList('library_favorite_books', favs.toList());
    if (!mounted) return;
    setState(() => _isFavorite = !_isFavorite);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(_isFavorite
            ? 'اتضاف الكتاب للمفضلة'
            : 'اتشال الكتاب من المفضلة'),
      ),
    );
  }

  // ---------- قائمة الفصول ----------

  Future<void> _pickChapter() async {
    final List<_Chapter> chapters = _chapters!;
    _stopAuto();
    final int? picked = await showModalBottomSheet<int>(
      context: context,
      isScrollControlled: true,
      builder: (BuildContext context) {
        return SafeArea(
          child: chapters.length <= 1
              ? Padding(
                  padding: const EdgeInsets.fromLTRB(20, 24, 20, 28),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      const Icon(Icons.menu_book_rounded,
                          color: AppColors.emerald, size: 34),
                      const SizedBox(height: 10),
                      Text(
                        chapters.isEmpty ? 'الكتاب' : chapters.first.title,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                            fontSize: 17, fontWeight: FontWeight.w800),
                      ),
                      const SizedBox(height: 6),
                      const Text(
                        'الكتاب ده فصل واحد متصل، اقرأه بالتمرير على طول',
                        textAlign: TextAlign.center,
                        style: TextStyle(fontSize: 14),
                      ),
                    ],
                  ),
                )
              : DraggableScrollableSheet(
                  expand: false,
                  initialChildSize: 0.65,
                  maxChildSize: 0.92,
                  builder: (BuildContext context,
                      ScrollController sheetScroll) {
                    return Column(
                      children: <Widget>[
                        const Padding(
                          padding: EdgeInsets.fromLTRB(16, 16, 16, 8),
                          child: Text(
                            'فصول الكتاب',
                            style: TextStyle(
                                fontSize: 17, fontWeight: FontWeight.w800),
                          ),
                        ),
                        Expanded(
                          child: ListView.builder(
                            controller: sheetScroll,
                            itemCount: chapters.length,
                            itemBuilder: (BuildContext context, int i) {
                              return ListTile(
                                leading: CircleAvatar(
                                  backgroundColor: AppColors.emerald,
                                  child: Text(
                                    _arabicNum(i + 1),
                                    style: const TextStyle(
                                        color: Colors.white, fontSize: 13),
                                  ),
                                ),
                                title:
                                    Text(chapters[i].title, maxLines: 2),
                                subtitle: Text(
                                    '${_arabicNum(chapters[i].pages.length)} صفحة'),
                                onTap: () =>
                                    Navigator.of(context).pop(i),
                              );
                            },
                          ),
                        ),
                      ],
                    );
                  },
                ),
        );
      },
    );
    if (picked == null || !mounted) return;
    final int itemIndex =
        _items.indexWhere((_ReaderItem it) => it.chapter == picked);
    if (itemIndex < 0) return;
    final BuildContext? itemContext = _itemKeys[itemIndex].currentContext;
    if (itemContext != null) {
      await Scrollable.ensureVisible(itemContext,
          duration: const Duration(milliseconds: 350));
    } else if (_scroll.hasClients && _items.isNotEmpty) {
      // الفصل بعيد ومش مبني لسه: نقفز بنسبة تقريبية وبعدين نثبّت.
      final double max = _scroll.position.maxScrollExtent;
      _scroll.jumpTo(max * itemIndex / _items.length);
      WidgetsBinding.instance.addPostFrameCallback((_) {
        final BuildContext? ctx = _itemKeys[itemIndex].currentContext;
        if (ctx != null) {
          Scrollable.ensureVisible(ctx,
              duration: const Duration(milliseconds: 250));
        }
      });
    }
    _savePos();
  }

  @override
  Widget build(BuildContext context) {
    final _ReaderAppearance appearance =
        _ReaderAppearance.all[_appearance];
    final Color bg = appearance.background;
    final Color fg = appearance.ink;
    final List<_Chapter>? chapters = _chapters;

    return Scaffold(
      backgroundColor: bg,
      appBar: AppBar(
        backgroundColor: bg,
        foregroundColor: fg,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        title: Text(
          widget.book.title,
          style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w800),
        ),
        actions: <Widget>[
          IconButton(
            tooltip: AppStrings.of(context).appearance,
            icon: const Icon(Icons.palette_rounded),
            onPressed: _appearanceSheet,
          ),
          IconButton(
            tooltip: 'الفصول',
            icon: const Icon(Icons.list_rounded),
            onPressed: chapters == null ? null : _pickChapter,
          ),
          IconButton(
            tooltip: 'حجم الخط',
            icon: const Text('TT',
                style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800)),
            onPressed: _fontSheet,
          ),
        ],
      ),
      bottomNavigationBar: _autoBar(appearance),
      body: _error != null
          ? Center(child: Text(_error!, style: TextStyle(color: fg)))
          : chapters == null
              ? const Center(child: CircularProgressIndicator())
              : Column(
                  children: <Widget>[
                    // شريط النسخ والمشاركة والمفضلة مميز عن نص الكتاب:
                    // خلفية خضراء غامقة ثابتة وإطار ذهبي، وكل زر بلونه
                    // الثابت، فيبان بوضوح في المظاهر الأربعة كلها.
                    Container(
                      margin: const EdgeInsets.fromLTRB(12, 2, 12, 4),
                      padding: const EdgeInsets.symmetric(
                          horizontal: 8, vertical: 5),
                      decoration: BoxDecoration(
                        color: const Color(0xFF073B2E),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                            color: AppColors.gold, width: 1.6),
                        boxShadow: <BoxShadow>[
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.25),
                            blurRadius: 6,
                            offset: const Offset(0, 2),
                          ),
                        ],
                      ),
                      child: Row(
                        children: <Widget>[
                          Expanded(
                            child: FilledButton.icon(
                              onPressed: _copyPage,
                              style: FilledButton.styleFrom(
                                backgroundColor: const Color(0xFF2E6C9E),
                                foregroundColor: Colors.white,
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 6, vertical: 5),
                                minimumSize: const Size(0, 38),
                                tapTargetSize:
                                    MaterialTapTargetSize.shrinkWrap,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                              ),
                              icon: const Icon(Icons.copy_rounded, size: 18),
                              label: const Text('نسخ',
                                  style: TextStyle(
                                      fontSize: 14,
                                      fontWeight: FontWeight.w800)),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: FilledButton.icon(
                              onPressed: _sharePage,
                              style: FilledButton.styleFrom(
                                backgroundColor: const Color(0xFF7A4FA3),
                                foregroundColor: Colors.white,
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 6, vertical: 5),
                                minimumSize: const Size(0, 38),
                                tapTargetSize:
                                    MaterialTapTargetSize.shrinkWrap,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                              ),
                              icon: const Icon(Icons.share_rounded, size: 18),
                              label: const Text('مشاركة',
                                  style: TextStyle(
                                      fontSize: 14,
                                      fontWeight: FontWeight.w800)),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: FilledButton.icon(
                              onPressed: _toggleFavorite,
                              style: FilledButton.styleFrom(
                                backgroundColor: _isFavorite
                                    ? const Color(0xFFC0392B)
                                    : Colors.white,
                                foregroundColor: _isFavorite
                                    ? Colors.white
                                    : const Color(0xFFC0392B),
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 6, vertical: 5),
                                minimumSize: const Size(0, 38),
                                tapTargetSize:
                                    MaterialTapTargetSize.shrinkWrap,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                  side: const BorderSide(
                                      color: Color(0xFFC0392B), width: 1.4),
                                ),
                              ),
                              icon: Icon(
                                _isFavorite
                                    ? Icons.favorite_rounded
                                    : Icons.favorite_border_rounded,
                                size: 18,
                              ),
                              label: const Text('مفضلة',
                                  style: TextStyle(
                                      fontSize: 14,
                                      fontWeight: FontWeight.w800)),
                            ),
                          ),
                        ],
                      ),
                    ),
                    Expanded(
                      child: ListView.builder(
                        controller: _scroll,
                        padding: const EdgeInsets.fromLTRB(18, 6, 18, 18),
                        itemCount: _items.length,
                        itemBuilder: (BuildContext context, int i) {
                          final _ReaderItem item = _items[i];
                          return Column(
                            key: _itemKeys[i],
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: <Widget>[
                              if (item.chapterTitle != null)
                                Padding(
                                  padding:
                                      const EdgeInsets.fromLTRB(0, 10, 0, 12),
                                  child: Text(
                                    item.chapterTitle!,
                                    textAlign: TextAlign.center,
                                    style: TextStyle(
                                      color: appearance.accent,
                                      fontSize: 18,
                                      fontWeight: FontWeight.w800,
                                      height: 1.4,
                                    ),
                                  ),
                                ),
                              Text(
                                item.text,
                                style: TextStyle(
                                  color: fg,
                                  fontSize: _fontSize,
                                  height: 1.9,
                                ),
                              ),
                              const SizedBox(height: 14),
                              Divider(
                                color:
                                    appearance.accent.withValues(alpha: 0.6),
                                thickness: 1,
                              ),
                              Padding(
                                padding:
                                    const EdgeInsets.only(top: 4, bottom: 10),
                                child: Text(
                                  _arabicNum(i + 1),
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    color: appearance.accent,
                                    fontSize: 15,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ),
                            ],
                          );
                        },
                      ),
                    ),
                  ],
                ),
    );
  }

  /// أدوات التمرير التلقائي في شريط سفلي ثابت ظاهر دائمًا أسفل
  /// صفحة الكتاب: عنوان واضح وزرار تشغيل مكتوب، إيقاف، وسرعة ١ ل١٠.
  Widget _autoBar(_ReaderAppearance appearance) {
    final bool ready = _chapters != null && _error == null;
    final bool ar = AppStrings.of(context).isArabic;
    return SafeArea(
      top: false,
      child: Container(
        margin: const EdgeInsets.fromLTRB(12, 3, 12, 6),
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
        decoration: BoxDecoration(
          color: appearance.bar,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.gold, width: 1.4),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Text(
              ar ? 'التمرير التلقائي' : 'Auto scroll',
              style: TextStyle(
                color: appearance.barInk,
                fontSize: 13,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 2),
            // FittedBox يصغّر الصف كله على الشاشات الضيقة بدل ما
            // يطلع overflow أصفر ويتقص زرار التزويد على الطرف.
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  FilledButton.icon(
                    onPressed: ready ? _toggleAuto : null,
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.gold,
                      foregroundColor: const Color(0xFF1D3A4D),
                      padding: const EdgeInsets.symmetric(
                          horizontal: 8, vertical: 5),
                      minimumSize: const Size(0, 38),
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      visualDensity: VisualDensity.compact,
                    ),
                    icon: Icon(
                      _autoPlaying
                          ? Icons.pause_rounded
                          : Icons.play_arrow_rounded,
                      size: 20,
                    ),
                    label: Text(
                      _autoPlaying
                          ? (ar ? 'إيقاف مؤقت' : 'Pause')
                          : (ar ? 'تشغيل' : 'Play'),
                      style: const TextStyle(
                          fontSize: 13, fontWeight: FontWeight.w800),
                    ),
                  ),
                  const SizedBox(width: 2),
                  IconButton(
                    tooltip: ar ? 'إيقاف' : 'Stop',
                    visualDensity: VisualDensity.compact,
                    padding: const EdgeInsets.all(4),
                    constraints:
                        const BoxConstraints(minWidth: 36, minHeight: 36),
                    icon: Icon(Icons.stop_circle_rounded,
                        color: appearance.barInk, size: 23),
                    onPressed: _autoPlaying ? _stopAuto : null,
                  ),
                  IconButton(
                    tooltip: ar ? 'تقليل السرعة' : 'Slower',
                    visualDensity: VisualDensity.compact,
                    padding: const EdgeInsets.all(4),
                    constraints:
                        const BoxConstraints(minWidth: 36, minHeight: 36),
                    icon: Icon(Icons.remove_circle_rounded,
                        color: appearance.barInk, size: 23),
                    onPressed:
                        _autoSpeed > 1 ? () => _changeSpeed(-1) : null,
                  ),
                  Text(
                    ar
                        ? 'السرعة (${_arabicNum(_autoSpeed)})'
                        : 'Speed ($_autoSpeed)',
                    style: TextStyle(
                      color: appearance.barInk,
                      fontSize: 13,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  IconButton(
                    tooltip: ar ? 'تزويد السرعة' : 'Faster',
                    visualDensity: VisualDensity.compact,
                    padding: const EdgeInsets.all(4),
                    constraints:
                        const BoxConstraints(minWidth: 36, minHeight: 36),
                    icon: Icon(Icons.add_circle_rounded,
                        color: appearance.barInk, size: 23),
                    onPressed:
                        _autoSpeed < 10 ? () => _changeSpeed(1) : null,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// تلات دواير مظاهر زي المصحف، علامة صح على المختار، والاختيار
  /// بيطبق فورًا وبيتحفظ، والتسميات بالعربية والإنجليزية حسب لغة التطبيق.
  void _appearanceSheet() {
    showModalBottomSheet<void>(
      context: context,
      builder: (BuildContext context) {
        return StatefulBuilder(
          builder: (BuildContext context, StateSetter setSheet) {
            final bool ar = AppStrings.of(context).isArabic;
            final _ReaderAppearance current =
                _ReaderAppearance.all[_appearance];
            return Container(
              color: current.background,
              child: SafeArea(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 18, 20, 24),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      Row(
                        children: <Widget>[
                          Expanded(
                            child: Text(
                              AppStrings.of(context).appearance,
                              style: TextStyle(
                                color: current.ink,
                                fontSize: 17,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                          IconButton(
                            tooltip: ar ? 'إغلاق' : 'Close',
                            icon: Icon(Icons.close_rounded,
                                color: current.ink, size: 26),
                            onPressed: () => Navigator.of(context).pop(),
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                        children: <Widget>[
                          for (int i = 0;
                              i < _ReaderAppearance.all.length;
                              i++)
                            Column(
                              mainAxisSize: MainAxisSize.min,
                              children: <Widget>[
                                InkWell(
                                  onTap: () async {
                                    setState(() => _appearance = i);
                                    setSheet(() {});
                                    final SharedPreferences prefs =
                                        await SharedPreferences
                                            .getInstance();
                                    await prefs.setInt(_appearanceKey, i);
                                  },
                                  customBorder: const CircleBorder(),
                                  child: Container(
                                    width: 58,
                                    height: 58,
                                    decoration: BoxDecoration(
                                      shape: BoxShape.circle,
                                      color: _ReaderAppearance
                                          .all[i].background,
                                      border: Border.all(
                                        color: _appearance == i
                                            ? AppColors.gold
                                            : current.ink
                                                .withValues(alpha: 0.35),
                                        width: _appearance == i ? 3.5 : 1.2,
                                      ),
                                    ),
                                    child: _appearance == i
                                        ? Icon(
                                            Icons.check_rounded,
                                            color: _ReaderAppearance
                                                .all[i].ink,
                                            size: 26,
                                          )
                                        : null,
                                  ),
                                ),
                                const SizedBox(height: 8),
                                Text(
                                  ar
                                      ? _ReaderAppearance.all[i].nameAr
                                      : _ReaderAppearance.all[i].nameEn,
                                  style: TextStyle(
                                    color: current.ink,
                                    fontSize: 14,
                                    fontWeight: _appearance == i
                                        ? FontWeight.w800
                                        : FontWeight.w600,
                                  ),
                                ),
                              ],
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }

  void _fontSheet() {
    showModalBottomSheet<void>(
      context: context,
      builder: (BuildContext context) {
        return StatefulBuilder(
          builder: (BuildContext context, StateSetter setSheet) {
            return SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 18, 20, 24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    const Text(
                      'حجم الخط',
                      style:
                          TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
                    ),
                    Slider(
                      value: _fontSize,
                      min: 16,
                      max: 30,
                      divisions: 14,
                      label: _arabicNum(_fontSize.round()),
                      onChanged: (double v) {
                        setSheet(() {});
                        setState(() => _fontSize = v);
                      },
                      onChangeEnd: (double v) async {
                        final SharedPreferences prefs =
                            await SharedPreferences.getInstance();
                        await prefs.setDouble(_fontKey, v);
                      },
                    ),
                    Text(
                      'بسم الله الرحمن الرحيم',
                      style: TextStyle(fontSize: _fontSize, height: 1.6),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }
}
