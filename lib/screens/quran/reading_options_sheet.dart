import 'package:material_ui/material_ui.dart';

import '../../app.dart';
import '../../l10n/app_strings.dart';
import '../../models/reading_mode.dart';
import '../../state/app_state.dart';
import '../../theme/app_colors.dart';
import '../../widgets/info_dialog.dart';
import 'quran_page_view.dart';

/// نافذة خيارات القراءة: الوضع، الصوتيات، التفسير، الترجمة، البحث، المساعدة،
/// والمظاهر وحجم الخط. تعيد رقم صفحة إن اختار المستخدم علامة مرجعية.
Future<int?> showReadingOptionsSheet(BuildContext context) {
  return showModalBottomSheet<int>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    builder: (BuildContext sheetContext) => const _ReadingOptionsSheet(),
  );
}

class _ReadingOptionsSheet extends StatelessWidget {
  const _ReadingOptionsSheet({super.key});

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
          title: Text(strings.bookmarks),
          content: SizedBox(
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
        maxHeight: MediaQuery.sizeOf(context).height * 0.86,
      ),
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(18, 0, 18, 26),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Text(
              strings.readingToolsTitle,
              style: TextStyle(
                color: colors.onSurface,
                fontSize: 17,
                fontWeight: FontWeight.w800,
              ),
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
              subtitle: strings.notAvailableYet,
              onTap: () => showInfoDialog(
                context,
                strings.audio,
                strings.audioNote,
              ),
            ),
            _OptionTile(
              icon: Icons.menu_book_rounded,
              title: strings.tafsir,
              subtitle: strings.notAvailableYet,
              onTap: () => showInfoDialog(
                context,
                strings.tafsir,
                strings.tafsirNote,
              ),
            ),
            _OptionTile(
              icon: Icons.translate_rounded,
              title: strings.translation,
              subtitle: strings.notAvailableYet,
              onTap: () => showInfoDialog(
                context,
                strings.translation,
                strings.translationNote,
              ),
            ),
            _OptionTile(
              icon: Icons.search_rounded,
              title: strings.searchQuran,
              subtitle: strings.notAvailableYet,
              onTap: () => showInfoDialog(
                context,
                strings.searchQuran,
                strings.searchNote,
              ),
            ),
            _OptionTile(
              icon: Icons.help_outline_rounded,
              title: strings.help,
              onTap: () => showInfoDialog(
                context,
                strings.help,
                strings.helpBody,
              ),
            ),
            _OptionTile(
              icon: Icons.bookmark_rounded,
              title: strings.bookmarks,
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
    super.key,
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
              style: const TextStyle(fontSize: 11.5),
            ),
      trailing: const Icon(Icons.chevron_left_rounded, size: 20),
      onTap: onTap,
    );
  }
}
