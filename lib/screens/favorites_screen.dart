import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../app.dart';
import '../l10n/app_strings.dart';
import '../models/adhkar_content_models.dart';
import '../models/adhkar_models.dart';
import '../services/adhkar_content_repository.dart';
import '../services/adhkar_progress_service.dart';
import '../services/quran_ayah_marks_service.dart';
import '../services/quran_repository.dart';
import '../state/app_state.dart';
import '../theme/app_colors.dart';
import 'adhkar/adhkar_section_screen.dart';
import 'library_screen.dart';
import 'quran/quran_reader_screen.dart';
import 'quran_radio_screen.dart';

/// قسم المفضلة: كل ما فضّله المستخدم في مكان واحد.
/// يجمع الآيات المظللة وعلامات المصحف والأذكار المفضلة والكتب
/// المفضلة والإذاعات المفضلة من مفاتيح حفظها الأصلية نفسها،
/// فإلغاء التفضيل هنا ينعكس في قسمه الأصلي والعكس.
class FavoritesScreen extends StatefulWidget {
  const FavoritesScreen({super.key});

  @override
  State<FavoritesScreen> createState() => _FavoritesScreenState();
}

class _FavoriteAyah {
  const _FavoriteAyah({
    required this.surah,
    required this.ayah,
    required this.colorIndex,
    required this.surahName,
    required this.page,
    required this.note,
  });

  final int surah;
  final int ayah;
  final int colorIndex;
  final String surahName;
  final int page;
  final String? note;
}

class _FavoriteDhikr {
  const _FavoriteDhikr({
    required this.key,
    required this.sectionId,
    required this.item,
  });

  final String key;
  final AdhkarSectionId sectionId;
  final AdhkarContentItem item;
}

class _FavoritesScreenState extends State<FavoritesScreen> {
  final AdhkarProgressController _adhkarController =
      AdhkarProgressController();
  bool _loading = true;
  List<_FavoriteAyah> _ayahs = <_FavoriteAyah>[];
  List<_FavoriteDhikr> _adhkar = <_FavoriteDhikr>[];
  List<LibraryFavoriteBook> _books = <LibraryFavoriteBook>[];
  List<RadioFavoriteStation> _stations = <RadioFavoriteStation>[];

  @override
  void initState() {
    super.initState();
    unawaited(_load());
  }

  @override
  void dispose() {
    _adhkarController.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    await QuranAyahMarksService.ensureLoaded();
    await _adhkarController.load();
    final List<LibraryFavoriteBook> books = await libraryFavoriteBooks();
    final List<RadioFavoriteStation> stations = await radioFavoriteStations();
    final List<_FavoriteAyah> ayahs = <_FavoriteAyah>[];
    final List<({int surah, int ayah, int colorIndex})> highlighted =
        QuranAyahMarksService.highlightedAyahs;
    if (highlighted.isNotEmpty) {
      try {
        final QuranData data = await QuranRepository().load();
        for (final ({int surah, int ayah, int colorIndex}) mark
            in highlighted) {
          if (mark.surah < 1 || mark.surah > data.surahCount) continue;
          final int globalIndex =
              data.ayahMap.surahs[mark.surah - 1].startGlobalIndex +
              mark.ayah -
              1;
          ayahs.add(
            _FavoriteAyah(
              surah: mark.surah,
              ayah: mark.ayah,
              colorIndex: mark.colorIndex,
              surahName: data.index.surahByNumber(mark.surah).nameAr,
              page: data.ayahMap.pageOfGlobalIndex(globalIndex),
              note: QuranAyahMarksService.noteOf(mark.surah, mark.ayah),
            ),
          );
        }
      } catch (_) {
        for (final ({int surah, int ayah, int colorIndex}) mark
            in highlighted) {
          ayahs.add(
            _FavoriteAyah(
              surah: mark.surah,
              ayah: mark.ayah,
              colorIndex: mark.colorIndex,
              surahName: 'سورة ${mark.surah}',
              page: 1,
              note: QuranAyahMarksService.noteOf(mark.surah, mark.ayah),
            ),
          );
        }
      }
    }
    final List<_FavoriteDhikr> adhkar = <_FavoriteDhikr>[];
    final Set<String> favoriteKeys = _adhkarController.favoriteKeys;
    if (favoriteKeys.isNotEmpty) {
      const AdhkarContentRepository repository = AdhkarContentRepository();
      for (final AdhkarSectionId sectionId in AdhkarSectionId.values) {
        try {
          final AdhkarSectionContent content =
              await repository.loadSection(sectionId);
          for (final AdhkarContentItem item in content.items) {
            final String key = AdhkarProgressController.progressKey(
              section: sectionId,
              itemId: item.id,
            );
            if (favoriteKeys.contains(key)) {
              adhkar.add(
                _FavoriteDhikr(key: key, sectionId: sectionId, item: item),
              );
            }
          }
        } catch (_) {
          // باب تعذر تحميله لا يوقف بقية المفضلة.
        }
      }
    }
    if (!mounted) return;
    setState(() {
      _ayahs = ayahs;
      _adhkar = adhkar;
      _books = books;
      _stations = stations;
      _loading = false;
    });
  }

