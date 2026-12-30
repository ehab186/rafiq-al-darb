import 'package:material_ui/material_ui.dart';

import '../../app.dart';
import '../../l10n/app_strings.dart';
import '../../models/reading_mode.dart';
import '../../state/app_state.dart';
import '../../theme/app_colors.dart';
import '../../widgets/info_dialog.dart';
import 'quran_audio_screen.dart';
import 'quran_page_view.dart';
import 'quran_search_sheet.dart';
import 'quran_tafsir_sheet.dart';
import 'quran_translation_sheet.dart';

/// نافذة خيارات القراءة: الوضع، الصوتيات، التفسير، الترجمة، البحث، المساعدة،
/// والمظاهر وحجم الخط. تعيد رقم صفحة إن اختار المستخدم علامة مرجعية.
Future<int?> showReadingOptionsSheet(
  BuildContext context, {
  int currentSurah = 1,
  String? currentSurahName,
}) {
  return showModalBottomSheet<int>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    builder: (BuildContext sheetContext) => _ReadingOptionsSheet(
      currentSurah: currentSurah,
      currentSurahName: currentSurahName,
    ),
  );
}

class _ReadingOptionsSheet extends StatelessWidget {
  const _ReadingOptionsSheet({
    this.currentSurah = 1,
    this.currentSurahName,
  });

  final int currentSurah;
  final String? currentSurahName;

