import 'dart:async';
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../app.dart';
import '../../l10n/app_strings.dart';
import '../../models/quran_index.dart';
import '../../models/reading_mode.dart';
import '../../state/app_state.dart';
import '../../theme/app_colors.dart';
import 'quran_index_sheet.dart';
import 'quran_page_view.dart';
import 'reading_options_sheet.dart';

/// قارئ المصحف: فهرس بثلاثة تبويبات، صفحة بإطار ذهبي وشريط أخضر وبسملة،
/// خيارات قراءة، تمرير رأسي تلقائي وتحريك أفقي مستقلين، وحفظ آخر صفحة.
///
/// لا توجد عدّادات للصلاة داخل المصحف، والنص القرآني غير مضمّن بعد.
class QuranReaderScreen extends StatefulWidget {
  const QuranReaderScreen({super.key});

  @override
  State<QuranReaderScreen> createState() => _QuranReaderScreenState();
}

class _QuranReaderScreenState extends State<QuranReaderScreen> {
  final ScrollController _verticalController = ScrollController();
  PageController? _horizontalController;

  QuranIndex? _index;
  bool _loading = true;
  Object? _loadError;

  AppState? _state;
  bool _initialized = false;
  int _page = 1;
  ReadingMode _lastMode = ReadingMode.vertical;
  int? _selectedSurahNumber;
  int? _selectedSurahPage;

  double _verticalExtent = 0;
  bool _verticalJumpPending = true;
  bool _suppressVerticalSync = false;

  Timer? _autoTimer;
  bool _autoRunning = false;
  bool _autoStarted = false;

  @override
  void initState() {
    super.initState();
    _verticalController.addListener(_onVerticalScroll);
    _loadIndex();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final AppState state = AppScope.of(context);
    _state = state;
    if (!_initialized) {
      _initialized = true;
      _page = state.lastPage;
      _lastMode = state.readingMode;
      _horizontalController = PageController(initialPage: _page - 1);
      return;
    }

    final ReadingMode mode = state.readingMode;
    if (mode != _lastMode) {
      _lastMode = mode;
      _autoTimer?.cancel();
      _autoTimer = null;
      _autoRunning = false;
      if (mode == ReadingMode.horizontal) {
        final PageController? old = _horizontalController;
        _horizontalController = PageController(initialPage: _page - 1);
        if (old != null) {
          WidgetsBinding.instance.addPostFrameCallback((_) => old.dispose());
        }
      } else {
        _verticalJumpPending = true;
      }
    }
  }

  @override
  void dispose() {
    _autoTimer?.cancel();
    _verticalController.removeListener(_onVerticalScroll);
    _verticalController.dispose();
    _horizontalController?.dispose();
    super.dispose();
  }

  Future<void> _loadIndex() async {
    setState(() {
      _loading = true;
      _loadError = null;
    });
    try {
      final QuranIndex index = await QuranIndex.load();
      if (!mounted) {
        return;
      }
      setState(() {
        _index = index;
        _loading = false;
        _verticalJumpPending = true;
      });
    } catch (error) {
      if (!mounted) {
        return;
      }
      setState(() {
        _loadError = error;
        _loading = false;
      });
    }
  }

  void _onVerticalScroll() {
    if (_suppressVerticalSync || _verticalExtent <= 0) {
      return;
    }
    if (!_verticalController.hasClients) {
      return;
    }
    final double offset = _verticalController.offset;
    final int computed = (offset / _verticalExtent).floor() + 1;
    final int target = computed.clamp(1, QuranIndex.pageCount);
    if (target != _page) {
      _clearSurahSelection();
      _page = target;
      _state?.setLastPage(target);
      if (mounted) {
        setState(() {});
      }
    }
  }

  void _jumpVerticalTo(int page) {
    if (!_verticalController.hasClients || _verticalExtent <= 0) {
      _verticalJumpPending = true;
      _suppressVerticalSync = false;
      return;
    }
    _suppressVerticalSync = true;
    final double max = _verticalController.position.maxScrollExtent;
    final double target = ((page - 1) * _verticalExtent).clamp(0.0, max);
    _verticalController.jumpTo(target);
    _suppressVerticalSync = false;
    _page = page;
    _state?.setLastPage(page);
  }

  void _clearSurahSelection() {
    _selectedSurahNumber = null;
    _selectedSurahPage = null;
  }

  /// السورة المختارة يدويًا من الفهرس إن كانت الصفحة الحالية هي صفحة بدايتها.
  SurahInfo? _selectedSurahForPage(QuranIndex index, int page) {
    final int? selected = _selectedSurahNumber;
    if (selected == null || _selectedSurahPage != page || _page != page) {
      return null;
    }
    return index.surahByNumber(selected);
  }

