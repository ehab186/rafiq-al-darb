import 'package:material_ui/material_ui.dart';

import '../../l10n/app_strings.dart';
import '../../services/quran_translation_service.dart';
import '../../theme/app_colors.dart';

const Color _sheetBackground = Color(0xFFF3ECDC);
const Color _cardBackground = Color(0xFFF7F0E2);
const Color _ink = Color(0xFF132A24);
const Color _secondaryInk = Color(0xFF4C5F55);

/// اختيار لغة ترجمة معاني القرآن الكريم: كل لغة باسمها العربي
/// وتحته اسمها بلغتها، والاختيار يتحفظ، والترجمة المختارة
/// تتحمّل مرة واحدة لتعمل أوفلاين.
Future<void> showTranslationPickerSheet(BuildContext context) {
  return showModalBottomSheet<void>(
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
    builder: (BuildContext sheetContext) => const _TranslationPickerSheet(),
  );
}

class _TranslationPickerSheet extends StatefulWidget {
  const _TranslationPickerSheet();

  @override
  State<_TranslationPickerSheet> createState() =>
      _TranslationPickerSheetState();
}

class _TranslationPickerSheetState extends State<_TranslationPickerSheet> {
  QuranTranslation _selected = QuranTranslation.english;
  final Map<QuranTranslation, bool> _downloaded =
      <QuranTranslation, bool>{};
  QuranTranslation? _downloading;
  double _progress = 0;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final QuranTranslation selected =
        await QuranTranslationService.defaultTranslation();
    final Map<QuranTranslation, bool> downloaded =
        <QuranTranslation, bool>{};
    for (final QuranTranslation translation in QuranTranslation.values) {
      downloaded[translation] =
          await QuranTranslationService.isDownloaded(translation);
    }
    if (!mounted) return;
    setState(() {
      _selected = selected;
      _downloaded.addAll(downloaded);
    });
  }

  Future<void> _choose(QuranTranslation translation) async {
    await QuranTranslationService.setDefaultTranslation(translation);
    if (!mounted) return;
    setState(() => _selected = translation);
    if (_downloaded[translation] != true) {
      await _download(translation);
    }
  }

  Future<void> _download(QuranTranslation translation) async {
    if (_downloading != null) return;
    setState(() {
      _downloading = translation;
      _progress = 0;
    });
    final bool ok = await QuranTranslationService.downloadAll(
      translation,
      onProgress: (double p) {
        if (mounted) setState(() => _progress = p);
      },
    );
    if (!mounted) return;
    setState(() {
      _downloading = null;
      if (ok) _downloaded[translation] = true;
    });
    final bool isArabic = AppStrings.of(context).isArabic;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          ok
              ? (isArabic
                    ? 'تم تحميل ترجمة ${translation.nameAr} وتعمل الآن بدون إنترنت'
                    : '${translation.nameNative} downloaded and works offline')
              : (isArabic
                    ? 'تعذّر التحميل، تأكد من الإنترنت وحاول مرة أخرى'
                    : 'Download failed, check your connection and retry'),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final bool isArabic = AppStrings.of(context).isArabic;
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Row(
              children: <Widget>[
                const SizedBox(width: 48),
                Expanded(
                  child: Text(
                    isArabic
                        ? 'لغات الترجمة المتاحة'
                        : 'Available translation languages',
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      color: _ink,
                      fontSize: 20,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                IconButton(
                  onPressed: () => Navigator.of(context).pop(),
                  tooltip: isArabic ? 'إغلاق' : 'Close',
                  icon: const Icon(
                    Icons.close_rounded,
                    size: 28,
                    color: _ink,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            for (final QuranTranslation translation
                in QuranTranslation.values) ...<Widget>[
              _translationTile(translation, isArabic),
              Divider(
                height: 1,
                color: AppColors.gold.withAlpha(120),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _translationTile(QuranTranslation translation, bool isArabic) {
    final bool selected = _selected == translation;
    final bool downloaded = _downloaded[translation] == true;
    final bool downloading = _downloading == translation;
    final String status = isArabic
        ? 'مدمجة في التطبيق — تعمل بدون إنترنت'
        : 'Built into the app — works offline';
    return Material(
      color: selected ? AppColors.deepGreen : _cardBackground,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: downloading ? null : () => _choose(translation),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          child: Row(
            children: <Widget>[
              Icon(
                selected
                    ? Icons.check_circle_rounded
                    : Icons.translate_rounded,
                color: selected ? Colors.white : AppColors.deepGreen,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      isArabic ? translation.nameAr : translation.nameNative,
                      style: TextStyle(
                        color: selected ? Colors.white : _ink,
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      isArabic ? translation.nameNative : translation.nameAr,
                      style: TextStyle(
                        color: selected
                            ? Colors.white.withAlpha(210)
                            : _secondaryInk,
                        fontSize: 12.5,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      status,
                      style: TextStyle(
                        color: selected
                            ? Colors.white.withAlpha(210)
                            : _secondaryInk,
                        fontSize: 12.5,
                      ),
                    ),
                    if (downloading) ...<Widget>[
                      const SizedBox(height: 8),
                      LinearProgressIndicator(
                        value: _progress > 0 ? _progress : null,
                        color: AppColors.gold,
                      ),
                    ],
                  ],
                ),
              ),
              if (!downloaded && !downloading)
                IconButton(
                  icon: Icon(
                    Icons.cloud_download_rounded,
                    color: selected ? Colors.white : AppColors.deepGreen,
                  ),
                  tooltip: isArabic ? 'تحميل' : 'Download',
                  onPressed: () => _download(translation),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
