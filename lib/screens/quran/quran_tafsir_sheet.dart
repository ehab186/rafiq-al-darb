import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../l10n/app_strings.dart';
import '../../models/quran_content_models.dart';
import '../../services/quran_audio_service.dart';
import '../../services/quran_ayah_marks_service.dart';
import '../../services/quran_tafsir_service.dart';
import '../../services/quran_translation_service.dart';
import '../../theme/app_colors.dart';
import 'quran_page_view.dart' show quranArabicDigits;

const Color _sheetBackground = Color(0xFFF3ECDC);
const Color _cardBackground = Color(0xFFF7F0E2);
const Color _ink = Color(0xFF132A24);
const Color _secondaryInk = Color(0xFF4C5F55);

/// اختيار التفسير: التفسيران مدمجان في التطبيق يعملان بدون
/// إنترنت. الاختيار يتحفظ.
Future<void> showTafsirPickerSheet(BuildContext context) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    backgroundColor: _sheetBackground,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    constraints: BoxConstraints(
      maxHeight: MediaQuery.sizeOf(context).height * 2 / 3,
    ),
    builder: (BuildContext sheetContext) => const _TafsirPickerSheet(),
  );
}

class _TafsirPickerSheet extends StatefulWidget {
  const _TafsirPickerSheet();

  @override
  State<_TafsirPickerSheet> createState() => _TafsirPickerSheetState();
}

