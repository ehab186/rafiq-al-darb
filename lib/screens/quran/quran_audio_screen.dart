import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../l10n/app_strings.dart';
import '../../services/quran_audio_service.dart';
import '../../theme/app_colors.dart';

/// منفذ أوامر صوتية داخل صوتيات المصحف المفتوحة: style:mujawwad
/// يبدّل للتبويب ويشغّل، وreciter:<name>|<style> يشغّل القارئ
/// بالنمط المطلوب، في مكانها من غير فتح نسخة تانية فوقها.
final ValueNotifier<void Function(String)?> quranAudioVoiceAction =
    ValueNotifier<void Function(String)?>(null);

/// شاشة الصوتيات: مرتل ومجود، بحث عن القارئ، تشغيل بثًا عبر الإنترنت
/// بزر play يتحول stop أثناء التشغيل، وتحميل للاستماع بدون إنترنت.
class QuranAudioScreen extends StatefulWidget {
  const QuranAudioScreen({
    super.key,
    this.currentSurah = 1,
    this.currentSurahName,
    this.autoPlayReciterName,
    this.initialStyle = 'murattal',
    this.autoPlayStyle = false,
  });

  /// رقم السورة الحالية من المصحف (الفاتحة افتراضيًا).
  final int currentSurah;
  final String? currentSurahName;

  /// قارئ يُشغَّل تلقائيًا عند الفتح (أمر صوتي من داخل المصحف).
  final String? autoPlayReciterName;

  /// تبويب الفتح: murattal أو mujawwad (أمر «شغلي المجود»).
  final String initialStyle;

  /// تشغيل القارئ الافتراضي بالنمط المطلوب فور الفتح.
  final bool autoPlayStyle;

  @override
  State<QuranAudioScreen> createState() => _QuranAudioScreenState();
}

class _QuranAudioScreenState extends State<QuranAudioScreen> {
  late String _style;
  String _query = '';
  List<QuranReciter> _reciters = const <QuranReciter>[];
  String? _defaultCode;
  bool _loading = true;
  String? _error;
  final Map<String, double?> _downloadProgress = <String, double?>{};
  final Set<String> _downloaded = <String>{};
  bool _autoPlayDone = false;
  void Function(String)? _voiceHandler;

  /// أمر صوتي وصل قبل تحميل قائمة القراء: يتنفذ أول ما توصل.
  bool _pendingStylePlay = false;
  String? _pendingReciterName;

  @override
  void initState() {
    super.initState();
    _style = widget.initialStyle == 'mujawwad' ? 'mujawwad' : 'murattal';
    _voiceHandler = _handleVoiceAction;
    quranAudioVoiceAction.value = _voiceHandler;
    unawaited(_load());
  }

  @override
  void dispose() {
    if (quranAudioVoiceAction.value == _voiceHandler) {
      quranAudioVoiceAction.value = null;
    }
    super.dispose();
  }

  /// أمر صوتي والصوتيات مفتوحة: بدّل التبويب وشغّل في مكانها.
  void _handleVoiceAction(String action) {
    if (!mounted) return;
    if (action.startsWith('style:')) {
      final String style = action.substring(6);
      setState(() => _style = style == 'mujawwad' ? 'mujawwad' : 'murattal');
      _autoPlayDone = false;
      _pendingStylePlay = true;
      _playDefaultInStyle();
    } else if (action.startsWith('reciter:')) {
      final List<String> parts = action.substring(8).split('|');
      if (parts.length > 1) {
        setState(
          () => _style = parts[1] == 'mujawwad' ? 'mujawwad' : 'murattal',
        );
      }
      _autoPlayDone = false;
      _pendingReciterName = parts.first;
      _playReciterByName(parts.first);
    }
  }

  /// تشغيل القارئ الافتراضي بالنمط الحالي أول ما تتوفر القائمة.
  void _playDefaultInStyle() {
    if (_autoPlayDone || _reciters.isEmpty) return;
    QuranReciter? reciter;
    for (final QuranReciter r in _reciters) {
      if (r.code == _effectiveDefaultCode) reciter = r;
    }
    reciter ??= _reciters.first;
    final QuranRecitation? recitation =
        reciter.recitationFor(_style) ??
        reciter.recitationFor(_style == 'mujawwad' ? 'murattal' : 'mujawwad');
    if (recitation == null) return;
    _autoPlayDone = true;
    _pendingStylePlay = false;
    final bool isArabic = AppStrings.of(context).isArabic;
    unawaited(_togglePlay(reciter, recitation, isArabic, autoPlay: true));
  }

