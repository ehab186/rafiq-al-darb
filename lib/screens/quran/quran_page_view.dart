import 'package:material_ui/material_ui.dart';

import '../../l10n/app_strings.dart';
import '../../models/quran_index.dart';
import '../../theme/app_colors.dart';

/// ألوان ورق المصحف المتاحة في خيارات المظاهر.
class QuranPagePalette {
  const QuranPagePalette({
    required this.nameAr,
    required this.nameEn,
    required this.background,
    required this.ink,
  });

  final String nameAr;
  final String nameEn;
  final Color background;
  final Color ink;

  static const List<QuranPagePalette> all = <QuranPagePalette>[
    QuranPagePalette(
      nameAr: 'كريمي',
      nameEn: 'Cream',
      background: Color(0xFFF5F0E5),
      ink: AppColors.deepGreen,
    ),
    QuranPagePalette(
      nameAr: 'أبيض دافئ',
      nameEn: 'Warm white',
      background: Color(0xFFFFFCF5),
      ink: AppColors.deepGreen,
    ),
    QuranPagePalette(
      nameAr: 'أخضر فاتح',
      nameEn: 'Sage',
      background: Color(0xFFE7EEDF),
      ink: AppColors.deepGreen,
    ),
  ];

  static QuranPagePalette byIndex(int index) {
    if (index < 0 || index >= all.length) {
      return all.first;
    }
    return all[index];
  }
}

/// صفحة مصحف بإطار ذهبي وشريط أخضر علوي وبسملة عند بداية السورة.
///
/// لا تعرض هذه المرحلة نصًا قرآنيًا لأن النص الموثق غير مضمّن بعد؛ تعرض
/// البيانات الوصفية للصفحة مع توضيح ذلك.
class QuranPageSheet extends StatelessWidget {
  const QuranPageSheet({
    required this.index,
    required this.page,
    this.surahOverride,
    required this.paletteIndex,
    required this.fontSize,
    super.key,
  });

  final QuranIndex index;
  final int page;

  /// السورة المختارة من الفهرس إن كانت الصفحة بداية أكثر من سورة.
  ///
  /// عند اختيار سورة مثل «الناس» من الفهرس تُعرض بياناتها وبسملتها حتى لو
  /// كانت تشترك في الصفحة مع «الإخلاص» و«الفلق». عند غيابها تُستخدم السورة
  /// الافتراضية للصفحة من [QuranIndex.surahForPage].
  final SurahInfo? surahOverride;

  final int paletteIndex;
  final double fontSize;

  @override
  Widget build(BuildContext context) {
    final AppStrings strings = AppStrings.of(context);
    final QuranPagePalette palette = QuranPagePalette.byIndex(paletteIndex);
    final SurahInfo surah = surahOverride ?? index.surahForPage(page);
    final bool showBasmala = surah.startPage == page && surah.number != 9;
    final bool isArabic = strings.isArabic;
    final Color softInk = palette.ink.withAlpha(185);

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Container(
        decoration: BoxDecoration(
          color: palette.background,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppColors.gold, width: 2.5),
          boxShadow: const <BoxShadow>[
            BoxShadow(
              color: Color(0x33000000),
              blurRadius: 12,
              offset: Offset(0, 5),
            ),
          ],
        ),
        padding: const EdgeInsets.all(5),
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: AppColors.gold.withAlpha(150)),
          ),
          clipBehavior: Clip.antiAlias,
          child: Column(
            children: <Widget>[
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 9,
                ),
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.centerRight,
                    end: Alignment.centerLeft,
                    colors: <Color>[AppColors.emerald, AppColors.deepGreen],
                  ),
                ),
                child: Row(
                  children: <Widget>[
                    Expanded(
                      child: Text(
                        isArabic ? surah.nameAr : surah.nameEn,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: AppColors.cream,
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 9,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.gold,
                        borderRadius: BorderRadius.circular(99),
                      ),
                      child: Text(
                        strings.juzLabel(index.juzForPage(page)),
                        style: const TextStyle(
                          color: AppColors.deepGreen,
                          fontSize: 10.5,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(14, 12, 14, 10),
                  child: Column(
                    children: <Widget>[
                      if (showBasmala) ...<Widget>[
                        Text(
                          AppStrings.basmala,
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: palette.ink,
                            fontSize: fontSize,
                            fontWeight: FontWeight.w600,
                            height: 1.9,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: <Widget>[
                            _OrnamentLine(color: AppColors.gold.withAlpha(140)),
                            const SizedBox(width: 8),
                            const Icon(
                              Icons.star_rounded,
                              size: 10,
                              color: AppColors.gold,
                            ),
                            const SizedBox(width: 8),
                            _OrnamentLine(color: AppColors.gold.withAlpha(140)),
                          ],
                        ),
                        const SizedBox(height: 10),
                      ],
                      Wrap(
                        alignment: WrapAlignment.center,
                        spacing: 6,
                        runSpacing: 6,
                        children: <Widget>[
                          _MetaChip(
                            label: strings.surahType(surah.isMeccan),
                            palette: palette,
                          ),
                          _MetaChip(
                            label: strings.verses(surah.ayahCount),
                            palette: palette,
                          ),
                          _MetaChip(
                            label: strings.hizbLabel(index.hizbForPage(page)),
                            palette: palette,
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: palette.ink.withAlpha(12),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: AppColors.gold.withAlpha(110),
                          ),
                        ),
                        child: Column(
                          children: <Widget>[
                            Icon(
                              Icons.menu_book_rounded,
                              size: 34,
                              color: AppColors.emerald.withAlpha(170),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              strings.quranContentUnavailableTitle,
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                color: palette.ink,
                                fontSize: 14,
                                fontWeight: FontWeight.w800,
                                height: 1.4,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              strings.quranContentUnavailableBody,
                              textAlign: TextAlign.center,
                              textDirection:
                                  isArabic ? TextDirection.rtl : TextDirection.ltr,
                              style: TextStyle(
                                color: softInk,
                                fontSize: 11.5,
                                height: 1.6,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.only(bottom: 9, top: 2),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(99),
                    border: Border.all(color: AppColors.gold, width: 1.3),
                  ),
                  child: Text(
                    '$page',
                    style: TextStyle(
                      color: palette.ink,
                      fontSize: 12.5,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _OrnamentLine extends StatelessWidget {
  const _OrnamentLine({required this.color, super.key});

  final Color color;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 54,
      child: Divider(height: 1, thickness: 1, color: color),
    );
  }
}

class _MetaChip extends StatelessWidget {
  const _MetaChip({required this.label, required this.palette, super.key});

  final String label;
  final QuranPagePalette palette;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        color: palette.ink.withAlpha(14),
        borderRadius: BorderRadius.circular(99),
        border: Border.all(color: AppColors.gold.withAlpha(120)),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: palette.ink,
          fontSize: 10.5,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}