class _TafsirPickerSheetState extends State<_TafsirPickerSheet> {
  QuranTafsir _selected = QuranTafsir.muyassar;
  final Map<QuranTafsir, bool> _downloaded = <QuranTafsir, bool>{};
  QuranTafsir? _downloading;
  double _progress = 0;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final QuranTafsir selected = await QuranTafsirService.defaultTafsir();
    final Map<QuranTafsir, bool> downloaded = <QuranTafsir, bool>{};
    for (final QuranTafsir tafsir in QuranTafsir.values) {
      downloaded[tafsir] = await QuranTafsirService.isDownloaded(tafsir);
    }
    if (!mounted) return;
    setState(() {
      _selected = selected;
      _downloaded.addAll(downloaded);
    });
  }

  Future<void> _choose(QuranTafsir tafsir) async {
    await QuranTafsirService.setDefaultTafsir(tafsir);
    if (!mounted) return;
    setState(() => _selected = tafsir);
    if (_downloaded[tafsir] != true) {
      await _download(tafsir);
    }
  }

  Future<void> _download(QuranTafsir tafsir) async {
    if (_downloading != null) return;
    setState(() {
      _downloading = tafsir;
      _progress = 0;
    });
    final bool ok = await QuranTafsirService.downloadAll(
      tafsir,
      onProgress: (double p) {
        if (mounted) setState(() => _progress = p);
      },
    );
    if (!mounted) return;
    setState(() {
      _downloading = null;
      if (ok) _downloaded[tafsir] = true;
    });
    final bool isArabic = AppStrings.of(context).isArabic;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          ok
              ? (isArabic
                    ? 'تم تحميل ${tafsir.nameAr} ويعمل الآن بدون إنترنت'
                    : '${tafsir.nameEn} downloaded and works offline')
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
      child: Padding(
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
                    isArabic ? 'اختر التفسير' : 'Choose tafsir',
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
            for (final QuranTafsir tafsir in QuranTafsir.values) ...<Widget>[
              _tafsirTile(tafsir, isArabic),
              const SizedBox(height: 10),
            ],
          ],
        ),
      ),
    );
  }

  Widget _tafsirTile(QuranTafsir tafsir, bool isArabic) {
    final bool selected = _selected == tafsir;
    final bool downloaded = _downloaded[tafsir] == true;
    final bool downloading = _downloading == tafsir;
    final String title = tafsir == QuranTafsir.muyassar
        ? (isArabic
              ? 'التفسير الميسر - نخبة من العلماء'
              : 'Al-Tafsir Al-Muyassar')
        : (isArabic
              ? 'تفسير ابن كثير (الحافظ عماد الدين)'
              : 'Tafsir Ibn Kathir');
    final String subtitle = isArabic
        ? 'مدمج في التطبيق يعمل بدون إنترنت'
        : 'Built into the app, works offline';
    return Material(
      color: selected ? AppColors.deepGreen : _cardBackground,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: downloading ? null : () => _choose(tafsir),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          child: Row(
            children: <Widget>[
              Icon(
                selected
                    ? Icons.check_circle_rounded
                    : Icons.menu_book_rounded,
                color: selected ? Colors.white : AppColors.deepGreen,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      title,
                      style: TextStyle(
                        color: selected ? Colors.white : _ink,
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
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
                  onPressed: () => _download(tafsir),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// شيت آية: نصها العثماني حرفيًا وتفسيرها وأزرار الاستماع والحفظ
/// والنسخ والمشاركة والتلوين والملاحظة، وتبويب الترجمة باللغة المختارة.
Future<void> showAyahTafsirSheet(
  BuildContext context, {
  required QuranAyah ayah,
  required String surahName,
  required bool isBookmarked,
  required VoidCallback onToggleBookmark,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    enableDrag: true,
    isDismissible: true,
    // الشيت تلتين الشاشة بس عشان يبان فوقه جزء من المصحف.
    constraints: BoxConstraints(
      maxHeight: MediaQuery.sizeOf(context).height * 2 / 3,
    ),
    backgroundColor: _sheetBackground,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (BuildContext sheetContext) => _AyahTafsirSheet(
      ayah: ayah,
      surahName: surahName,
      isBookmarked: isBookmarked,
      onToggleBookmark: onToggleBookmark,
    ),
  );
}

class _AyahTafsirSheet extends StatefulWidget {
  const _AyahTafsirSheet({
    required this.ayah,
    required this.surahName,
    required this.isBookmarked,
    required this.onToggleBookmark,
  });

  final QuranAyah ayah;
  final String surahName;
  final bool isBookmarked;
  final VoidCallback onToggleBookmark;

  @override
  State<_AyahTafsirSheet> createState() => _AyahTafsirSheetState();
}

class _AyahTafsirSheetState extends State<_AyahTafsirSheet> {
  QuranTafsir _tafsir = QuranTafsir.muyassar;
  String? _tafsirText;
  bool _loading = true;
  bool _failed = false;
  bool _showTranslation = false;
  QuranTranslation _translation = QuranTranslation.english;
  String? _translationText;
  bool _translationLoading = false;
  bool _translationFailed = false;
  double _tafsirFontSize = 17;
  bool _bookmarked = false;
  bool _playing = false;
  bool _audioBarVisible = false;
  String _reciterName = '';
  bool _highlightPanelVisible = false;
  bool _notePanelVisible = false;
  int? _highlightIndex;
  final TextEditingController _noteController = TextEditingController();

  @override
  void dispose() {
    _noteController.dispose();
    super.dispose();
  }

  @override
  void initState() {
    super.initState();
    _bookmarked = widget.isBookmarked;
    QuranAyahMarksService.ensureLoaded().then((_) {
      if (!mounted) return;
      setState(() {
        _highlightIndex = QuranAyahMarksService.highlightOf(
          widget.ayah.surahNumber,
          widget.ayah.ayahNumber,
        );
        _noteController.text =
            QuranAyahMarksService.noteOf(
              widget.ayah.surahNumber,
              widget.ayah.ayahNumber,
            ) ??
            '';
      });
    });
    _load();
  }

  Future<void> _load() async {
    final QuranTafsir tafsir = await QuranTafsirService.defaultTafsir();
    final QuranTranslation translation =
        await QuranTranslationService.defaultTranslation();
    if (!mounted) return;
    setState(() {
      _tafsir = tafsir;
      _translation = translation;
    });
    await _loadText(tafsir);
  }

  Future<void> _loadTranslation() async {
    setState(() {
      _translationLoading = true;
      _translationFailed = false;
    });
    final String? text = await QuranTranslationService.ayahTranslation(
      _translation,
      widget.ayah.surahNumber,
      widget.ayah.ayahNumber,
    );
    if (!mounted) return;
    setState(() {
      _translationLoading = false;
      _translationText = text;
      _translationFailed = text == null || text.isEmpty;
    });
  }

  Future<void> _loadText(QuranTafsir tafsir) async {
    setState(() {
      _loading = true;
      _failed = false;
    });
    final String? text = await QuranTafsirService.ayahTafsir(
      tafsir,
      widget.ayah.surahNumber,
      widget.ayah.ayahNumber,
    );
    if (!mounted) return;
    setState(() {
      _loading = false;
      _tafsirText = text;
      _failed = text == null || text.isEmpty;
    });
  }

  Future<void> _toggleListen() async {
    if (_audioBarVisible) {
      setState(() => _audioBarVisible = false);
      return;
    }
    setState(() => _audioBarVisible = true);
    if (_playing) return;
    List<QuranReciter> reciters = await QuranAudioService.cachedReciters();
    if (reciters.isEmpty) {
      reciters = await QuranAudioService.fetchReciters();
    }
    if (reciters.isEmpty) {
      _snack(true);
      return;
    }
    final String? code = await QuranAudioService.defaultReciterCode();
    final QuranReciter reciter = reciters.firstWhere(
      (QuranReciter r) => r.code == code,
      orElse: () => reciters.first,
    );
    final QuranRecitation? recitation =
        reciter.murattal ?? reciter.mujawwad;
    if (recitation == null) {
      _snack(true);
      return;
    }
    if (mounted) {
      setState(
        () => _reciterName = AppStrings.of(context).isArabic
            ? reciter.nameAr
            : (reciter.nameLatin.isEmpty ? reciter.nameAr : reciter.nameLatin),
      );
    }
    try {
      await QuranAudioService.play(recitation, widget.ayah.surahNumber);
      if (mounted) setState(() => _playing = true);
    } catch (_) {
      _snack(true);
    }
  }

  Future<void> _showSleepTimer() async {
    final bool isArabic = AppStrings.of(context).isArabic;
    final List<(int?, String)> options = <(int?, String)>[
      (15, isArabic ? '١٥ دقيقة' : '15 minutes'),
      (30, isArabic ? '٣٠ دقيقة' : '30 minutes'),
      (45, isArabic ? '٤٥ دقيقة' : '45 minutes'),
      (60, isArabic ? '٦٠ دقيقة (ساعة)' : '60 minutes (1 hour)'),
      (null, isArabic ? 'عند نهاية السورة الحالية' : 'At the end of this surah'),
    ];
    await showDialog<void>(
      context: context,
      builder: (BuildContext dialogContext) => AlertDialog(
        backgroundColor: _sheetBackground,
        title: Row(
          children: <Widget>[
            const Icon(Icons.timer_rounded, color: AppColors.deepGreen),
            const SizedBox(width: 8),
            Text(
              isArabic ? 'مؤقت إيقاف التلاوة' : 'Recitation sleep timer',
              style: const TextStyle(
                color: _ink,
                fontSize: 18,
                fontWeight: FontWeight.w800,
              ),
            ),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            for (final (int? minutes, String label) in options)
              ListTile(
                leading: Icon(
                  minutes == null
                      ? Icons.menu_book_rounded
                      : Icons.timer_outlined,
                  color: AppColors.deepGreen,
                ),
                title: Text(label, style: const TextStyle(color: _ink)),
                onTap: () {
                  QuranAudioService.setSleepTimer(
                    minutes == null ? null : Duration(minutes: minutes),
                    label: label,
                  );
                  Navigator.of(dialogContext).pop();
                },
              ),
            if (QuranAudioService.sleepTimerLabel.value != null)
              ListTile(
                leading: const Icon(Icons.timer_off_rounded, color: Colors.red),
                title: Text(
                  isArabic ? 'إلغاء المؤقت' : 'Cancel timer',
                  style: const TextStyle(color: _ink),
                ),
                onTap: () {
                  QuranAudioService.cancelSleepTimer();
                  Navigator.of(dialogContext).pop();
                },
              ),
          ],
        ),
      ),
    );
  }

  Widget _audioBar(bool isArabic) {
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
      decoration: BoxDecoration(
        color: _cardBackground,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.gold.withAlpha(170)),
      ),
      child: Column(
        children: <Widget>[
          Row(
            children: <Widget>[
              IconButton(
                icon: const Icon(Icons.timer_rounded),
                color: AppColors.deepGreen,
                tooltip: isArabic ? 'مؤقت إيقاف التلاوة' : 'Sleep timer',
                onPressed: _showSleepTimer,
              ),
              Expanded(
                child: Text(
                  _reciterName.isEmpty
                      ? (isArabic ? 'القارئ الافتراضي' : 'Default reciter')
                      : _reciterName,
                  textAlign: TextAlign.center,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: _ink,
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              ValueListenableBuilder<bool>(
                valueListenable: QuranAudioService.repeatEnabled,
                builder: (BuildContext context, bool repeat, Widget? child) {
                  return IconButton(
                    icon: const Icon(Icons.repeat_rounded),
                    color: repeat ? AppColors.gold : _secondaryInk,
                    tooltip: isArabic ? 'تكرار' : 'Repeat',
                    onPressed: () => QuranAudioService.setRepeat(!repeat),
                  );
                },
              ),
              IconButton(
                icon: const Icon(Icons.close_rounded),
                color: _secondaryInk,
                tooltip: isArabic ? 'إغلاق' : 'Close',
                onPressed: () async {
                  await QuranAudioService.stop();
                  if (mounted) {
                    setState(() {
                      _playing = false;
                      _audioBarVisible = false;
                    });
                  }
                },
              ),
            ],
          ),
          Text(
            isArabic
                ? 'سورة ${widget.surahName} • الآية ${quranArabicDigits(widget.ayah.ayahNumber)}'
                : 'Surah ${widget.surahName} • Ayah ${widget.ayah.ayahNumber}',
            style: const TextStyle(
              color: AppColors.deepGreen,
              fontSize: 14,
              fontWeight: FontWeight.w800,
            ),
          ),
          ValueListenableBuilder<String?>(
            valueListenable: QuranAudioService.sleepTimerLabel,
            builder: (BuildContext context, String? label, Widget? child) {
              if (label == null) return const SizedBox.shrink();
              return Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Text(
                  isArabic ? 'المؤقت: $label' : 'Timer: $label',
                  style: const TextStyle(color: _secondaryInk, fontSize: 12.5),
                ),
              );
            },
          ),
          const SizedBox(height: 6),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: <Widget>[
              ValueListenableBuilder<double>(
                valueListenable: QuranAudioService.speed,
                builder: (BuildContext context, double speed, Widget? child) {
                  return TextButton(
                    onPressed: () {
                      const List<double> speeds = <double>[0.75, 1, 1.25, 1.5, 2];
                      final int index = speeds.indexOf(speed);
                      QuranAudioService.setSpeed(
                        speeds[(index + 1) % speeds.length],
                      );
                    },
                    child: Text(
                      '${speed}x',
                      style: const TextStyle(
                        color: AppColors.deepGreen,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  );
                },
              ),
              IconButton(
                icon: const Icon(Icons.replay_10_rounded, size: 30),
                color: AppColors.deepGreen,
                tooltip: isArabic ? 'رجوع ١٠ ثوانٍ' : 'Back 10 seconds',
                onPressed: () =>
                    QuranAudioService.seekBy(const Duration(seconds: -10)),
              ),
              ValueListenableBuilder<bool>(
                valueListenable: QuranAudioService.isPaused,
                builder: (BuildContext context, bool paused, Widget? child) {
                  return Material(
                    color: AppColors.deepGreen,
                    shape: const CircleBorder(),
                    child: IconButton(
                      icon: Icon(
                        paused
                            ? Icons.play_arrow_rounded
                            : Icons.pause_rounded,
                        color: Colors.white,
                        size: 34,
                      ),
                      tooltip: paused
                          ? (isArabic ? 'تشغيل' : 'Play')
                          : (isArabic ? 'إيقاف مؤقت' : 'Pause'),
                      onPressed: () => paused
                          ? QuranAudioService.resume()
                          : QuranAudioService.pause(),
                    ),
                  );
                },
              ),
              IconButton(
                icon: const Icon(Icons.forward_10_rounded, size: 30),
                color: AppColors.deepGreen,
                tooltip: isArabic ? 'تقديم ١٠ ثوانٍ' : 'Forward 10 seconds',
                onPressed: () =>
                    QuranAudioService.seekBy(const Duration(seconds: 10)),
              ),
              IconButton(
                icon: const Icon(Icons.stop_rounded, size: 30),
                color: Colors.red.shade700,
                tooltip: isArabic ? 'إيقاف' : 'Stop',
                onPressed: () async {
                  await QuranAudioService.stop();
                  if (mounted) setState(() => _playing = false);
                },
              ),
            ],
          ),
        ],
      ),
    );
  }

  void _snack(bool error) {
    if (!mounted) return;
    final bool isArabic = AppStrings.of(context).isArabic;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          error
              ? (isArabic
                    ? 'تعذّر التشغيل، تأكد من الإنترنت'
                    : 'Could not play, check your connection')
              : (isArabic ? 'غير متاحة بعد' : 'Not available yet'),
        ),
      ),
    );
  }

  String _shareText(bool isArabic) {
    final StringBuffer buffer = StringBuffer()
      ..writeln(widget.ayah.text)
      ..writeln(
        isArabic
            ? 'سورة ${widget.surahName} — آية ${quranArabicDigits(widget.ayah.ayahNumber)}'
            : 'Surah ${widget.surahName} — Ayah ${widget.ayah.ayahNumber}',
      );
    if (_tafsirText != null && _tafsirText!.isNotEmpty) {
      buffer
        ..writeln()
        ..writeln('${_tafsir.nameAr}:')
        ..writeln(_tafsirText);
    }
    return buffer.toString();
  }

  Future<void> _copy() async {
    final bool isArabic = AppStrings.of(context).isArabic;
    await Clipboard.setData(ClipboardData(text: _shareText(isArabic)));
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(isArabic ? 'تم نسخ الآية' : 'Ayah copied'),
      ),
    );
  }

  Future<void> _share() async {
    final bool isArabic = AppStrings.of(context).isArabic;
    const MethodChannel channel = MethodChannel('rafiq_al_darb/native');
    try {
      await channel.invokeMethod<bool>('shareText', <String, String>{
        'text': _shareText(isArabic),
      });
    } catch (_) {
      // بديل عند غياب قائمة مشاركة: النسخ للصق في أي تطبيق.
      await Clipboard.setData(ClipboardData(text: _shareText(isArabic)));
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            isArabic
                ? 'تم النسخ، الصقه في أي تطبيق للمشاركة'
                : 'Copied, paste it in any app to share',
          ),
        ),
      );
    }
  }

  Future<void> _pickHighlight(int? colorIndex) async {
    await QuranAyahMarksService.setHighlight(
      widget.ayah.surahNumber,
      widget.ayah.ayahNumber,
      colorIndex,
    );
    if (mounted) setState(() => _highlightIndex = colorIndex);
  }

  Future<void> _saveNote() async {
    final bool isArabic = AppStrings.of(context).isArabic;
    await QuranAyahMarksService.setNote(
      widget.ayah.surahNumber,
      widget.ayah.ayahNumber,
      _noteController.text,
    );
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          isArabic ? 'تم حفظ الملاحظة' : 'Note saved',
        ),
      ),
    );
  }

  Widget _highlightPanel(bool isArabic) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: _cardBackground,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Text(
            isArabic ? 'لون التظليل' : 'Highlight color',
            style: const TextStyle(
              color: _ink,
              fontSize: 16,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: <Widget>[
              for (
                int i = 0;
                i < QuranAyahMarksService.highlightColors.length;
                i++
              )
                GestureDetector(
                  onTap: () => _pickHighlight(i),
                  child: Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: QuranAyahMarksService.highlightColors[i],
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: _highlightIndex == i
                            ? AppColors.deepGreen
                            : Colors.transparent,
                        width: 3,
                      ),
                    ),
                  ),
                ),
              GestureDetector(
                onTap: () => _pickHighlight(null),
                child: Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(color: _secondaryInk, width: 2),
                  ),
                  child: const Icon(Icons.close_rounded, color: _secondaryInk),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _notePanel(bool isArabic) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: _cardBackground,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Text(
            isArabic ? 'ملاحظتي على هذه الآية' : 'My note on this ayah',
            style: const TextStyle(
              color: _ink,
              fontSize: 16,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _noteController,
            maxLength: 500,
            maxLines: 4,
            textDirection: isArabic ? TextDirection.rtl : TextDirection.ltr,
            style: const TextStyle(color: _ink, fontSize: 16, height: 1.7),
            decoration: InputDecoration(
              hintText: isArabic
                  ? 'اكتب تدبرك أو تذكيرك هنا...'
                  : 'Write your reflection or reminder here...',
              hintStyle: const TextStyle(color: _secondaryInk),
              filled: true,
              fillColor: _sheetBackground,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide.none,
              ),
            ),
          ),
          const SizedBox(height: 10),
          Material(
            color: AppColors.deepGreen,
            borderRadius: BorderRadius.circular(12),
            child: InkWell(
              borderRadius: BorderRadius.circular(12),
              onTap: _saveNote,
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 14),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: <Widget>[
                    const Icon(Icons.check_rounded, color: Colors.white),
                    const SizedBox(width: 8),
                    Text(
                      isArabic ? 'حفظ الملاحظة' : 'Save note',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final bool isArabic = AppStrings.of(context).isArabic;
    final QuranAyah ayah = widget.ayah;
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Row(
              children: <Widget>[
                const Spacer(),
                IconButton(
                  icon: const Icon(Icons.close_rounded, size: 28),
                  color: _ink,
                  tooltip: isArabic ? 'إغلاق' : 'Close',
                  onPressed: () => Navigator.of(context).pop(),
                ),
              ],
            ),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: _cardBackground,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: AppColors.gold.withAlpha(150)),
              ),
              child: Column(
                children: <Widget>[
                  Text(
                    isArabic
                        ? 'سورة ${widget.surahName} • آية (${quranArabicDigits(ayah.ayahNumber)}) • صفحة ${quranArabicDigits(ayah.page)} • جزء ${quranArabicDigits(ayah.juz)}'
                        : 'Surah ${widget.surahName} • Ayah ${ayah.ayahNumber} • Page ${ayah.page} • Juz ${ayah.juz}',
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      color: _secondaryInk,
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    ayah.text,
                    textAlign: TextAlign.center,
                    textDirection: TextDirection.rtl,
                    style: const TextStyle(
                      color: _ink,
                      fontSize: 26,
                      fontWeight: FontWeight.w600,
                      height: 1.9,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            Row(
              children: <Widget>[
                Expanded(
                  child: _tabButton(
                    label: isArabic ? 'التفسير' : 'Tafsir',
                    selected: !_showTranslation,
                    onTap: () => setState(() => _showTranslation = false),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _tabButton(
                    label: isArabic ? 'الترجمة' : 'Translation',
                    selected: _showTranslation,
                    onTap: () {
                      setState(() => _showTranslation = true);
                      if (_translationText == null &&
                          !_translationLoading) {
                        _loadTranslation();
                      }
                    },
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            Row(
              children: <Widget>[
                Icon(
                  _showTranslation
                      ? Icons.translate_rounded
                      : Icons.menu_book_rounded,
                  color: AppColors.deepGreen,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    _showTranslation
                        ? (isArabic
                              ? _translation.nameAr
                              : _translation.nameNative)
                        : (isArabic ? _tafsir.nameAr : _tafsir.nameEn),
                    style: const TextStyle(
                      color: _ink,
                      fontSize: 17,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                IconButton(
                  icon: const Text(
                    'T',
                    style: TextStyle(fontSize: 14, fontWeight: FontWeight.w800),
                  ),
                  tooltip: isArabic ? 'تصغير خط التفسير' : 'Smaller tafsir text',
                  onPressed: () => setState(
                    () => _tafsirFontSize = (_tafsirFontSize - 1).clamp(14, 24),
                  ),
                ),
                IconButton(
                  icon: const Text(
                    'T',
                    style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
                  ),
                  tooltip: isArabic ? 'تكبير خط التفسير' : 'Larger tafsir text',
                  onPressed: () => setState(
                    () => _tafsirFontSize = (_tafsirFontSize + 1).clamp(14, 24),
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.share_rounded),
                  tooltip: isArabic ? 'مشاركة' : 'Share',
                  onPressed: _share,
                ),
              ],
            ),
            const SizedBox(height: 6),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: _cardBackground,
                borderRadius: BorderRadius.circular(16),
              ),
              child: (_showTranslation ? _translationLoading : _loading)
                  ? const Center(
                      child: Padding(
                        padding: EdgeInsets.all(16),
                        child: CircularProgressIndicator(
                          color: AppColors.deepGreen,
                        ),
                      ),
                    )
                  : (_showTranslation ? _translationFailed : _failed)
                  ? Column(
                      children: <Widget>[
                        Text(
                          _showTranslation
                              ? (isArabic
                                    ? 'تعذّر جلب الترجمة. تأكد من الإنترنت، أو حمّل الترجمة من أدوات القراءة لتعمل بدون إنترنت.'
                                    : 'Could not load the translation. Check your connection, or download the translation from reading tools to work offline.')
                              : (isArabic
                                    ? 'تعذّر جلب التفسير. تأكد من الإنترنت، أو حمّل التفسير من أدوات القراءة ليعمل بدون إنترنت.'
                                    : 'Could not load the tafsir. Check your connection, or download the tafsir from reading tools to work offline.'),
                          style: const TextStyle(
                            color: _secondaryInk,
                            fontSize: 15,
                            height: 1.7,
                          ),
                        ),
                        const SizedBox(height: 10),
                        TextButton(
                          onPressed: () => _showTranslation
                              ? _loadTranslation()
                              : _loadText(_tafsir),
                          child: Text(isArabic ? 'إعادة المحاولة' : 'Retry'),
                        ),
                      ],
                    )
                  : Text(
                      _showTranslation ? _translationText! : _tafsirText!,
                      textDirection: _showTranslation
                          ? (_translation.isRtl
                                ? TextDirection.rtl
                                : TextDirection.ltr)
                          : TextDirection.rtl,
                      style: TextStyle(
                        color: _ink,
                        fontSize: _tafsirFontSize,
                        height: 1.9,
                      ),
                    ),
            ),
            if (_audioBarVisible) ...<Widget>[
              const SizedBox(height: 16),
              _audioBar(isArabic),
            ],
            if (_highlightPanelVisible) ...<Widget>[
              const SizedBox(height: 16),
              _highlightPanel(isArabic),
            ],
            if (_notePanelVisible) ...<Widget>[
              const SizedBox(height: 16),
              _notePanel(isArabic),
            ],
            const SizedBox(height: 16),
            Wrap(
              alignment: WrapAlignment.spaceEvenly,
              spacing: 8,
              runSpacing: 8,
              children: <Widget>[
                _actionButton(
                  icon: Icons.play_arrow_rounded,
                  label: isArabic ? 'استماع' : 'Listen',
                  onTap: _toggleListen,
                ),
                _actionButton(
                  icon: _bookmarked
                      ? Icons.bookmark_rounded
                      : Icons.bookmark_border_rounded,
                  label: isArabic ? 'حفظ' : 'Save',
                  onTap: () {
                    widget.onToggleBookmark();
                    setState(() => _bookmarked = !_bookmarked);
                  },
                ),
                _actionButton(
                  icon: Icons.copy_rounded,
                  label: isArabic ? 'نسخ الآية' : 'Copy ayah',
                  onTap: _copy,
                ),
                _actionButton(
                  icon: Icons.format_color_fill_rounded,
                  label: isArabic ? 'تلوين' : 'Highlight',
                  onTap: () => setState(() {
                    _highlightPanelVisible = !_highlightPanelVisible;
                    _notePanelVisible = false;
                  }),
                ),
                _actionButton(
                  icon: Icons.note_add_rounded,
                  label: isArabic ? 'ملاحظة' : 'Note',
                  onTap: () => setState(() {
                    _notePanelVisible = !_notePanelVisible;
                    _highlightPanelVisible = false;
                  }),
                ),
                _actionButton(
                  icon: Icons.share_rounded,
                  label: isArabic ? 'مشاركة' : 'Share',
                  onTap: _share,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _tabButton({
    required String label,
    required bool selected,
    required VoidCallback onTap,
  }) {
    return Material(
      color: selected ? AppColors.deepGreen : _cardBackground,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 12),
          child: Text(
            label,
            textAlign: TextAlign.center,
            style: TextStyle(
              color: selected ? Colors.white : _secondaryInk,
              fontSize: 15,
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
      ),
    );
  }

  Widget _actionButton({
    required IconData icon,
    required String label,
    required VoidCallback onTap,
  }) {
    return InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Icon(icon, color: AppColors.deepGreen, size: 26),
            const SizedBox(height: 4),
            Text(
              label,
              style: const TextStyle(
                color: _ink,
                fontSize: 12.5,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