  Future<void> _load() async {
    List<QuranReciter> cached = const <QuranReciter>[];
    String? savedDefault;
    try {
      cached = await QuranAudioService.cachedReciters();
      savedDefault = await QuranAudioService.defaultReciterCode();
    } catch (_) {
      // الكاش غير متاح: نكمل للجلب من المصدر.
    }
    if (!mounted) return;
    setState(() {
      _reciters = cached;
      _defaultCode = savedDefault;
      _loading = cached.isEmpty;
    });
    _maybeAutoPlay();
    // فحص المحمّل ما يعطّلش ظهور القائمة ولا جلبها.
    unawaited(_refreshDownloaded());
    try {
      final List<QuranReciter> fresh =
          await QuranAudioService.fetchReciters(
        onPartial: (List<QuranReciter> partial) {
          // كل قارئ يوصل يظهر فورًا بدل انتظار القائمة كلها.
          if (!mounted) return;
          setState(() {
            if (partial.length >= _reciters.length) _reciters = partial;
            _loading = false;
          });
        },
      );
      if (!mounted) return;
      setState(() {
        if (fresh.length >= _reciters.length) _reciters = fresh;
        _loading = false;
        _error = fresh.isEmpty && _reciters.isEmpty ? 'fetch' : null;
      });
      _maybeAutoPlay();
      await _refreshDownloaded();
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = _reciters.isEmpty ? 'fetch' : null;
      });
    }
  }

  String _normName(String value) => value
      .toLowerCase()
      .replaceAll(RegExp(r'[ً-ٰٟ]'), '')
      .replaceAll('إ', 'ا')
      .replaceAll('أ', 'ا')
      .replaceAll('آ', 'ا')
      .replaceAll('ة', 'ه')
      .replaceAll('ى', 'ي')
      .trim();

  /// تشغيل المطلوب صوتيًا مرة واحدة أول ما تتوفر القائمة: قارئ
  /// بالاسم، أو القارئ الافتراضي بالنمط المطلوب («شغلي المجود»).
  void _maybeAutoPlay() {
    if (_autoPlayDone || _reciters.isEmpty) return;
    final String? wanted = _pendingReciterName ?? widget.autoPlayReciterName;
    if (wanted == null) {
      if (widget.autoPlayStyle || _pendingStylePlay) _playDefaultInStyle();
      return;
    }
    _playReciterByName(wanted);
  }

  void _playReciterByName(String wanted) {
    if (_autoPlayDone || _reciters.isEmpty) return;
    final String w = _normName(wanted);
    QuranReciter? best;
    int bestScore = 0;
    for (final QuranReciter reciter in _reciters) {
      final String name = _normName(reciter.nameAr);
      final String latin = _normName(reciter.nameLatin);
      int score = 0;
      if (name == w || latin == w) {
        score = 100;
      } else if (name.contains(w) || w.contains(name)) {
        score = 80;
      } else {
        for (final String token in w.split(' ')) {
          if (token.length > 2 &&
              (name.contains(token) || latin.contains(token))) {
            score += token.length;
          }
        }
      }
      if (score > bestScore) {
        bestScore = score;
        best = reciter;
      }
    }
    if (best == null || bestScore == 0) return;
    final QuranRecitation? recitation =
        best.recitationFor(_style) ??
        best.recitationFor(_style == 'mujawwad' ? 'murattal' : 'mujawwad');
    if (recitation == null) return;
    _autoPlayDone = true;
    _pendingReciterName = null;
    final bool isArabic = AppStrings.of(context).isArabic;
    unawaited(_togglePlay(best, recitation, isArabic, autoPlay: true));
  }

  Future<void> _refreshDownloaded() async {
    final Set<String> done = <String>{};
    final List<Future<void>> checks = <Future<void>>[];
    for (final QuranReciter reciter in _reciters) {
      for (final String style in const <String>['murattal', 'mujawwad']) {
        final QuranRecitation? recitation = reciter.recitationFor(style);
        if (recitation == null) continue;
        checks.add(() async {
          if (await QuranAudioService.isDownloaded(
            recitation,
            widget.currentSurah,
          )) {
            done.add(
              QuranAudioService.keyFor(recitation, widget.currentSurah),
            );
          }
        }());
      }
    }
    await Future.wait<void>(checks);
    if (!mounted) return;
    setState(() {
      _downloaded
        ..clear()
        ..addAll(done);
    });
  }

  String get _effectiveDefaultCode {
    if (_defaultCode != null &&
        _reciters.any((QuranReciter r) => r.code == _defaultCode)) {
      return _defaultCode!;
    }
    return _reciters.isEmpty ? '' : _reciters.first.code;
  }

  Future<void> _togglePlay(
    QuranReciter reciter,
    QuranRecitation recitation,
    bool isArabic, {
    bool autoPlay = false,
  }) async {
    final String key = QuranAudioService.keyFor(
      recitation,
      widget.currentSurah,
    );
    if (QuranAudioService.playingKey.value == key) {
      // دوسة المستخدم على الشغال توقفه؛ أما التشغيل التلقائي
      // الصوتي لو نفس التلاوة شغالة أصلًا يسيبها تكمل.
      if (!autoPlay) await QuranAudioService.stop();
      return;
    }
    try {
      await QuranAudioService.play(
        recitation,
        widget.currentSurah,
        title: isArabic ? 'تلاوة القرآن الكريم' : 'Quran recitation',
        text:
            '${widget.currentSurahName ?? ''} - '
            '${isArabic ? reciter.nameAr : reciter.nameLatin}',
      );
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            isArabic
                ? 'تعذر تشغيل الصوت الآن، قد يكون مصدر التلاوات غير متاح مؤقتًا.'
                : 'Could not play audio now. The recitation source may be unavailable.',
          ),
        ),
      );
    }
  }

  Future<void> _download(QuranRecitation recitation, bool isArabic) async {
    final String key = QuranAudioService.keyFor(
      recitation,
      widget.currentSurah,
    );
    if (_downloadProgress.containsKey(key)) return;
    setState(() => _downloadProgress[key] = null);
    try {
      await QuranAudioService.download(
        recitation,
        widget.currentSurah,
        onProgress: (double? progress) {
          if (!mounted) return;
          setState(() => _downloadProgress[key] = progress);
        },
      );
      if (!mounted) return;
      setState(() {
        _downloadProgress.remove(key);
        _downloaded.add(key);
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            isArabic
                ? 'تم التحميل، يمكنك الاستماع بدون إنترنت.'
                : 'Downloaded. You can listen offline.',
          ),
        ),
      );
    } catch (_) {
      if (!mounted) return;
      setState(() => _downloadProgress.remove(key));
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            isArabic
                ? 'تعذر التحميل الآن، قد يكون مصدر التلاوات غير متاح مؤقتًا.'
                : 'Download failed. The recitation source may be unavailable.',
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final AppStrings strings = AppStrings.of(context);
    final bool isArabic = strings.isArabic;
    final String surahLabel = widget.currentSurahName ??
        (isArabic ? 'الفاتحة' : 'Al-Fatihah');
    final List<QuranReciter> visible = _reciters.where((QuranReciter r) {
      if (r.recitationFor(_style) == null) return false;
      if (_query.trim().isEmpty) return true;
      final String q = _query.trim().toLowerCase();
      return r.nameAr.contains(_query.trim()) ||
          r.nameLatin.toLowerCase().contains(q);
    }).toList();

    return Scaffold(
      backgroundColor: const Color(0xFFE6DBC7),
      appBar: AppBar(
        backgroundColor: const Color(0xFFE6DBC7),
        foregroundColor: const Color(0xFF132A24),
        elevation: 0,
        title: Text(
          strings.audio,
          style: const TextStyle(fontWeight: FontWeight.w800),
        ),
        actions: <Widget>[
          IconButton(
            onPressed: () => Navigator.of(context).pop(),
            tooltip: isArabic ? 'إغلاق' : 'Close',
            icon: const Icon(Icons.close_rounded, size: 28),
          ),
        ],
      ),
      body: Column(
        children: <Widget>[
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 0),
            child: SegmentedButton<String>(
              showSelectedIcon: false,
              style: ButtonStyle(
                backgroundColor: WidgetStateProperty.resolveWith<Color>(
                  (Set<WidgetState> states) =>
                      states.contains(WidgetState.selected)
                      ? AppColors.emerald
                      : const Color(0xFFF7F0E2),
                ),
                foregroundColor: WidgetStateProperty.resolveWith<Color>(
                  (Set<WidgetState> states) =>
                      states.contains(WidgetState.selected)
                      ? Colors.white
                      : const Color(0xFF132A24),
                ),
                side: const WidgetStatePropertyAll<BorderSide>(
                  BorderSide(color: AppColors.gold),
                ),
                textStyle: const WidgetStatePropertyAll<TextStyle>(
                  TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                ),
              ),
              segments: <ButtonSegment<String>>[
                ButtonSegment<String>(
                  value: 'murattal',
                  label: Text(isArabic ? 'مرتل' : 'Murattal'),
                ),
                ButtonSegment<String>(
                  value: 'mujawwad',
                  label: Text(isArabic ? 'مجود' : 'Mujawwad'),
                ),
              ],
              selected: <String>{_style},
              onSelectionChanged: (Set<String> selection) {
                setState(() => _style = selection.first);
              },
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
            child: TextField(
              onChanged: (String value) => setState(() => _query = value),
              style: const TextStyle(
                color: Color(0xFF132A24),
                fontSize: 15,
                fontWeight: FontWeight.w600,
              ),
              cursorColor: AppColors.emerald,
              decoration: InputDecoration(
                isDense: true,
                contentPadding: const EdgeInsets.symmetric(vertical: 9),
                hintText: isArabic ? 'ابحث عن القارئ...' : 'Search reciter...',
                hintStyle: const TextStyle(
                  color: Color(0xFF4C5F55),
                  fontSize: 14,
                ),
                prefixIcon: const Icon(
                  Icons.search_rounded,
                  color: AppColors.bronze,
                ),
                filled: true,
                fillColor: const Color(0xFFF7F0E2),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: BorderSide.none,
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
              decoration: BoxDecoration(
                color: const Color(0xFFF7F0E2),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: AppColors.gold),
              ),
              child: Row(
                children: <Widget>[
                  const Icon(
                    Icons.info_outline_rounded,
                    color: AppColors.bronze,
                    size: 19,
                  ),
                  const SizedBox(width: 7),
                  Expanded(
                    child: Text(
                      isArabic
                          ? 'التلاوات متاحة للبث المباشر فورًا عبر الإنترنت، وزر التحميل مخصص للاستماع في وضع عدم الاتصال (بدون إنترنت). السورة الحالية: ($surahLabel)'
                          : 'Recitations stream instantly over the internet. The download button is for offline listening. Current surah: ($surahLabel)',
                      style: const TextStyle(
                        color: Color(0xFF2E4438),
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                        height: 1.3,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          Expanded(child: _buildList(visible, isArabic)),
        ],
      ),
    );
  }

  Widget _buildList(List<QuranReciter> visible, bool isArabic) {
    if (_loading) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_error != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Text(
                isArabic
                    ? 'تعذر جلب قائمة القراء، تأكد من الاتصال بالإنترنت.'
                    : 'Could not load reciters. Check your internet connection.',
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 12),
              FilledButton(
                onPressed: () {
                  setState(() {
                    _loading = _reciters.isEmpty;
                    _error = null;
                  });
                  unawaited(_load());
                },
                child: Text(isArabic ? 'حاول مرة أخرى' : 'Try again'),
              ),
            ],
          ),
        ),
      );
    }
    if (visible.isEmpty) {
      return Center(
        child: Text(
          isArabic
              ? 'لا يوجد قراء مطابقون في هذا التبويب.'
              : 'No matching reciters in this tab.',
        ),
      );
    }
    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 24),
      itemCount: visible.length,
      separatorBuilder: (BuildContext context, int index) =>
          const SizedBox(height: 10),
      itemBuilder: (BuildContext context, int index) {
        final QuranReciter reciter = visible[index];
        final QuranRecitation recitation = reciter.recitationFor(_style)!;
        final bool isDefault = reciter.code == _effectiveDefaultCode;
        final String key = QuranAudioService.keyFor(
          recitation,
          widget.currentSurah,
        );
        final bool downloaded = _downloaded.contains(key);
        final bool downloading = _downloadProgress.containsKey(key);
        return Material(
          color: isDefault
              ? const Color(0xFFE4ECE0)
              : const Color(0xFFF7F0E2),
          borderRadius: BorderRadius.circular(16),
          child: InkWell(
            borderRadius: BorderRadius.circular(16),
            onTap: () async {
              await QuranAudioService.setDefaultReciterCode(reciter.code);
              if (!mounted) return;
              setState(() => _defaultCode = reciter.code);
            },
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              child: Row(
                children: <Widget>[
                  CircleAvatar(
                    radius: 24,
                    backgroundColor: isDefault
                        ? AppColors.gold
                        : AppColors.lightSurfaceContainerHighest,
                    child: Icon(
                      Icons.person_rounded,
                      color: isDefault
                          ? Colors.white
                          : AppColors.bronze,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        // الاسم في سطر واحد أفقي مهما طال (يتصغر سنة لو لزم)
                        // عشان بطاقة عبد الباسط عبد الصمد تبقى قد باقي البطاقات.
                        FittedBox(
                          fit: BoxFit.scaleDown,
                          alignment: AlignmentDirectional.centerStart,
                          child: Text(
                            isArabic ? reciter.nameAr : reciter.nameLatin,
                            maxLines: 1,
                            softWrap: false,
                            style: TextStyle(
                              color: const Color(0xFF132A24),
                              fontSize: 16,
                              fontWeight: isDefault
                                  ? FontWeight.w800
                                  : FontWeight.w600,
                            ),
                          ),
                        ),
                        Row(
                          children: <Widget>[
                            Flexible(
                              child: FittedBox(
                                fit: BoxFit.scaleDown,
                                alignment: AlignmentDirectional.centerStart,
                                child: Text(
                                  isArabic
                                      ? reciter.nameLatin
                                      : reciter.nameAr,
                                  maxLines: 1,
                                  softWrap: false,
                                  style: const TextStyle(
                                    color: Color(0xFF4C5F55),
                                    fontSize: 12.5,
                                  ),
                                ),
                              ),
                            ),
                            if (isDefault) ...<Widget>[
                              const SizedBox(width: 6),
                              Text(
                                isArabic
                                    ? 'القارئ الافتراضي'
                                    : 'Default reciter',
                                style: const TextStyle(
                                  color: AppColors.emerald,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ],
                          ],
                        ),
                      ],
                    ),
                  ),
                  if (isDefault)
                    const Icon(
                      Icons.check_circle_rounded,
                      color: AppColors.emerald,
                    ),
                  ValueListenableBuilder<String?>(
                    valueListenable: QuranAudioService.loadingKey,
                    builder: (BuildContext context, String? loading, _) {
                      return ValueListenableBuilder<String?>(
                        valueListenable: QuranAudioService.playingKey,
                        builder: (BuildContext context, String? playing, _) {
                          final bool isPlaying = playing == key;
                          if (loading == key && !isPlaying) {
                            return const SizedBox(
                              width: 48,
                              height: 48,
                              child: Padding(
                                padding: EdgeInsets.all(12),
                                child: CircularProgressIndicator(
                                  strokeWidth: 2.5,
                                ),
                              ),
                            );
                          }
                          return IconButton(
                            tooltip: isPlaying
                                ? (isArabic ? 'إيقاف' : 'Stop')
                                : (isArabic ? 'تشغيل' : 'Play'),
                            icon: Icon(
                              isPlaying
                                  ? Icons.stop_circle_rounded
                                  : Icons.play_circle_rounded,
                              size: 34,
                              color: AppColors.emerald,
                            ),
                            onPressed: () => unawaited(
                              _togglePlay(reciter, recitation, isArabic),
                            ),
                          );
                        },
                      );
                    },
                  ),
                  if (downloading)
                    SizedBox(
                      width: 48,
                      height: 48,
                      child: Padding(
                        padding: const EdgeInsets.all(10),
                        child: CircularProgressIndicator(
                          strokeWidth: 2.5,
                          value: _downloadProgress[key],
                        ),
                      ),
                    )
                  else
                    IconButton(
                      tooltip: downloaded
                          ? (isArabic ? 'تم التحميل' : 'Downloaded')
                          : (isArabic ? 'تحميل' : 'Download'),
                      icon: Icon(
                        downloaded
                            ? Icons.download_done_rounded
                            : Icons.cloud_download_rounded,
                        size: 28,
                        color: downloaded
                            ? AppColors.emerald
                            : AppColors.bronze,
                      ),
                      onPressed: downloaded
                          ? null
                          : () => unawaited(_download(recitation, isArabic)),
                    ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