  Future<void> _pickBookmark(
    BuildContext context,
    AppState state,
    AppStrings strings,
  ) async {
    final List<int> pages = state.bookmarks.toList()..sort();
    if (pages.isEmpty) {
      showInfoDialog(context, strings.bookmarks, strings.noBookmarks);
      return;
    }
    final int? selected = await showDialog<int>(
      context: context,
      builder: (BuildContext dialogContext) {
        return AlertDialog(
          title: Row(
            children: <Widget>[
              Expanded(child: Text(strings.bookmarks)),
              IconButton(
                onPressed: () => Navigator.of(dialogContext).pop(),
                tooltip: strings.close,
                icon: const Icon(Icons.close_rounded, size: 26),
              ),
            ],
          ),
          content: ConstrainedBox(
            constraints: BoxConstraints(
              maxHeight: MediaQuery.sizeOf(dialogContext).height * 2 / 3,
            ),
            child: SizedBox(
              width: double.maxFinite,
            child: ListView(
              shrinkWrap: true,
              children: <Widget>[
                for (final int page in pages)
                  ListTile(
                    dense: true,
                    leading: const Icon(
                      Icons.bookmark_rounded,
                      color: AppColors.gold,
                    ),
                    title: Text(strings.bookmarkPage(page)),
                    trailing: const Icon(Icons.chevron_left_rounded),
                    onTap: () => Navigator.of(dialogContext).pop(page),
                  ),
              ],
              ),
            ),
          ),
          actions: <Widget>[
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: Text(strings.close),
            ),
          ],
        );
      },
    );
    if (selected != null && context.mounted) {
      Navigator.of(context).pop(selected);
    }
  }

  @override
  Widget build(BuildContext context) {
    final AppState state = AppScope.of(context);
    final AppStrings strings = AppStrings.of(context);
    final ColorScheme colors = Theme.of(context).colorScheme;
    final bool isArabic = strings.isArabic;

    return ConstrainedBox(
      constraints: BoxConstraints(
        // تلتين الشاشة بس عشان يبان المصحف فوق الشيت.
        maxHeight: MediaQuery.sizeOf(context).height * 2 / 3,
      ),
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(18, 0, 18, 26),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Row(
              children: <Widget>[
                Expanded(
                  child: Text(
                    strings.readingToolsTitle,
                    style: TextStyle(
                      color: colors.onSurface,
                      fontSize: 17,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                IconButton(
                  onPressed: () => Navigator.of(context).pop(),
                  tooltip: strings.close,
                  icon: const Icon(Icons.close_rounded, size: 26),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Text(
              strings.readingMode,
              style: TextStyle(
                color: colors.onSurface,
                fontSize: 13.5,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 8),
            SegmentedButton<ReadingMode>(
              showSelectedIcon: false,
              segments: <ButtonSegment<ReadingMode>>[
                ButtonSegment<ReadingMode>(
                  value: ReadingMode.vertical,
                  icon: const Icon(Icons.arrow_downward_rounded, size: 18),
                  label: Text(strings.vertical),
                ),
                ButtonSegment<ReadingMode>(
                  value: ReadingMode.horizontal,
                  icon: const Icon(Icons.arrow_forward_rounded, size: 18),
                  label: Text(strings.horizontal),
                ),
              ],
              selected: <ReadingMode>{state.readingMode},
              onSelectionChanged: (Set<ReadingMode> selection) {
                state.setReadingMode(selection.first);
              },
            ),
            const SizedBox(height: 18),
            Row(
              children: <Widget>[
                Icon(Icons.text_fields_rounded, size: 18, color: colors.primary),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    strings.fontSize,
                    style: TextStyle(
                      color: colors.onSurface,
                      fontSize: 13.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                Text(
                  '${state.fontSize}',
                  style: TextStyle(
                    color: colors.primary,
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
            ),
            Slider(
              value: state.fontSize.toDouble(),
              min: 18,
              max: 36,
              divisions: 18,
              label: '${state.fontSize}',
              onChanged: (double value) => state.setFontSize(value.round()),
            ),
            const SizedBox(height: 6),
            Text(
              strings.appearance,
              style: TextStyle(
                color: colors.onSurface,
                fontSize: 13.5,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 10),
            Row(
              children: <Widget>[
                for (int i = 0; i < QuranPagePalette.all.length; i++)
                  Padding(
                    padding: const EdgeInsetsDirectional.only(end: 10),
                    child: Tooltip(
                      message: isArabic
                          ? QuranPagePalette.all[i].nameAr
                          : QuranPagePalette.all[i].nameEn,
                      child: InkWell(
                        onTap: () => state.setQuranPageColor(i),
                        customBorder: const CircleBorder(),
                        child: Container(
                          width: 44,
                          height: 44,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: QuranPagePalette.all[i].background,
                            border: Border.all(
                              color: state.quranPageColor == i
                                  ? AppColors.gold
                                  : colors.outlineVariant,
                              width: state.quranPageColor == i ? 3 : 1.2,
                            ),
                          ),
                          child: state.quranPageColor == i
                              ? Icon(
                                  Icons.check_rounded,
                                  color: QuranPagePalette.all[i].ink,
                                  size: 20,
                                )
                              : null,
                        ),
                      ),
                    ),
                  ),
                const Spacer(),
                Text(
                  strings.pageColor,
                  style: TextStyle(
                    color: colors.onSurfaceVariant,
                    fontSize: 12,
                  ),
                ),
              ],
            ),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              dense: true,
              value: state.isDark,
              secondary: Icon(
                state.isDark
                    ? Icons.dark_mode_outlined
                    : Icons.light_mode_outlined,
                size: 20,
              ),
              title: Text(
                strings.nightMode,
                style: TextStyle(
                  color: colors.onSurface,
                  fontSize: 13.5,
                  fontWeight: FontWeight.w700,
                ),
              ),
              onChanged: (bool value) {
                state.setThemeMode(value ? ThemeMode.dark : ThemeMode.light);
              },
            ),
            const SizedBox(height: 6),
            Divider(height: 1, color: colors.outlineVariant),
            _OptionTile(
              icon: Icons.headphones_rounded,
              title: strings.audio,
              subtitle: isArabic
                  ? 'قائمة القراء المعتمدين وتحميل التلاوات أونلاين'
                  : 'Approved reciters and online recitation downloads',
              onTap: () {
                // الصوتيات استثناء: شيت شبه كامل عشان قائمة القراء تبان
                // وتتمرر، ويتبقى فوقه قد الهيدر يبان فيه المصحف،
                // والدوس على الجزء الظاهر يقفله. باقي الأبواب تلتين.
                showModalBottomSheet<void>(
                  context: context,
                  isScrollControlled: true,
                  isDismissible: true,
                  enableDrag: true,
                  useSafeArea: true,
                  showDragHandle: true,
                  constraints: BoxConstraints(
                    maxHeight: MediaQuery.sizeOf(context).height * 0.89,
                  ),
                  shape: const RoundedRectangleBorder(
                    borderRadius: BorderRadius.vertical(
                      top: Radius.circular(24),
                    ),
                  ),
                  clipBehavior: Clip.antiAlias,
                  builder: (BuildContext sheetContext) => SizedBox(
                    height: MediaQuery.sizeOf(sheetContext).height * 0.89,
                    child: QuranAudioScreen(
                      currentSurah: currentSurah,
                      currentSurahName: currentSurahName,
                    ),
                  ),
                );
              },
            ),
            Divider(height: 1, color: colors.outlineVariant),
            _OptionTile(
              icon: Icons.menu_book_rounded,
              title: strings.tafsir,
              subtitle: isArabic
                  ? 'اختيار التفسير (الميسر - ابن كثير)\nنخبة من العلماء'
                  : 'Choose tafsir (Al-Muyassar - Ibn Kathir)',
              onTap: () => showTafsirPickerSheet(context),
            ),
            Divider(height: 1, color: colors.outlineVariant),
            _OptionTile(
              icon: Icons.translate_rounded,
              title: strings.translation,
              subtitle: isArabic
                  ? 'اختيار لغات ترجمة معاني القرآن الكريم'
                  : 'Choose languages for translations of the meanings',
              onTap: () => showTranslationPickerSheet(context),
            ),
            Divider(height: 1, color: colors.outlineVariant),
            _OptionTile(
              icon: Icons.search_rounded,
              title: strings.searchQuran,
              subtitle: isArabic
                  ? 'بحث نصي دقيق في آيات القرآن الكريم'
                  : 'Precise text search in the verses',
              onTap: () async {
                final int? page = await showQuranSearchSheet(context);
                if (page != null && context.mounted) {
                  Navigator.of(context).pop(page);
                }
              },
            ),
            Divider(height: 1, color: colors.outlineVariant),
            _OptionTile(
              icon: Icons.help_outline_rounded,
              title: strings.help,
              subtitle: isArabic
                  ? 'شرح موجز لكل ميزة: الخط، التظليل، التكرار، التمرير وغيرها'
                  : 'A brief guide to each feature: font, highlighting, repeat, scrolling and more',
              onTap: () => _showHelpSheet(context, strings),
            ),
            Divider(height: 1, color: colors.outlineVariant),
            _OptionTile(
              icon: Icons.bookmark_rounded,
              title: strings.bookmarks,
              subtitle: isArabic
                  ? 'حفظ صفحاتك والرجوع إليها بسرعة'
                  : 'Save your pages and return to them quickly',
              onTap: () => _pickBookmark(context, state, strings),
            ),
          ],
        ),
      ),
    );
  }
}

class _OptionTile extends StatelessWidget {
  const _OptionTile({
    required this.icon,
    required this.title,
    required this.onTap,
    this.subtitle,
  });

  final IconData icon;
  final String title;
  final String? subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      contentPadding: EdgeInsets.zero,
      dense: true,
      leading: Icon(icon, size: 21),
      title: Text(
        title,
        style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
      ),
      subtitle: subtitle == null
          ? null
          : Text(
              subtitle!,
              style: TextStyle(
                fontSize: 11.5,
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
      trailing: const Icon(Icons.chevron_left_rounded, size: 20),
      onTap: onTap,
    );
  }
}

void _showHelpSheet(BuildContext context, AppStrings strings) {
  showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    // خلفية الصفحة الرئيسية في الوضع الفاتح (palette.page في home_screen).
    backgroundColor: const Color(0xFFF3ECDC),
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (BuildContext sheetContext) => _HelpSheet(strings: strings),
  );
}

class _HelpSheet extends StatelessWidget {
  const _HelpSheet({required this.strings});

  final AppStrings strings;

  @override
  Widget build(BuildContext context) {
    final bool ar = strings.isArabic;
    final List<(IconData, String, String)> items = <(IconData, String, String)>[
      (
        Icons.swap_vert_rounded,
        ar ? 'التمرير الرأسي والأفقي' : 'Vertical and horizontal reading',
        ar
            ? 'بدّل بين الوضعين من أدوات القراءة. في الرأسي مرّر لأعلى ولأسفل، وفي الأفقي اسحب يمينًا ويسارًا للتنقل بين الصفحات.'
            : 'Switch modes in reading tools. Scroll up and down in vertical mode, and swipe sideways to move between pages in horizontal mode.',
      ),
      (
        Icons.keyboard_double_arrow_down_rounded,
        ar ? 'التمرير التلقائي' : 'Auto-scroll',
        ar
            ? 'من زر السهمين أعلى المصحف: تمرير هادئ بعشر سرعات، مع إيقاف وتشغيل وزائد وناقص للسرعة وإكس لإلغاء الصندوق.'
            : 'From the double-arrow button at the top: gentle scrolling at ten speeds, with play/pause, speed controls, and an X to close the box.',
      ),
      (
        Icons.text_fields_rounded,
        ar ? 'حجم الخط' : 'Font size',
        ar
            ? 'من حرفَي T أعلى المصحف بعد «ج» الجزء وقبل زر التمرير: T الصغيرة تصغّر وT الكبيرة تكبّر، أو من منزلق حجم الخط في أدوات القراءة، من ١٨ إلى ٣٦.'
            : 'Use the two T buttons at the top, after the Juz pill and before auto-scroll: small T reduces and big T enlarges. You can also use the font-size slider in reading tools, from 18 to 36.',
      ),
      (
        Icons.bookmark_rounded,
        ar ? 'العلامة المرجعية' : 'Bookmark',
        ar
            ? 'أيقونة العلامة أعلى المصحف تحفظ الصفحة الحالية، وتجد علاماتك في أدوات القراءة للرجوع لأي صفحة.'
            : 'The bookmark icon at the top saves the current page; find your bookmarks in reading tools to return to any page.',
      ),
      (
        Icons.list_rounded,
        ar ? 'الفهرس والانتقال' : 'Index and navigation',
        ar
            ? 'من أيقونة الفهرس أعلى المصحف: تصفح السور والأجزاء أو انتقل لأي صفحة برقمها.'
            : 'From the index icon at the top: browse surahs and ajza, or jump to any page by number.',
      ),
      (
        Icons.dark_mode_outlined,
        ar ? 'الوضع الليلي وألوان الصفحة' : 'Night mode and page colors',
        ar
            ? 'اختر لون ورق المصحف وفعّل الوضع الليلي من أدوات القراءة بما يريح عينك.'
            : 'Choose the page color and enable night mode in reading tools for comfortable reading.',
      ),
      (
        Icons.tune_rounded,
        ar ? 'أدوات القراءة' : 'Reading tools',
        ar
            ? 'أيقونة الضبط أعلى المصحف تجمع وضع القراءة وحجم الخط والألوان والعلامات والمساعدة. الصوتيات متاحة للتشغيل والتحميل، واضغط على أي آية لعرض تفسيرها، والترجمة متاحة بسبع لغات منها العربية النص الأصلي، والبحث النصي في آيات المصحف متاح من باب البحث.' 
            : 'The settings icon at the top gathers reading mode, font size, colors, bookmarks, and help. Audio is available for streaming and download; tap any ayah to see its tafsir; translation is available in seven languages including the Arabic original text; text search in the verses is available from the search door.',
      ),
    ];
    return ConstrainedBox(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.sizeOf(context).height * 2 / 3,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          const SizedBox(height: 10),
          Container(
            width: 44,
            height: 5,
            decoration: BoxDecoration(
              color: const Color(0xFF132A24).withAlpha(70),
              borderRadius: BorderRadius.circular(3),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 10),
            child: Row(
              children: <Widget>[
                Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: const Color(0xFF7A5518),
                      width: 1.6,
                    ),
                  ),
                  child: const Icon(
                    Icons.question_mark_rounded,
                    color: Color(0xFF7A5518),
                    size: 22,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    strings.help,
                    style: const TextStyle(
                      color: Color(0xFF132A24),
                      fontSize: 21,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                IconButton(
                  onPressed: () => Navigator.of(context).pop(),
                  icon: const Icon(
                    Icons.close_rounded,
                    color: Color(0xFF132A24),
                  ),
                ),
              ],
            ),
          ),
          const Divider(height: 1, color: Color(0xFFA6977C)),
          Flexible(
            child: ListView.separated(
              shrinkWrap: true,
              padding: const EdgeInsets.fromLTRB(18, 6, 18, 24),
              itemCount: items.length,
              separatorBuilder: (BuildContext context, int index) =>
                  const Divider(height: 1, color: Color(0xFFA6977C)),
              itemBuilder: (BuildContext context, int index) {
                final (IconData icon, String title, String body) = items[index];
                return Padding(
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Container(
                        width: 46,
                        height: 46,
                        decoration: BoxDecoration(
                          color: const Color(0xFFF7F0E2),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Icon(
                          icon,
                          color: const Color(0xFF7A5518),
                          size: 24,
                        ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            Text(
                              title,
                              style: const TextStyle(
                                color: Color(0xFF132A24),
                                fontSize: 16.5,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            const SizedBox(height: 5),
                            Text(
                              body,
                              style: const TextStyle(
                                color: Color(0xFF2E4238),
                                fontSize: 15.5,
                                height: 1.65,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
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