  SurahInfo _displaySurahForPage(QuranIndex index, int page) {
    return _selectedSurahForPage(index, page) ?? index.surahForPage(page);
  }

  void _goToPage(int page, {int? surahNumber}) {
    final int target = page.clamp(1, QuranIndex.pageCount);
    final QuranIndex? index = _index;
    final int? selectedSurah =
        surahNumber != null &&
            index != null &&
            index.surahByNumber(surahNumber).startPage == target
        ? surahNumber
        : null;
    _selectedSurahNumber = selectedSurah;
    _selectedSurahPage = selectedSurah == null ? null : target;
    _page = target;
    _state?.setLastPage(target);
    if (_lastMode == ReadingMode.horizontal) {
      final PageController? controller = _horizontalController;
      if (controller != null && controller.hasClients) {
        controller.jumpToPage(target - 1);
      } else {
        final PageController? old = _horizontalController;
        _horizontalController = PageController(initialPage: target - 1);
        if (old != null) {
          WidgetsBinding.instance.addPostFrameCallback((_) => old.dispose());
        }
      }
    } else {
      _jumpVerticalTo(target);
    }
    if (mounted) {
      setState(() {});
    }
  }

  void _startAutoScroll() {
    if (_autoRunning || _index == null) {
      return;
    }
    _autoTimer?.cancel();
    _autoTimer = null;
    _autoRunning = true;
    _autoStarted = true;
    if (_lastMode == ReadingMode.vertical) {
      _autoTimer = Timer.periodic(
        const Duration(milliseconds: 40),
        (_) => _verticalAutoTick(),
      );
    } else {
      _scheduleHorizontalAutoTick();
    }
    if (mounted) {
      setState(() {});
    }
  }

  void _stopAutoScroll() {
    _autoTimer?.cancel();
    _autoTimer = null;
    if (_autoRunning) {
      _autoRunning = false;
      if (mounted) {
        setState(() {});
      }
    }
  }

  void _verticalAutoTick() {
    if (!_autoRunning || !mounted) {
      return;
    }
    final AppState? state = _state;
    if (state == null || !_verticalController.hasClients) {
      return;
    }
    final double speed = state.verticalSpeed.toDouble();
    final double max = _verticalController.position.maxScrollExtent;
    final double target = math.min(
      _verticalController.offset + speed * 1.2,
      max,
    );
    _verticalController.jumpTo(target);
    if (target >= max - 0.5) {
      _stopAutoScroll();
    }
  }

  void _scheduleHorizontalAutoTick() {
    if (!_autoRunning || !mounted) {
      return;
    }
    final int speed = _state?.horizontalSpeed ?? 3;
    final int intervalMs = 3600 - speed * 280;
    _autoTimer = Timer(Duration(milliseconds: intervalMs), () {
      if (!_autoRunning || !mounted) {
        return;
      }
      final PageController? controller = _horizontalController;
      if (controller == null || !controller.hasClients) {
        _stopAutoScroll();
        return;
      }
      final int next = _page + 1;
      if (next > QuranIndex.pageCount) {
        _stopAutoScroll();
        return;
      }
      controller.nextPage(
        duration: Duration(
          milliseconds: math.min<int>(420, intervalMs ~/ 2),
        ),
        curve: Curves.easeInOut,
      );
      _scheduleHorizontalAutoTick();
    });
  }

  Future<void> _openIndex() async {
    final QuranIndex? index = _index;
    if (index == null) {
      return;
    }
    final QuranPageSelection? selection = await showQuranIndexSheet(
      context,
      index: index,
      currentPage: _page,
    );
    if (selection != null && mounted) {
      _goToPage(selection.page, surahNumber: selection.surahNumber);
    }
  }

  Future<void> _openOptions() async {
    final int? page = await showReadingOptionsSheet(context);
    if (page != null && mounted) {
      _goToPage(page);
    }
  }