  Future<void> _open(Widget screen) async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (BuildContext context) => screen),
    );
    if (mounted) unawaited(_load());
  }

  String _arabicNumber(int value) {
    const List<String> digits = <String>[
      '٠', '١', '٢', '٣', '٤', '٥', '٦', '٧', '٨', '٩',
    ];
    return value
        .toString()
        .split('')
        .map((String d) => digits[int.parse(d)])
        .join();
  }

  @override
  Widget build(BuildContext context) {
    final AppStrings strings = AppStrings.of(context);
    final bool ar = strings.isArabic;
    final AppState state = AppScope.of(context);
    final bool dark = Theme.of(context).brightness == Brightness.dark;
    final Color bg = dark ? AppColors.deepGreen : const Color(0xFFF7F0E2);
    final Color card = dark ? AppColors.forestGreen : const Color(0xFF2E6C9E);
    final Color title = dark ? AppColors.cream : const Color(0xFF1D3A4D);
    final Color sub = dark ? const Color(0xFFCBBF9F) : const Color(0xFFD7E7F3);
    final List<int> bookmarks = state.bookmarks.toList()..sort();
    final bool empty = !_loading &&
        _ayahs.isEmpty &&
        bookmarks.isEmpty &&
        _adhkar.isEmpty &&
        _books.isEmpty &&
        _stations.isEmpty;

    Widget sectionTitle(String text, IconData icon) {
      return Padding(
        padding: const EdgeInsets.only(top: 22, bottom: 10),
        child: Row(
          children: <Widget>[
            Icon(icon, color: AppColors.gold, size: 24),
            const SizedBox(width: 8),
            Text(
              text,
              style: TextStyle(
                color: title,
                fontSize: 19,
                fontWeight: FontWeight.w800,
              ),
            ),
          ],
        ),
      );
    }

    Widget itemCard({
      required String heading,
      required String detail,
      required VoidCallback onTap,
      required VoidCallback onRemove,
      Widget? leading,
    }) {
      return Container(
        margin: const EdgeInsets.only(bottom: 10),
        decoration: BoxDecoration(
          color: card,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.gold.withAlpha(90)),
        ),
        child: ListTile(
          leading: leading,
          title: Text(
            heading,
            style: const TextStyle(
              color: AppColors.cream,
              fontSize: 17,
              fontWeight: FontWeight.w700,
            ),
          ),
          subtitle: detail.isEmpty
              ? null
              : Text(
                  detail,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(color: sub, fontSize: 14),
                ),
          trailing: IconButton(
            icon: const Icon(
              Icons.favorite_rounded,
              color: Color(0xFFFF8A80),
            ),
            tooltip: ar ? 'إلغاء التفضيل' : 'Remove from favorites',
            onPressed: onRemove,
          ),
          onTap: onTap,
        ),
      );
    }

    return Directionality(
      textDirection: ar ? TextDirection.rtl : TextDirection.ltr,
      child: Scaffold(
        backgroundColor: bg,
        appBar: AppBar(
          backgroundColor: bg,
          foregroundColor: title,
          surfaceTintColor: Colors.transparent,
          elevation: 0,
          scrolledUnderElevation: 0,
          centerTitle: true,
          title: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              const Icon(
                Icons.favorite_rounded,
                color: Color(0xFFC6363E),
                size: 28,
              ),
              const SizedBox(width: 10),
              Text(
                strings.favorites,
                style: TextStyle(
                  color: title,
                  fontSize: 24,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
        ),
        body: _loading
            ? const Center(child: CircularProgressIndicator())
            : empty
            ? Center(
                child: Padding(
                  padding: const EdgeInsets.all(28),
                  child: Text(
                    ar
                        ? 'لسه ما فيش مفضلة. فضّل آية أو ذكرًا أو كتابًا أو إذاعة وهتلاقيهم هنا.'
                        : 'No favorites yet. Favorite an ayah, dhikr, book or station and it will appear here.',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: title, fontSize: 17),
                  ),
                ),
              )
            : ListView(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 32),
                children: <Widget>[
                  if (_ayahs.isNotEmpty) ...<Widget>[
                    sectionTitle(
                      ar ? 'آيات مظللة' : 'Highlighted ayahs',
                      Icons.menu_book_rounded,
                    ),
                    for (final _FavoriteAyah ayah in _ayahs)
                      itemCard(
                        heading:
                            '${ayah.surahName} - ${ar ? 'آية' : 'Ayah'} ${_arabicNumber(ayah.ayah)}',
                        detail: ayah.note ??
                            (ar
                                ? 'صفحة ${_arabicNumber(ayah.page)}'
                                : 'Page ${ayah.page}'),
                        leading: CircleAvatar(
                          backgroundColor: QuranAyahMarksService
                              .highlightColors[ayah.colorIndex.clamp(
                                0,
                                QuranAyahMarksService.highlightColors.length -
                                    1,
                              )],
                          radius: 13,
                        ),
                        onTap: () => unawaited(
                          _open(
                            QuranReaderScreen(
                              initialPage: ayah.page,
                              initialSurahNumber: ayah.surah,
                            ),
                          ),
                        ),
                        onRemove: () async {
                          await QuranAyahMarksService.setHighlight(
                            ayah.surah,
                            ayah.ayah,
                            null,
                          );
                          if (mounted) unawaited(_load());
                        },
                      ),
                  ],
                  if (bookmarks.isNotEmpty) ...<Widget>[
                    sectionTitle(
                      ar ? 'علامات المصحف' : 'Quran bookmarks',
                      Icons.bookmark_rounded,
                    ),
                    for (final int page in bookmarks)
                      itemCard(
                        heading: ar
                            ? 'صفحة ${_arabicNumber(page)}'
                            : 'Page $page',
                        detail: ar ? 'علامة مرجعية في المصحف' : 'Quran bookmark',
                        onTap: () => unawaited(
                          _open(QuranReaderScreen(initialPage: page)),
                        ),
                        onRemove: () {
                          state.toggleBookmark(page);
                          setState(() {});
                        },
                      ),
                  ],
                  if (_adhkar.isNotEmpty) ...<Widget>[
                    sectionTitle(
                      ar ? 'أذكار مفضلة' : 'Favorite adhkar',
                      Icons.format_quote_rounded,
                    ),
                    for (final _FavoriteDhikr dhikr in _adhkar)
                      itemCard(
                        heading: dhikr.item.title,
                        detail:
                            '${strings.adhkarSectionName(dhikr.sectionId)} - ${dhikr.item.text}',
                        onTap: () => unawaited(
                          _open(
                            AdhkarSectionScreen(
                              sectionId: dhikr.sectionId,
                              controller: _adhkarController,
                            ),
                          ),
                        ),
                        onRemove: () {
                          _adhkarController.toggleFavorite(dhikr.key);
                          unawaited(_load());
                        },
                      ),
                  ],
                  if (_books.isNotEmpty) ...<Widget>[
                    sectionTitle(
                      ar ? 'كتب مفضلة' : 'Favorite books',
                      Icons.library_books_rounded,
                    ),
                    for (final LibraryFavoriteBook book in _books)
                      itemCard(
                        heading: book.title,
                        detail: book.author,
                        onTap: () => unawaited(
                          _open(LibraryScreen(openBookTitle: book.title)),
                        ),
                        onRemove: () async {
                          await removeLibraryFavoriteBook(book.id);
                          if (mounted) unawaited(_load());
                        },
                      ),
                  ],
                  if (_stations.isNotEmpty) ...<Widget>[
                    sectionTitle(
                      ar ? 'إذاعات مفضلة' : 'Favorite stations',
                      Icons.radio_rounded,
                    ),
                    for (final RadioFavoriteStation station in _stations)
                      itemCard(
                        heading: station.name,
                        detail: station.description,
                        onTap: () => unawaited(
                          _open(
                            QuranRadioScreen(openStationName: station.name),
                          ),
                        ),
                        onRemove: () async {
                          await removeRadioFavoriteStation(station.id);
                          if (mounted) unawaited(_load());
                        },
                      ),
                  ],
                ],
              ),
      ),
    );
  }
}
