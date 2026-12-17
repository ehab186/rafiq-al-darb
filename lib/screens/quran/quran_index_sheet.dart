import 'package:material_ui/material_ui.dart';

import '../../l10n/app_strings.dart';
import '../../models/quran_index.dart';
import '../../theme/app_colors.dart';

/// نافذة فهرس القرآن السفلية: ثلاثة تبويبات (السور/الأجزاء/الانتقال إلى صفحة)
/// مع بحث في السور، وتعيد الصفحة المختارة مع رقم السورة إن اختيرت سورة.
Future<QuranPageSelection?> showQuranIndexSheet(
  BuildContext context, {
  required QuranIndex index,
  required int currentPage,
}) {
  return showModalBottomSheet<QuranPageSelection>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    builder: (BuildContext sheetContext) {
      return _QuranIndexSheet(index: index, currentPage: currentPage);
    },
  );
}

class _QuranIndexSheet extends StatelessWidget {
  const _QuranIndexSheet({
    required this.index,
    required this.currentPage,
    super.key,
  });

  final QuranIndex index;
  final int currentPage;

  @override
  Widget build(BuildContext context) {
    final AppStrings strings = AppStrings.of(context);
    final ColorScheme colors = Theme.of(context).colorScheme;

    return SizedBox(
      height: MediaQuery.sizeOf(context).height * 0.82,
      child: DefaultTabController(
        length: 3,
        child: Column(
          children: <Widget>[
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
              child: Text(
                strings.quranIndexTitle,
                style: TextStyle(
                  color: colors.onSurface,
                  fontSize: 17,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
            TabBar(
              labelStyle: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w700,
              ),
              labelPadding: const EdgeInsets.symmetric(horizontal: 4),
              tabs: <Widget>[
                Tab(text: strings.surahsTab),
                Tab(text: strings.juzsTab),
                Tab(text: strings.pageTab),
              ],
            ),
            Expanded(
              child: TabBarView(
                children: <Widget>[
                  _SurahsTab(index: index),
                  _JuzsTab(index: index),
                  _PageTab(currentPage: currentPage),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SurahsTab extends StatefulWidget {
  const _SurahsTab({required this.index, super.key});

  final QuranIndex index;

  @override
  State<_SurahsTab> createState() => _SurahsTabState();
}

class _SurahsTabState extends State<_SurahsTab> {
  final TextEditingController _searchController = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final AppStrings strings = AppStrings.of(context);
    final ColorScheme colors = Theme.of(context).colorScheme;
    final String q = _query.trim().toLowerCase();
    final List<SurahInfo> items = q.isEmpty
        ? widget.index.surahs
        : widget.index.surahs
            .where(
              (SurahInfo surah) =>
                  surah.nameAr.toLowerCase().contains(q) ||
                  surah.nameEn.toLowerCase().contains(q) ||
                  surah.number.toString() == q,
            )
            .toList();

    return Column(
      children: <Widget>[
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
          child: TextField(
            controller: _searchController,
            textInputAction: TextInputAction.search,
            onChanged: (String value) {
              setState(() {
                _query = value;
              });
            },
            decoration: InputDecoration(
              hintText: strings.searchSurahHint,
              prefixIcon: const Icon(Icons.search_rounded, size: 20),
              suffixIcon: _query.isEmpty
                  ? null
                  : IconButton(
                      onPressed: () {
                        _searchController.clear();
                        setState(() {
                          _query = '';
                        });
                      },
                      icon: const Icon(Icons.close_rounded, size: 18),
                    ),
              isDense: true,
              filled: true,
              fillColor: colors.surfaceContainer,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: BorderSide(color: colors.outlineVariant),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: BorderSide(color: colors.outlineVariant),
              ),
            ),
          ),
        ),
        Expanded(
          child: items.isEmpty
              ? Center(
                  child: Text(
                    strings.noResults,
                    style: TextStyle(color: colors.onSurfaceVariant),
                  ),
                )
              : ListView.builder(
                  padding: const EdgeInsets.only(bottom: 16),
                  itemCount: items.length,
                  itemBuilder: (BuildContext context, int position) {
                    final SurahInfo surah = items[position];
                    return ListTile(
                      dense: true,
                      leading: CircleAvatar(
                        radius: 18,
                        backgroundColor: AppColors.emerald,
                        child: Text(
                          '${surah.number}',
                          style: const TextStyle(
                            color: AppColors.cream,
                            fontSize: 12,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                      title: Text(
                        strings.isArabic ? surah.nameAr : surah.nameEn,
                        style: TextStyle(
                          color: colors.onSurface,
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      subtitle: Text(
                        strings.surahSubtitle(
                          isMeccan: surah.isMeccan,
                          ayahs: surah.ayahCount,
                          page: surah.startPage,
                        ),
                        style: TextStyle(
                          color: colors.onSurfaceVariant,
                          fontSize: 11.5,
                        ),
                      ),
                      trailing: const Icon(Icons.chevron_left_rounded, size: 20),
                      onTap: () => Navigator.of(context).pop(
                        QuranPageSelection(
                          page: surah.startPage,
                          surahNumber: surah.number,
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

class _JuzsTab extends StatelessWidget {
  const _JuzsTab({required this.index, super.key});

  final QuranIndex index;

  @override
  Widget build(BuildContext context) {
    final AppStrings strings = AppStrings.of(context);
    final ColorScheme colors = Theme.of(context).colorScheme;
    final int count = index.juzStartPages.length;

    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
      itemCount: count,
      itemBuilder: (BuildContext context, int position) {
        final int juzNumber = position + 1;
        final int startPage = index.juzStartPages[position];
        return Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: Material(
            color: colors.surfaceContainer,
            borderRadius: BorderRadius.circular(14),
            child: InkWell(
              borderRadius: BorderRadius.circular(14),
              onTap: () => Navigator.of(context).pop(
                QuranPageSelection(page: startPage),
              ),
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 12,
                ),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: colors.outlineVariant),
                ),
                child: Row(
                  children: <Widget>[
                    CircleAvatar(
                      radius: 17,
                      backgroundColor: AppColors.emerald,
                      child: Text(
                        '$juzNumber',
                        style: const TextStyle(
                          color: AppColors.cream,
                          fontSize: 12,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        strings.juzTitle(juzNumber),
                        style: TextStyle(
                          color: colors.onSurface,
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    Text(
                      strings.pageOf(startPage),
                      style: TextStyle(
                        color: colors.onSurfaceVariant,
                        fontSize: 12.5,
                      ),
                    ),
                    const SizedBox(width: 6),
                    const Icon(Icons.chevron_left_rounded, size: 20),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

class _PageTab extends StatefulWidget {
  const _PageTab({required this.currentPage, super.key});

  final int currentPage;

  @override
  State<_PageTab> createState() => _PageTabState();
}

class _PageTabState extends State<_PageTab> {
  final TextEditingController _controller = TextEditingController();
  String? _error;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _submit(AppStrings strings) {
    final int? page = int.tryParse(_controller.text.trim());
    if (page == null || page < 1 || page > QuranIndex.pageCount) {
      setState(() {
        _error = strings.invalidPage;
      });
      return;
    }
    Navigator.of(context).pop(QuranPageSelection(page: page));
  }

  @override
  Widget build(BuildContext context) {
    final AppStrings strings = AppStrings.of(context);
    final ColorScheme colors = Theme.of(context).colorScheme;
    final bool isArabic = strings.isArabic;

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Text(
            strings.pageNumberLabel(widget.currentPage),
            style: TextStyle(
              color: colors.onSurfaceVariant,
              fontSize: 13,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 14),
          TextField(
            controller: _controller,
            keyboardType: TextInputType.number,
            textInputAction: TextInputAction.go,
            textDirection: isArabic ? TextDirection.rtl : TextDirection.ltr,
            onChanged: (_) {
              if (_error != null) {
                setState(() {
                  _error = null;
                });
              }
            },
            onSubmitted: (_) => _submit(strings),
            decoration: InputDecoration(
              labelText: strings.pageTab,
              hintText: strings.enterPageHint,
              errorText: _error,
              prefixIcon: const Icon(Icons.menu_book_rounded, size: 20),
              border: const OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 16),
          FilledButton(
            onPressed: () => _submit(strings),
            style: FilledButton.styleFrom(
              minimumSize: const Size.fromHeight(48),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
            ),
            child: Text(strings.go),
          ),
        ],
      ),
    );
  }
}