  void _toggleBookmark() {
    final AppState? state = _state;
    if (state == null) {
      return;
    }
    final AppStrings strings = AppStrings.of(context);
    final bool wasBookmarked = state.isBookmarked(_page);
    state.toggleBookmark(_page);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        duration: const Duration(seconds: 1),
        content: Text(
          wasBookmarked ? strings.bookmarkRemoved : strings.bookmarkAdded,
        ),
      ),
    );
  }

  Widget _barAction({
    required IconData icon,
    required String tooltip,
    required VoidCallback onPressed,
    Color? color,
  }) {
    return IconButton(
      onPressed: onPressed,
      tooltip: tooltip,
      icon: Icon(icon, size: 21, color: color),
      visualDensity: VisualDensity.compact,
      padding: const EdgeInsets.all(8),
      constraints: const BoxConstraints(minWidth: 40, minHeight: 40),
    );
  }

  @override
  Widget build(BuildContext context) {
    final AppState state = AppScope.of(context);
    final AppStrings strings = AppStrings.of(context);
    final ColorScheme colors = Theme.of(context).colorScheme;
    final QuranIndex? index = _index;
    final bool ready = index != null;
    final bool isArabic = strings.isArabic;
    final SurahInfo? displaySurah =
        index == null ? null : _displaySurahForPage(index, _page);
    final String title = displaySurah != null
        ? (isArabic ? displaySurah.nameAr : displaySurah.nameEn)
        : strings.quran;
    final bool vertical = state.readingMode == ReadingMode.vertical;
    final int speed = vertical ? state.verticalSpeed : state.horizontalSpeed;

    return Scaffold(
      appBar: AppBar(
        title: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text(
              title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w800,
              ),
            ),
            if (index != null)
              Text(
                '${strings.juzLabel(index.juzForPage(_page))} • ${strings.pageOf(_page)}',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: colors.primary,
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                ),
              ),
          ],
        ),
        actions: <Widget>[
          _barAction(
            icon: Icons.keyboard_double_arrow_down_rounded,
            tooltip: strings.autoScroll,
            color: _autoRunning ? colors.primary : null,
            onPressed: _startAutoScroll,
          ),
          _barAction(
            icon: state.isBookmarked(_page)
                ? Icons.bookmark_rounded
                : Icons.bookmark_border_rounded,
            tooltip: state.isBookmarked(_page)
                ? strings.removeBookmark
                : strings.addBookmark,
            color: state.isBookmarked(_page) ? colors.primary : null,
            onPressed: _toggleBookmark,
          ),
          _barAction(
            icon: Icons.format_list_bulleted_rounded,
            tooltip: strings.quranIndexTitle,
            onPressed: ready ? _openIndex : () {},
          ),
          _barAction(
            icon: Icons.tune_rounded,
            tooltip: strings.readingToolsTitle,
            onPressed: ready ? _openOptions : () {},
          ),
          const SizedBox(width: 4),
        ],
      ),
      body: Stack(
        children: <Widget>[
          Positioned.fill(child: _buildBody(state, strings)),
          if (_autoStarted && ready)
            Positioned(
              left: 0,
              right: 0,
              bottom: 14 + MediaQuery.paddingOf(context).bottom,
              child: Center(
                child: _AutoScrollBar(
                  speed: speed,
                  running: _autoRunning,
                  onSlower: () {
                    if (vertical) {
                      state.setVerticalSpeed(state.verticalSpeed - 1);
                    } else {
                      state.setHorizontalSpeed(state.horizontalSpeed - 1);
                    }
                  },
                  onFaster: () {
                    if (vertical) {
                      state.setVerticalSpeed(state.verticalSpeed + 1);
                    } else {
                      state.setHorizontalSpeed(state.horizontalSpeed + 1);
                    }
                  },
                  onToggle: _autoRunning ? _stopAutoScroll : _startAutoScroll,
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildBody(AppState state, AppStrings strings) {
    if (_loading) {
      return const Center(child: CircularProgressIndicator());
    }
    final QuranIndex? index = _index;
    if (index == null || _loadError != null) {
      final ColorScheme colors = Theme.of(context).colorScheme;
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Icon(Icons.error_outline_rounded, size: 42, color: colors.error),
              const SizedBox(height: 12),
              Text(
                strings.quranIndexLoadError,
                textAlign: TextAlign.center,
                style: TextStyle(color: colors.onSurface, fontSize: 15),
              ),
              const SizedBox(height: 14),
              FilledButton(
                onPressed: _loadIndex,
                child: Text(strings.retry),
              ),
            ],
          ),
        ),
      );
    }

    if (_lastMode == ReadingMode.horizontal) {
      return _buildHorizontal(state, index);
    }
    return _buildVertical(state, index);
  }

  Widget _buildVertical(AppState state, QuranIndex index) {
    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        final double pageWidth = math.min(constraints.maxWidth - 24, 560.0);
        final double pageHeight = pageWidth / 0.68;
        final double extent = pageHeight + 16;
        final bool extentChanged =
            _verticalExtent > 0 && (extent - _verticalExtent).abs() > 0.5;
        _verticalExtent = extent;
        if (extentChanged) {
          _verticalJumpPending = true;
        }

        if (_verticalJumpPending) {
          _verticalJumpPending = false;
          _suppressVerticalSync = true;
          final int targetPage = _page;
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (!mounted || _lastMode != ReadingMode.vertical) {
              _suppressVerticalSync = false;
              return;
            }
            _jumpVerticalTo(targetPage);
          });
        }

        return ListView.builder(
          controller: _verticalController,
          itemExtent: extent,
          itemCount: QuranIndex.pageCount,
          padding: EdgeInsets.zero,
          itemBuilder: (BuildContext context, int position) {
            return Center(
              child: SizedBox(
                width: pageWidth,
                height: pageHeight,
                child: QuranPageSheet(
                  index: index,
                  page: position + 1,
                  surahOverride: _selectedSurahForPage(index, position + 1),
                  paletteIndex: state.quranPageColor,
                  fontSize: state.fontSize.toDouble(),
                ),
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildHorizontal(AppState state, QuranIndex index) {
    final PageController controller = _horizontalController ??=
        PageController(initialPage: _page - 1);
    return PageView.builder(
      controller: controller,
      itemCount: QuranIndex.pageCount,
      onPageChanged: (int position) {
        final int next = position + 1;
        if (next != _page) {
          _clearSurahSelection();
          _page = next;
          _state?.setLastPage(next);
          if (mounted) {
            setState(() {});
          }
        }
      },
      itemBuilder: (BuildContext context, int position) {
        return LayoutBuilder(
          builder: (BuildContext context, BoxConstraints constraints) {
            final double fittedWidth =
                (constraints.maxHeight - 20) * 0.68;
            final double pageWidth = math.min(
              constraints.maxWidth - 24,
              math.min(560.0, fittedWidth),
            );
            final double pageHeight = pageWidth / 0.68;
            return Center(
              child: SizedBox(
                width: pageWidth,
                height: pageHeight,
                child: QuranPageSheet(
                  index: index,
                  page: position + 1,
                  surahOverride: _selectedSurahForPage(index, position + 1),
                  paletteIndex: state.quranPageColor,
                  fontSize: state.fontSize.toDouble(),
                ),
              ),
            );
          },
        );
      },
    );
  }
}

class _AutoScrollBar extends StatelessWidget {
  const _AutoScrollBar({
    required this.speed,
    required this.running,
    required this.onSlower,
    required this.onFaster,
    required this.onToggle,
    super.key,
  });

  final int speed;
  final bool running;
  final VoidCallback onSlower;
  final VoidCallback onFaster;
  final VoidCallback onToggle;

  @override
  Widget build(BuildContext context) {
    final AppStrings strings = AppStrings.of(context);
    final ColorScheme colors = Theme.of(context).colorScheme;

    return Material(
      color: colors.surfaceContainer,
      elevation: 5,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: AppColors.gold.withAlpha(160)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          // ترتيب ثابت من اليسار لليمين: زر (+) ثم زر الإيقاف/التشغيل في منتصف
          // اللوحة تمامًا ثم قيمة السرعة وزر (−). العرضان المتساويان للجانبين
          // يضمنان بقاء الزر الأوسط في منتصف اللوحة بدقة.
          textDirection: TextDirection.ltr,
          children: <Widget>[
            SizedBox(
              width: 70,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: <Widget>[
                  IconButton(
                    onPressed: speed < 10 ? onFaster : null,
                    tooltip: strings.speed,
                    icon: const Icon(Icons.add_rounded, size: 18),
                    visualDensity: VisualDensity.compact,
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(
                      minWidth: 34,
                      minHeight: 34,
                    ),
                  ),
                ],
              ),
            ),
            TextButton.icon(
              onPressed: onToggle,
              icon: Icon(
                running ? Icons.stop_rounded : Icons.play_arrow_rounded,
                size: 18,
              ),
              label: Text(running ? strings.stop : strings.play),
              style: TextButton.styleFrom(
                minimumSize: const Size(0, 34),
                padding: const EdgeInsets.symmetric(horizontal: 8),
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                textStyle: const TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            SizedBox(
              width: 70,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                textDirection: TextDirection.ltr,
                children: <Widget>[
                  Container(
                    width: 22,
                    alignment: Alignment.center,
                    child: Text(
                      '$speed',
                      style: TextStyle(
                        color: colors.onSurface,
                        fontSize: 14,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  IconButton(
                    onPressed: speed > 1 ? onSlower : null,
                    tooltip: strings.speed,
                    icon: const Icon(Icons.remove_rounded, size: 18),
                    visualDensity: VisualDensity.compact,
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(
                      minWidth: 34,
                      minHeight: 34,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
