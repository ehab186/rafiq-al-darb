import 'dart:async';
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../app.dart';
import '../../l10n/app_strings.dart';
import '../../models/quran_content_models.dart';
import '../../models/quran_index.dart';
import '../../models/reading_mode.dart';
import '../../services/quran_repository.dart';
import '../../state/app_state.dart';
import '../../theme/app_colors.dart';
import 'quran_audio_screen.dart';
import 'quran_index_sheet.dart';
import 'quran_search_sheet.dart';
import 'quran_translation_sheet.dart';
import 'quran_page_view.dart';
import 'quran_tafsir_sheet.dart';
import 'reading_options_sheet.dart';

const double _pageHorizontalMargin = 8;
const double _pageVerticalMargin = 6;

/// يتتبّع بداية سحب المستخدم حتى تحسم فيزياء التصفح هدف الصفحة التالية.
class QuranPagingGestureTracker {
  double? startPixels;
  int? basePage;

  /// الموضع المستهدف الذي حُدد للإيماءة الحالية. يبقى محفوظًا حتى لو أعادت
  /// القائمة حساب أبعادها أثناء الانطلاق (مثل قياس صفحات جديدة أثناء
  /// الحركة) حتى لا تفقد الإيماءة هدفها وتتوقف في منتصف الطريق.
  double? ballisticTarget;

  bool get hasGesture => startPixels != null && basePage != null;

  void begin(ScrollMetrics metrics, int pageCount, {int? page}) {
    final double viewport = metrics.viewportDimension;
    if (!viewport.isFinite || viewport <= 0) {
      startPixels = null;
      basePage = null;
      ballisticTarget = null;
      return;
    }
    startPixels = metrics.pixels;
    final int maxPage = math.max(0, pageCount - 1);
    basePage = (page ?? (metrics.pixels / viewport).round()).clamp(0, maxPage);
    ballisticTarget = null;
  }

  void clear() {
    startPixels = null;
    basePage = null;
    ballisticTarget = null;
  }
}

/// فيزياء تصفح تجعل السحبة الواحدة تنقل صفحة واحدة كحد أقصى في الاتجاهين.
///
/// إذا تجاوزت السرعة [velocityThreshold] بكسل/ثانية، أو تجاوزت المسافة
/// [minimumThreshold] (مع نسبة [thresholdFraction] من بعد الصفحة بين حدّي
/// [minimumThreshold] و[maximumThreshold])، ينتقل الهدف صفحة واحدة من صفحة
/// بداية الإيماءة فقط، ثم يعود بسلاسة إلى الصفحة نفسها إن لم تتحقق العتبة.
class QuranPagingScrollPhysics extends ScrollPhysics {
  const QuranPagingScrollPhysics({
    required this.tracker,
    super.parent,
  });

  final QuranPagingGestureTracker tracker;

  static const double thresholdFraction = 0.18;
  static const double minimumThreshold = 48;
  static const double maximumThreshold = 110;
  static const double velocityThreshold = 350;

  /// نابض سريع الحركة وقليل التباطؤ لالتقاط الصفحة فور رفع الإصبع بدل
  /// الشعور بثقل الانتقال بين الصفحات.
  static final SpringDescription pageSpring =
      SpringDescription.withDampingRatio(
        mass: 0.5,
        stiffness: 320.0,
        ratio: 1.0,
      );

  @override
  QuranPagingScrollPhysics applyTo(ScrollPhysics? ancestor) {
    return QuranPagingScrollPhysics(
      tracker: tracker,
      parent: buildParent(ancestor),
    );
  }

  @override
  double applyPhysicsToUserOffset(ScrollMetrics position, double offset) {
    final double adjusted = super.applyPhysicsToUserOffset(position, offset);
    final double? startPixels = tracker.startPixels;
    final int? basePage = tracker.basePage;
    final double viewport = position.viewportDimension;
    if (startPixels == null ||
        basePage == null ||
        !viewport.isFinite ||
        viewport <= 0) {
      return adjusted;
    }
    // لا يُسمح لسحبة واحدة بتجاوز حدود الصفحة المجاورة لصفحة بداية الإيماءة،
    // حتى لا تتخطى السحبة القوية أكثر من صفحة واحدة أثناء السحب نفسه.
    final double lower = math.max(
      position.minScrollExtent,
      (basePage - 1) * viewport,
    );
    final double upper = math.min(
      position.maxScrollExtent,
      (basePage + 1) * viewport,
    );
    // [applyUserOffset] يطرح القيمة المُعادة من pixels، لذا نحدّ الموضع
    // الناتج نفسه ثم نعيد الفرق بالإشارة الصحيحة.
    final double targetPixels = (position.pixels - adjusted).clamp(
      lower,
      upper,
    );
    return position.pixels - targetPixels;
  }

  @override
  Simulation? createBallisticSimulation(
    ScrollMetrics position,
    double velocity,
  ) {
    final double? startPixels = tracker.startPixels;
    final int? basePage = tracker.basePage;
    final double viewport = position.viewportDimension;

    if (startPixels == null ||
        basePage == null ||
        !viewport.isFinite ||
        viewport <= 0) {
      return super.createBallisticSimulation(position, velocity);
    }

    final double? plannedTarget = tracker.ballisticTarget;
    double targetPixels;
    if (plannedTarget != null) {
      // إعادة حساب الأبعاد أثناء الانطلاق لا تغيّر الصفحة المستهدفة.
      targetPixels = plannedTarget
          .clamp(position.minScrollExtent, position.maxScrollExtent)
          .toDouble();
    } else {
      final double threshold = (viewport * thresholdFraction)
          .clamp(minimumThreshold, maximumThreshold)
          .toDouble();
      final double dragDelta = position.pixels - startPixels;
      int direction = 0;
      if (velocity.abs() >= velocityThreshold) {
        direction = velocity > 0 ? 1 : -1;
      } else if (dragDelta.abs() >= threshold) {
        direction = dragDelta > 0 ? 1 : -1;
      }
      final int maxPage = (position.maxScrollExtent / viewport).round();
      final int targetPage = (basePage + direction).clamp(
        0,
        math.max(0, maxPage),
      );
      targetPixels = (position.minScrollExtent + targetPage * viewport)
          .clamp(position.minScrollExtent, position.maxScrollExtent)
          .toDouble();
    }

    if ((targetPixels - position.pixels).abs() <= 0.01) {
      tracker.clear();
      if (position.pixels < position.minScrollExtent ||
          position.pixels > position.maxScrollExtent) {
        return super.createBallisticSimulation(position, velocity);
      }
      return null;
    }
    tracker.ballisticTarget = targetPixels;

    return ScrollSpringSimulation(
      pageSpring,
      position.pixels,
      targetPixels,
      velocity,
      tolerance: toleranceFor(position),
    );
  }
}

/// فيزياء القائمة الرأسية المتصلة حيث تختلف ارتفاعات الصفحات.
///
/// الصفحة القصيرة تملأ الشاشة وتُثبَّت السحبة على حدود صفحة كاملة، بينما
/// الصفحة الطويلة تتمدد ويُمرَّر داخلها بسلاسة. تمنع السحبة الواحدة من تجاوز
/// بداية الصفحة السابقة أو التالية لصفحة بداية الإيماءة، فلا تتخطى أكثر من صفحة.
class QuranVerticalPagingScrollPhysics extends ScrollPhysics {
  const QuranVerticalPagingScrollPhysics({
    required this.tracker,
    required this.layout,
    super.parent,
  });

  final QuranPagingGestureTracker tracker;
  final QuranVerticalPageLayout layout;

  static const double thresholdFraction =
      QuranPagingScrollPhysics.thresholdFraction;
  static const double minimumThreshold =
      QuranPagingScrollPhysics.minimumThreshold;
  static const double maximumThreshold =
      QuranPagingScrollPhysics.maximumThreshold;
  static const double velocityThreshold =
      QuranPagingScrollPhysics.velocityThreshold;

  @override
  QuranVerticalPagingScrollPhysics applyTo(ScrollPhysics? ancestor) {
    return QuranVerticalPagingScrollPhysics(
      tracker: tracker,
      layout: layout,
      parent: buildParent(ancestor),
    );
  }

  @override
  double applyPhysicsToUserOffset(ScrollMetrics position, double offset) {
    final double adjusted = super.applyPhysicsToUserOffset(position, offset);
    final double? startPixels = tracker.startPixels;
    final int? basePage = tracker.basePage;
    if (startPixels == null ||
        basePage == null ||
        layout.pageCount == 0 ||
        !position.viewportDimension.isFinite ||
        position.viewportDimension <= 0) {
      return adjusted;
    }
    final int base = basePage + 1;
    final double lower = math.max(
      position.minScrollExtent,
      base > 1 ? layout.startOfPage(base - 1) : position.minScrollExtent,
    );
    final double upper = math.min(
      position.maxScrollExtent,
      base < layout.pageCount
          ? layout.startOfPage(base + 1)
          : position.maxScrollExtent,
    );
    final double targetPixels = (position.pixels - adjusted).clamp(
      lower,
      upper,
    );
    return position.pixels - targetPixels;
  }

  @override
  Simulation? createBallisticSimulation(
    ScrollMetrics position,
    double velocity,
  ) {
    final double? startPixels = tracker.startPixels;
    final int? basePage = tracker.basePage;
    final double viewport = position.viewportDimension;
    if (startPixels == null ||
        basePage == null ||
        layout.pageCount == 0 ||
        !viewport.isFinite ||
        viewport <= 0) {
      return super.createBallisticSimulation(position, velocity);
    }

    final double min = position.minScrollExtent;
    final double max = position.maxScrollExtent;
    final double pixels = position.pixels;
    if (pixels < min - 0.01 || pixels > max + 0.01) {
      tracker.clear();
      return super.createBallisticSimulation(position, velocity);
    }

    double target;
    final double? plannedTarget = tracker.ballisticTarget;
    if (plannedTarget != null) {
      // إعادة حساب أبعاد القائمة أثناء الانطلاق (عند قياس صفحات جديدة) لا
      // تُلغي الهدف المحدد للإيماءة.
      target = plannedTarget.clamp(min, max).toDouble();
    } else {
      final int base = basePage + 1;
      final int currentPage = layout.pageAtOffset(pixels);
      final double currentStart = layout.startOfPage(currentPage);
      final double currentEnd = layout.endOfPage(currentPage);

      // عند الوصول إلى حد صفحة كاملة يبقى الموضع عليه دون قفزة إضافية.
      if ((pixels - currentStart).abs() <= 0.01) {
        tracker.clear();
        return null;
      }

      final double threshold =
          (viewport * thresholdFraction)
              .clamp(minimumThreshold, maximumThreshold)
              .toDouble();
      if (layout.isLongPage(currentPage)) {
        // داخل الصفحة الطويلة يتحرك الموضع بحرية مع قصور حركة محدود لا يتجاوز
        // حدود الصفحة المجاورة، فلا يُضغط النص ولا تتخطى السحبة صفحة كاملة.
        final double projected = pixels + velocity * 0.18;
        target = projected
            .clamp(
              math.max(currentStart, min),
              math.min(currentEnd, max),
            )
            .toDouble();
      } else if (currentPage == base) {
        final double dragDelta = pixels - startPixels;
        final bool advance =
            velocity >= velocityThreshold || dragDelta >= threshold;
        target = advance
            ? layout.startOfPage(math.min(layout.pageCount, base + 1))
            : layout.startOfPage(base);
      } else if (currentPage == base - 1) {
        final double dragDelta = pixels - startPixels;
        final bool retreat =
            velocity <= -velocityThreshold || -dragDelta >= threshold;
        target = retreat
            ? layout.startOfPage(base - 1)
            : layout.startOfPage(base);
      } else {
        target = layout.settleOffsetFor(pixels, max);
      }
      target = target.clamp(min, max).toDouble();
      tracker.ballisticTarget = target;
    }

    if ((target - pixels).abs() <= 0.01) {
      tracker.clear();
      return null;
    }
    return ScrollSpringSimulation(
      QuranPagingScrollPhysics.pageSpring,
      pixels,
      target,
      velocity,
      tolerance: toleranceFor(position),
    );
  }
}

/// قارئ المصحف: يبدأ دائمًا بفهرس السور، ثم يعرض صفحات المصحف كاملة بإطار
/// ذهبي ونص عثماني مع تمرير تلقائي وحفظ آخر صفحة.
///
/// لا توجد عدّادات للصلاة داخل المصحف، وتُحمّل بيانات المصحف من
/// [QuranRepository] وتُعرض الآيات كما وردت في النص العثماني المعتمد. تُشتق
/// السورة والصفحة والجزء والحزب من خريطة الآيات المعتمدة، ولا تُستخدم حقول
/// ملخص الصفحات القديمة في الفهرس.
/// منفذ أوامر صوتية داخل المصحف المفتوح حاليًا (أدوات، صوتيات، تفسير،
/// ترجمة، بحث، سورة برقمها) حتى ينفذ الأمر في مكانه من غير فتح نسخة تانية.
final ValueNotifier<void Function(String)?> quranReaderVoiceAction =
    ValueNotifier<void Function(String)?>(null);

class QuranReaderScreen extends StatefulWidget {
  const QuranReaderScreen({
    super.key,
    this.repository,
    this.initialSurahNumber,
    this.initialTool,
    this.initialPage,
  });

  /// صفحة تُفتح مباشرة (لقسم المفضلة: آية مظللة أو علامة مرجعية).
  final int? initialPage;

  /// سورة تُفتح مباشرة على صفحتها (للأمر الصوتي «افتح سورة البقرة»).
  final int? initialSurahNumber;

  /// فرع يُفتح عند الدخول: tools/audio/tafsir/translation/search.
  final String? initialTool;

  /// مستودع بيانات القرآن؛ يُستخدم في الاختبارات أو عند الحاجة، وإلا يُنشأ
  /// مستودع افتراضي يقرأ الأصول المعتمدة.
  final QuranRepository? repository;

  @override
  State<QuranReaderScreen> createState() => _QuranReaderScreenState();
}

class _QuranReaderScreenState extends State<QuranReaderScreen> {
  late final QuranRepository _repository;

  ScrollController? _verticalController;
  QuranVerticalPageLayout? _verticalLayout;
  bool _verticalLayoutRestorePending = false;
  PageController? _horizontalController;
  bool _verticalNeedsRecreate = true;
  bool _verticalUserDragging = false;
  bool _horizontalUserDragging = false;
  bool _suppressVerticalSync = false;
  bool _suppressHorizontalSync = false;
  bool _pointerSettlePending = false;
  final QuranPagingGestureTracker _verticalGesture =
      QuranPagingGestureTracker();
  final QuranPagingGestureTracker _horizontalGesture =
      QuranPagingGestureTracker();

  QuranData? _data;
  bool _loading = true;
  Object? _loadError;

  AppState? _state;
  bool _initialized = false;
  int _page = 1;
  ReadingMode _lastMode = ReadingMode.vertical;
  bool _showIndex = true;
  bool _initialToolDone = false;
  void Function(String)? _voiceHandler;
  int? _selectedSurahNumber;
  int? _selectedSurahPage;

  Timer? _autoTimer;
  bool _autoRunning = false;
  bool _autoStarted = false;
  bool _firstAutoActivation = true;

  @override
  void initState() {
    super.initState();
    _repository = widget.repository ?? QuranRepository();
    if (widget.initialSurahNumber != null ||
        widget.initialTool != null ||
        widget.initialPage != null) {
      _showIndex = false;
    }
    _voiceHandler = _handleVoiceAction;
    quranReaderVoiceAction.value = _voiceHandler;
    _loadData();
  }

  /// تنفيذ أمر صوتي داخل المصحف المفتوح: أدواته وفروعه وسوره.
  void _handleVoiceAction(String action) {
    if (!mounted) return;
    if (action.startsWith('surah:')) {
      final int? number = int.tryParse(action.substring(6));
      final QuranData? data = _data;
      if (number == null || data == null) return;
      setState(() => _showIndex = false);
      _goToPage(data.ayahMap.pageOfSurah(number), surahNumber: number);
      return;
    }
    setState(() => _showIndex = false);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      if (action.startsWith('reciter:')) {
        final List<String> parts = action.substring(8).split('|');
        _openTool(
          'audio',
          autoPlayReciterName: parts.first,
          initialStyle: parts.length > 1 ? parts[1] : null,
        );
      } else if (action.startsWith('style:')) {
        _openTool(
          'audio',
          initialStyle: action.substring(6),
          autoPlayStyle: true,
        );
      } else {
        _openTool(action);
      }
    });
  }

  /// فتح فرع من فروع المصحف: الأدوات أو أحد أبوابها مباشرة.
  Future<void> _openTool(
    String tool, {
    String? autoPlayReciterName,
    String? initialStyle,
    bool autoPlayStyle = false,
  }) async {
    // فرع صوتي جاي من بره المصحف: style:mujawwad يفتح الصوتيات
    // على تبويب المجود ويشغّل.
    if (tool.startsWith('style:')) {
      initialStyle = tool.substring(6);
      autoPlayStyle = true;
      tool = 'audio';
    }
    if (_autoRunning) {
      _stopAutoScroll(settle: true);
    }
    final QuranData? data = _data;
    final SurahInfo? surah = data == null
        ? null
        : _displaySurahForPage(data, _page);
    final bool isArabic = AppStrings.of(context).isArabic;
    final String? surahName = surah == null
        ? null
        : (isArabic ? surah.nameAr : surah.nameEn);
    switch (tool) {
      case 'audio':
        await showModalBottomSheet<void>(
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
            borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
          ),
          clipBehavior: Clip.antiAlias,
          builder: (BuildContext sheetContext) => SizedBox(
            height: MediaQuery.sizeOf(sheetContext).height * 0.89,
            child: QuranAudioScreen(
              currentSurah: surah?.number ?? 1,
              currentSurahName: surahName,
              autoPlayReciterName: autoPlayReciterName,
              initialStyle: initialStyle ?? 'murattal',
              autoPlayStyle: autoPlayStyle,
            ),
          ),
        );
      case 'tafsir':
        await showTafsirPickerSheet(context);
      case 'translation':
        await showTranslationPickerSheet(context);
      case 'search':
        final int? page = await showQuranSearchSheet(context);
        if (page != null && mounted) {
          _goToPage(page);
        }
      default:
        await _openOptions();
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final AppState state = AppScope.of(context);
    _state = state;
    if (!_initialized) {
      _initialized = true;
      final int pageCount = _data?.pageCount ?? QuranIndex.pageCount;
      _page = (widget.initialPage ?? state.lastPage).clamp(1, pageCount); 
      _lastMode = state.readingMode;
      _verticalNeedsRecreate = true;
      if (_lastMode == ReadingMode.horizontal) {
        _horizontalController = _createHorizontalController(_page);
      }
      return;
    }

    final ReadingMode mode = state.readingMode;
    if (mode != _lastMode) {
      _lastMode = mode;
      _autoTimer?.cancel();
      _autoTimer = null;
      _autoRunning = false;
      _verticalUserDragging = false;
      _horizontalUserDragging = false;
      _pointerSettlePending = false;
      _verticalGesture.clear();
      _horizontalGesture.clear();
      _verticalNeedsRecreate = true;
      _disposeVerticalControllerLater();
      _disposeHorizontalControllerLater();
      if (mode == ReadingMode.horizontal) {
        _horizontalController = _createHorizontalController(_page);
      }
    }
  }

  @override
  void dispose() {
    if (quranReaderVoiceAction.value == _voiceHandler) {
      quranReaderVoiceAction.value = null;
    }
    _autoTimer?.cancel();
    _autoTimer = null;
    final ScrollController? vertical = _verticalController;
    if (vertical != null) {
      vertical.removeListener(_onVerticalScroll);
      vertical.dispose();
    }
    _verticalController = null;
    _verticalLayout = null;
    _verticalLayoutRestorePending = false;
    final PageController? horizontal = _horizontalController;
    if (horizontal != null) {
      horizontal.removeListener(_onHorizontalScroll);
      horizontal.dispose();
    }
    _horizontalController = null;
    super.dispose();
  }

  PageController _createHorizontalController(int page) {
    final int safePage = page.clamp(1, _data?.pageCount ?? QuranIndex.pageCount);
    final PageController controller = PageController(initialPage: safePage - 1);
    controller.addListener(_onHorizontalScroll);
    return controller;
  }

  ScrollController _createVerticalController(
    int page,
    QuranVerticalPageLayout layout,
  ) {
    final int safePage = page.clamp(1, layout.pageCount);
    // عند اختيار سورة من الفهرس الأول لا تكون القائمة مبنية بعد، فلا يصل
    // _jumpVerticalToPage إلى متحكم؛ تُحمل إزاحة بداية السورة هنا حتى
    // تظهر بداية السورة نفسها فورًا لا أول صفحتها المشتركة.
    double initialOffset = layout.startOfPage(safePage);
    final int? selectedSurah = _selectedSurahNumber;
    if (selectedSurah != null && _selectedSurahPage == safePage) {
      initialOffset +=
          layout.offsetOfSurahStartInPage(safePage, selectedSurah);
    }
    final ScrollController controller = ScrollController(
      initialScrollOffset: initialOffset,
    );
    controller.addListener(_onVerticalScroll);
    _verticalNeedsRecreate = false;
    return controller;
  }

  void _disposeHorizontalControllerLater() {
    final PageController? old = _horizontalController;
    _horizontalController = null;
    if (old == null) {
      return;
    }
    old.removeListener(_onHorizontalScroll);
    WidgetsBinding.instance.addPostFrameCallback((_) => old.dispose());
  }

  void _disposeVerticalControllerLater() {
    final ScrollController? old = _verticalController;
    _verticalController = null;
    if (old == null) {
      return;
    }
    old.removeListener(_onVerticalScroll);
    WidgetsBinding.instance.addPostFrameCallback((_) => old.dispose());
  }

  void _onVerticalScroll() {
    if (_suppressVerticalSync ||
        _verticalLayoutRestorePending ||
        !mounted) {
      return;
    }
    final ScrollController? controller = _verticalController;
    final QuranVerticalPageLayout? layout = _verticalLayout;
    if (controller == null || !controller.hasClients || layout == null) {
      return;
    }
    final double pixels = controller.position.pixels;
    if (!pixels.isFinite) {
      return;
    }
    _updatePage(layout.pageAtOffset(pixels));
  }

  void _onHorizontalScroll() {
    if (_suppressHorizontalSync || !mounted) {
      return;
    }
    final PageController? controller = _horizontalController;
    if (controller == null || !controller.hasClients) {
      return;
    }
    final double? current = controller.page;
    if (current == null || !current.isFinite) {
      return;
    }
    final int pageCount = _data?.pageCount ?? QuranIndex.pageCount;
    final int target = (current.round() + 1).clamp(1, pageCount);
    _updatePage(target);
  }

  void _updatePage(int page) {
    final int pageCount = _data?.pageCount ?? QuranIndex.pageCount;
    final int target = page.clamp(1, pageCount);
    if (target == _page) {
      return;
    }
    // يبقى اختيار السورة من الفهرس ساريًا أثناء التنقل اليدوي داخل صفحات
    // السورة نفسها حتى لا يرجع الهيدر لسورة بداية الصفحة المشتركة،
    // ويُلغى فقط عند الخروج من نطاق السورة.
    final int? selectedSurah = _selectedSurahNumber;
    final QuranData? data = _data;
    final bool insideSelectedSurah =
        selectedSurah != null &&
        data != null &&
        _selectedSurahPage != null &&
        target >= _selectedSurahPage! &&
        (selectedSurah >= data.surahCount ||
            target < data.ayahMap.pageOfSurah(selectedSurah + 1));
    if (!insideSelectedSurah) {
      _clearSurahSelection();
    }
    _page = target;
    _state?.setLastPage(target);
    if (mounted) {
      setState(() {});
    }
  }

  Future<void> _loadData() async {
    setState(() {
      _loading = true;
      _loadError = null;
      _data = null;
    });
    try {
      final QuranData data = await _repository.load();
      if (!mounted) {
        return;
      }
      setState(() {
        _data = data;
        _loading = false;
        final int pageCount = data.pageCount;
        if (_page < 1 || _page > pageCount) {
          _page = _page.clamp(1, pageCount);
        }
        _verticalNeedsRecreate = true;
      });
      final int? initialSurah = widget.initialSurahNumber;
      if (initialSurah != null &&
          initialSurah >= 1 &&
          initialSurah <= data.surahCount) {
        _goToPage(
          data.ayahMap.pageOfSurah(initialSurah),
          surahNumber: initialSurah,
        );
      }
      final String? initialTool = widget.initialTool;
      if (initialTool != null && !_initialToolDone) {
        _initialToolDone = true;
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) _openTool(initialTool);
        });
      }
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

  void _clearSurahSelection() {
    _selectedSurahNumber = null;
    _selectedSurahPage = null;
  }

  /// السورة المختارة يدويًا من الفهرس إن كانت الصفحة الحالية هي صفحة بدايتها.
  SurahInfo? _selectedSurahForPage(QuranData data, int page) {
    final int? selected = _selectedSurahNumber;
    if (selected == null || _selectedSurahPage == null || _page != page) {
      return null;
    }
    if (selected < 1 || selected > data.surahCount) {
      return null;
    }
    if (page < _selectedSurahPage! ||
        (selected < data.surahCount &&
            page >= data.ayahMap.pageOfSurah(selected + 1))) {
      return null;
    }
    return data.index.surahByNumber(selected);
  }

  SurahInfo _displaySurahForPage(QuranData data, int page) {
    // اختيار سورة من الفهرس يطابق اسمها فورًا في الشريط العلوي والصوتيات
    // حتى لو بدأت في منتصف صفحة مشتركة (يوسف بعد نهاية هود في 235)،
    // لأن الانتقال ينزل عند بداية السورة نفسها. في التنقل العادي بلا
    // اختيار يطابق الاسم سورة بداية الصفحة كما في هيدر الصفحة.
    final SurahInfo? selected = _selectedSurahForPage(data, page);
    if (selected != null) {
      return selected;
    }
    final int startIndex = data.ayahMap.startOfPage(
      page.clamp(1, data.pageCount),
    );
    final int surahNumber = data.ayahMap.locate(startIndex).surahNumber;
    return data.index.surahByNumber(surahNumber);
  }

  void _jumpVerticalToPage(int page, {int? surahNumber}) {
    _verticalUserDragging = false;
    _verticalLayoutRestorePending = false;
    _verticalGesture.clear();
    final ScrollController? controller = _verticalController;
    final QuranVerticalPageLayout? layout = _verticalLayout;
    if (controller == null ||
        !controller.hasClients ||
        layout == null) {
      _disposeVerticalControllerLater();
      _verticalNeedsRecreate = true;
      return;
    }
    final int safePage = page.clamp(1, layout.pageCount);
    // قياس الصفحة الهدف (والصفحات قبلها) يجعل امتداد القائمة المحسوب يشمل
    // موضعها كاملًا، ثم يُنفَّذ الانتقال بعد إعادة تخطيط الإطار الجديد حتى لا
    // تُقيَّد القفزة بامتداد قديم لم يشمل الصفحة الهدف بعد.
    double target = layout.startOfPage(safePage);
    if (surahNumber != null) {
      target += layout.offsetOfSurahStartInPage(safePage, surahNumber);
    }
    layout.ensureMeasured(safePage);
    _verticalLayoutRestorePending = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!identical(_verticalLayout, layout)) {
        return;
      }
      if (!mounted) {
        _verticalLayoutRestorePending = false;
        return;
      }
      _verticalLayoutRestorePending = false;
      if (!controller.hasClients) {
        return;
      }
      final double clamped = target
          .clamp(
            controller.position.minScrollExtent,
            controller.position.maxScrollExtent,
          )
          .toDouble();
      _suppressVerticalSync = true;
      controller.jumpTo(clamped);
      _suppressVerticalSync = false;
    });
  }

  void _goToPage(int page, {int? surahNumber}) {
    final QuranData? data = _data;
    final int pageCount = data?.pageCount ?? QuranIndex.pageCount;
    final int target = page.clamp(1, pageCount);
    final bool hasValidSelectedSurah =
        surahNumber != null &&
        data != null &&
        surahNumber >= 1 &&
        surahNumber <= data.surahCount &&
        data.ayahMap.pageOfSurah(surahNumber) == target;
    _selectedSurahNumber = hasValidSelectedSurah ? surahNumber : null;
    _selectedSurahPage = hasValidSelectedSurah ? target : null;
    _page = target;
    _state?.setLastPage(target);
    _verticalUserDragging = false;
    _horizontalUserDragging = false;
    _pointerSettlePending = false;
    _verticalGesture.clear();
    _horizontalGesture.clear();
    if (_autoRunning) {
      _autoTimer?.cancel();
      _autoTimer = null;
      _autoRunning = false;
    }
    if (_lastMode == ReadingMode.horizontal) {
      final PageController? controller = _horizontalController;
      if (controller != null && controller.hasClients) {
        _suppressHorizontalSync = true;
        controller.jumpToPage(target - 1);
        _suppressHorizontalSync = false;
      } else {
        _disposeHorizontalControllerLater();
        _horizontalController = _createHorizontalController(target);
      }
    } else {
      _jumpVerticalToPage(target, surahNumber: surahNumber);
    }
    if (mounted) {
      setState(() {});
    }
  }

  void _handleSelection(QuranPageSelection selection) {
    final QuranData? data = _data;
    if (data == null) {
      return;
    }
    int page = selection.page;
    final int? selectedSurah = selection.surahNumber;
    if (selectedSurah != null &&
        selectedSurah >= 1 &&
        selectedSurah <= data.surahCount) {
      page = data.ayahMap.pageOfSurah(selectedSurah);
    }
    _showIndex = false;
    _goToPage(page, surahNumber: selectedSurah);
  }

  void _startAutoScroll() {
    if (_autoRunning || _data == null) {
      return;
    }
    final AppState? state = _state;
    if (state == null) {
      return;
    }
    if (_firstAutoActivation) {
      _firstAutoActivation = false;
      // أول تشغيل للتمرير التلقائي يبدأ دائمًا من السرعة 1 (الأبطأ) بغض
      // النظر عن أي قيمة محفوظة أو افتراضية سابقة، ثم يستطيع المستخدم
      // تعديلها من لوحة التمرير.
      if (_lastMode == ReadingMode.vertical) {
        state.setVerticalSpeed(1);
      } else {
        state.setHorizontalSpeed(1);
      }
    }
    _verticalGesture.clear();
    _horizontalGesture.clear();
    _autoTimer?.cancel();
    _autoTimer = Timer.periodic(
      const Duration(milliseconds: 40),
      (_) => _autoTick(),
    );
    _autoRunning = true;
    _autoStarted = true;
    if (mounted) {
      setState(() {});
    }
  }

  void _stopAutoScroll({bool settle = false}) {
    _autoTimer?.cancel();
    _autoTimer = null;
    final bool wasRunning = _autoRunning;
    _autoRunning = false;
    _pointerSettlePending = false;
    if (settle && wasRunning && mounted) {
      _settleToNearestPage(vertical: _lastMode == ReadingMode.vertical);
    }
    if (mounted && wasRunning) {
      setState(() {});
    }
  }

  /// يعيد الصفحة الحالية إلى أقرب صفحة كاملة بعد إيقاف التمرير التلقائي حتى
  /// لا تبقى الصفحة مقسومة بين صفحتين عند التوقف.
  void _settleToNearestPage({required bool vertical}) {
    if (vertical) {
      final ScrollController? controller = _verticalController;
      final QuranVerticalPageLayout? layout = _verticalLayout;
      if (controller == null ||
          !controller.hasClients ||
          layout == null ||
          !controller.position.hasPixels) {
        return;
      }
      final double current = controller.position.pixels;
      final double target = layout.settleOffsetFor(
        current,
        controller.position.maxScrollExtent,
      );
      if ((current - target).abs() > 0.01) {
        controller.animateTo(
          target,
          duration: const Duration(milliseconds: 160),
          curve: Curves.easeOutCubic,
        );
      }
      return;
    }
    final PageController? controller = _horizontalController;
    if (controller == null || !controller.hasClients) {
      return;
    }
    final double? current = controller.page;
    if (current == null || !current.isFinite) {
      return;
    }
    final int pageCount = _data?.pageCount ?? QuranIndex.pageCount;
    final int targetIndex = current.round().clamp(0, pageCount - 1);
    if ((current - targetIndex).abs() > 0.01) {
      controller.animateToPage(
        targetIndex,
        duration: const Duration(milliseconds: 160),
        curve: Curves.easeOutCubic,
      );
    }
  }

  void _handleToggleAutoScroll() {
    if (_autoRunning) {
      _stopAutoScroll(settle: true);
    } else {
      _startAutoScroll();
    }
  }

  /// لمس منطقة القراءة أثناء التمرير التلقائي يوقف المؤقّت فورًا؛ وإذا لم
  /// يتحول اللمس إلى سحب تُثبَّت الصفحة لاحقًا على حدود صفحة كاملة.
  void _handleReadingPointerDown(PointerDownEvent event) {
    if (!_autoRunning) {
      return;
    }
    _stopAutoScroll();
    _pointerSettlePending = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_pointerSettlePending) {
        return;
      }
      _pointerSettlePending = false;
      if (_autoRunning || _verticalUserDragging || _horizontalUserDragging) {
        return;
      }
      _settleToNearestPage(vertical: _lastMode == ReadingMode.vertical);
    });
  }

  bool _handleScrollNotification(
    ScrollNotification notification, {
    required bool vertical,
  }) {
    final Axis expectedAxis = vertical ? Axis.vertical : Axis.horizontal;
    if (notification.metrics.axis != expectedAxis) {
      // إشعارات التمرير الداخلي للصفحة الطويلة في الوضع الأفقي لا تخص تصفح
      // الصفحات، فلا تُدخل في تتبع إيماءة الصفحات.
      return false;
    }
    if (notification is ScrollStartNotification &&
        notification.dragDetails != null) {
      _pointerSettlePending = false;
      final int pageCount = _data?.pageCount ?? QuranIndex.pageCount;
      if (vertical) {
        _verticalUserDragging = true;
        final QuranVerticalPageLayout? layout = _verticalLayout;
        final int? basePage = layout == null
            ? null
            : layout.pageAtOffset(notification.metrics.pixels) - 1;
        _verticalGesture.begin(
          notification.metrics,
          pageCount,
          page: basePage,
        );
      } else {
        _horizontalUserDragging = true;
        _horizontalGesture.begin(notification.metrics, pageCount);
      }
      if (_autoRunning) {
        // سحب المستخدم لمنطقة القراءة يوقف التمرير التلقائي فورًا حتى لا
        // يتصارع المؤقّت مع سحب الإصبع.
        _stopAutoScroll();
      }
    } else if (notification is ScrollEndNotification) {
      if (vertical) {
        _verticalUserDragging = false;
      } else {
        _horizontalUserDragging = false;
      }
    }
    return false;
  }

  void _dismissHorizontalAutoScrollPanel() {
    _autoTimer?.cancel();
    _autoTimer = null;
    final bool wasRunning = _autoRunning;
    final bool wasVisible = _autoStarted;
    _autoRunning = false;
    _autoStarted = false;
    if (_lastMode == ReadingMode.horizontal) {
      final PageController? controller = _horizontalController;
      if (controller != null && controller.hasClients) {
        final int pageCount = _data?.pageCount ?? QuranIndex.pageCount;
        _suppressHorizontalSync = true;
        controller.jumpToPage((_page - 1).clamp(0, pageCount - 1));
        _suppressHorizontalSync = false;
      }
    }
    if (mounted && (wasRunning || wasVisible)) {
      setState(() {});
    }
  }

  void _autoTick() {
    if (!_autoRunning || !mounted) {
      return;
    }
    final AppState? state = _state;
    if (state == null) {
      _stopAutoScroll();
      return;
    }
    if (_lastMode == ReadingMode.vertical) {
      final ScrollController? controller = _verticalController;
      if (controller == null || !controller.hasClients) {
        _stopAutoScroll();
        return;
      }
      final double speed = state.verticalSpeed.toDouble();
      final double max = controller.position.maxScrollExtent;
      final double target = math.min(
        controller.position.pixels + speed * 1.2,
        max,
      );
      if (target <= controller.position.pixels + 0.001) {
        _stopAutoScroll();
        return;
      }
      controller.jumpTo(target);
      if (target >= max - 0.5) {
        _stopAutoScroll();
      }
      return;
    }

    final PageController? controller = _horizontalController;
    if (controller == null || !controller.hasClients) {
      _stopAutoScroll();
      return;
    }
    final double viewport = controller.position.viewportDimension;
    final int intervalMs = math.max(300, 3600 - state.horizontalSpeed * 280);
    final double delta = viewport * 40 / intervalMs;
    final double max = controller.position.maxScrollExtent;
    final double target = math.min(controller.position.pixels + delta, max);
    if (target <= controller.position.pixels + 0.001) {
      _stopAutoScroll();
      return;
    }
    controller.jumpTo(target);
    if (target >= max - 0.5) {
      _stopAutoScroll();
    }
  }

  Future<void> _openIndex() async {
    final QuranData? data = _data;
    if (data == null) {
      return;
    }
    if (_autoRunning) {
      _stopAutoScroll(settle: true);
    }
    final QuranPageSelection? selection = await showQuranIndexSheet(
      context,
      index: data.index,
      ayahMap: data.ayahMap,
      currentPage: _page,
    );
    if (selection != null && mounted) {
      _handleSelection(selection);
    }
  }

  Future<void> _openOptions() async {
    if (_autoRunning) {
      _stopAutoScroll(settle: true);
    }
    final QuranData? data = _data;
    final SurahInfo? surah = data == null
        ? null
        : _displaySurahForPage(data, _page);
    final bool isArabic = AppStrings.of(context).isArabic;
    final int? page = await showReadingOptionsSheet(
      context,
      currentSurah: surah?.number ?? 1,
      currentSurahName: surah == null
          ? null
          : (isArabic ? surah.nameAr : surah.nameEn),
    );
    if (page != null && mounted) {
      _goToPage(page);
    }
  }

  Future<void> _openFontSize(AppState state, bool isArabic) async {
    if (_autoRunning) {
      _stopAutoScroll(settle: true);
    }
    await showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      constraints: BoxConstraints(
        maxHeight: MediaQuery.sizeOf(context).height * 2 / 3,
      ),
      builder: (BuildContext sheetContext) {
        return StatefulBuilder(
          builder: (BuildContext context, StateSetter setSheetState) {
            final int value = state.fontSize;
            return SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    Row(
                      children: <Widget>[
                        const SizedBox(width: 48),
                        Expanded(
                          child: Text(
                            isArabic
                                ? 'حجم الخط: ${quranArabicDigits(value)}'
                                : 'Font size: $value',
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              fontSize: 17,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                        IconButton(
                          onPressed: () => Navigator.of(context).pop(),
                          tooltip: isArabic ? 'إغلاق' : 'Close',
                          icon: const Icon(Icons.close_rounded, size: 26),
                        ),
                      ],
                    ),
                    Row(
                      children: <Widget>[
                        IconButton(
                          tooltip: isArabic ? 'تصغير الخط' : 'Decrease font',
                          onPressed: value > 18
                              ? () {
                                  state.setFontSize(value - 1);
                                  setSheetState(() {});
                                }
                              : null,
                          icon: const Text('T', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w800)),
                        ),
                        Expanded(
                          child: Slider(
                            value: value.toDouble(),
                            min: 18,
                            max: 36,
                            divisions: 18,
                            label: '$value',
                            onChanged: (double v) {
                              state.setFontSize(v.round());
                              setSheetState(() {});
                            },
                          ),
                        ),
                        IconButton(
                          tooltip: isArabic ? 'تكبير الخط' : 'Increase font',
                          onPressed: value < 36
                              ? () {
                                  state.setFontSize(value + 1);
                                  setSheetState(() {});
                                }
                              : null,
                          icon: const Text('T', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800)),
                        ),
                      ],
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

  void _openAyahTafsir(AppState state, QuranData data, QuranAyah ayah) {
    if (_autoRunning) {
      _stopAutoScroll(settle: true);
    }
    final SurahInfo surah = data.index.surahByNumber(ayah.surahNumber);
    final bool isArabic = AppStrings.of(context).isArabic;
    showAyahTafsirSheet(
      context,
      ayah: ayah,
      surahName: isArabic ? surah.nameAr : surah.nameEn,
      isBookmarked: state.isBookmarked(ayah.page),
      onToggleBookmark: () => state.toggleBookmark(ayah.page),
    );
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
      padding: const EdgeInsets.all(4),
      constraints: const BoxConstraints(minWidth: 34, minHeight: 40),
    );
  }

  @override
  Widget build(BuildContext context) {
    final AppState state = AppScope.of(context);
    final AppStrings strings = AppStrings.of(context);
    final QuranData? data = _data;
    final bool ready = data != null && !_loading && _loadError == null;
    final bool reading = ready && !_showIndex;
    final bool isArabic = strings.isArabic;
    final SurahInfo? displaySurah = reading
        ? _displaySurahForPage(data, _page)
        : null;
    final String title = !ready
        ? strings.quran
        : reading
            ? (isArabic ? displaySurah!.nameAr : displaySurah!.nameEn)
            : strings.quranIndexTitle;
    final int? currentJuz = reading
        ? data.ayahMap
              .locate(data.ayahMap.startOfPage(_page.clamp(1, data.pageCount)))
              .juz
        : null;
    final bool vertical = state.readingMode == ReadingMode.vertical;
    final int speed = vertical ? state.verticalSpeed : state.horizontalSpeed;

    return Scaffold(
      appBar: AppBar(
        toolbarHeight: reading ? 48 : kToolbarHeight,
        titleSpacing: 0,
        leadingWidth: 40,
        backgroundColor: Colors.transparent,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        foregroundColor: AppColors.ivory,
        iconTheme: const IconThemeData(color: AppColors.ivory),
        actionsIconTheme: const IconThemeData(color: AppColors.ivory),
        titleTextStyle: const TextStyle(
          color: AppColors.ivory,
          fontSize: 16,
          fontWeight: FontWeight.w800,
        ),
        flexibleSpace: const _QuranHeaderBackground(),
        title: reading
            ? Row(
                children: <Widget>[
                  Flexible(
                    child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                    decoration: BoxDecoration(
                      color: AppColors.deepGreen.withAlpha(160),
                      borderRadius: BorderRadius.circular(99),
                      border: Border.all(color: AppColors.gold),
                    ),
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                      title,
                      key: const ValueKey<String>('quran-header-surah-pill'),
                      maxLines: 1,
                      softWrap: false,
                      style: const TextStyle(color: AppColors.ivory, fontSize: 13, fontWeight: FontWeight.w800),
                      ),
                    ),
                    ),
                  ),
                  const SizedBox(width: 6),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(
                      color: AppColors.deepGreen.withAlpha(160),
                      borderRadius: BorderRadius.circular(99),
                      border: Border.all(color: AppColors.gold),
                    ),
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 56),
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          isArabic ? 'ج ${quranArabicDigits(currentJuz!)}' : 'Juz $currentJuz',
                          key: const ValueKey<String>('quran-header-juz-pill'),
                          maxLines: 1,
                          softWrap: false,
                          style: const TextStyle(color: AppColors.gold, fontSize: 12, fontWeight: FontWeight.w800),
                        ),
                      ),
                    ),
                  ),
                ],
              )
            : Text(
                title,
                key: const ValueKey<String>('quran-header-title'),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
        actions: reading
            ? <Widget>[
                IconButton(
                  key: const ValueKey<String>('quran-font-size'),
                  tooltip: isArabic ? 'حجم الخط' : 'Font size',
                  onPressed: () => _openFontSize(state, isArabic),
                  visualDensity: VisualDensity.compact,
                  padding: const EdgeInsets.all(4),
                  constraints: const BoxConstraints(minWidth: 32, minHeight: 40),
                  icon: const SizedBox(
                    width: 26,
                    height: 24,
                    child: Stack(
                      children: <Widget>[
                        Positioned(
                          left: 0,
                          top: 0,
                          child: Text('T', style: TextStyle(color: AppColors.ivory, fontSize: 19, fontWeight: FontWeight.w800, height: 1)),
                        ),
                        Positioned(
                          right: 0,
                          bottom: 0,
                          child: Text('T', style: TextStyle(color: AppColors.gold, fontSize: 12, fontWeight: FontWeight.w800, height: 1)),
                        ),
                      ],
                    ),
                  ),
                ),
                _barAction(
                  icon: Icons.keyboard_double_arrow_down_rounded,
                  tooltip: strings.autoScroll,
                  color: _autoRunning ? AppColors.gold : null,
                  onPressed: _startAutoScroll,
                ),
                _barAction(
                  icon: state.isBookmarked(_page)
                      ? Icons.bookmark_rounded
                      : Icons.bookmark_border_rounded,
                  tooltip: state.isBookmarked(_page)
                      ? strings.removeBookmark
                      : strings.addBookmark,
                  color: state.isBookmarked(_page) ? AppColors.gold : null,
                  onPressed: _toggleBookmark,
                ),
                _barAction(
                  icon: Icons.format_list_bulleted_rounded,
                  tooltip: strings.quranIndexTitle,
                  onPressed: _openIndex,
                ),
                _barAction(
                  icon: Icons.tune_rounded,
                  tooltip: strings.readingToolsTitle,
                  onPressed: _openOptions,
                ),
                const SizedBox(width: 2),
              ]
            : const <Widget>[],
      ),
      body: Stack(
        children: <Widget>[
          Positioned.fill(child: _buildBody(state, strings)),
          if (_autoStarted && reading)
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
                  onToggle: _handleToggleAutoScroll,
                  onClose: _dismissHorizontalAutoScrollPanel,
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildBody(AppState state, AppStrings strings) {
    if (_loading) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            const CircularProgressIndicator(),
            const SizedBox(height: 12),
            Text(
              strings.isArabic
                  ? 'جارٍ تحميل بيانات المصحف…'
                  : 'Loading Quran data…',
              style: TextStyle(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
                fontSize: 13,
              ),
            ),
          ],
        ),
      );
    }
    final QuranData? data = _data;
    if (data == null || _loadError != null) {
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
                strings.isArabic
                    ? 'تعذر تحميل بيانات المصحف.'
                    : 'Could not load the Quran data.',
                textAlign: TextAlign.center,
                style: TextStyle(color: colors.onSurface, fontSize: 15),
              ),
              if (_loadError != null) ...<Widget>[
                const SizedBox(height: 8),
                Text(
                  '$_loadError',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: colors.onSurfaceVariant,
                    fontSize: 11.5,
                  ),
                ),
              ],
              const SizedBox(height: 14),
              FilledButton(
                onPressed: _loadData,
                child: Text(strings.retry),
              ),
            ],
          ),
        ),
      );
    }

    if (_showIndex) {
      return SafeArea(
        child: QuranIndexView(
          index: data.index,
          ayahMap: data.ayahMap,
          currentPage: _page,
          onSelected: _handleSelection,
        ),
      );
    }

    if (_lastMode == ReadingMode.horizontal) {
      return _buildHorizontal(state, data);
    }
    return _buildVertical(state, data);
  }

  void _scheduleVerticalLayoutRestore(
    QuranVerticalPageLayout layout,
    int anchorPage,
  ) {
    _verticalGesture.clear();
    // يُحسب موضع الصفحة وقياسها قبل تخطيط الإطار القادم حتى يشمل الامتداد
    // المقدَّر للقائمة ارتفاعات الصفحات المقيسة، فلا تُقصّ القفزة عند حدّه.
    double target = layout.startOfPage(anchorPage);
    final int? selectedSurah = _selectedSurahNumber;
    if (selectedSurah != null && _selectedSurahPage == anchorPage) {
      target += layout.offsetOfSurahStartInPage(anchorPage, selectedSurah);
    }
    layout.ensureMeasured(anchorPage);
    _verticalLayoutRestorePending = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!identical(_verticalLayout, layout)) {
        return;
      }
      if (!mounted || !_verticalLayoutRestorePending) {
        _verticalLayoutRestorePending = false;
        return;
      }
      _verticalLayoutRestorePending = false;
      final ScrollController? controller = _verticalController;
      if (controller == null || !controller.hasClients) {
        return;
      }
      final double clamped = target
          .clamp(
            controller.position.minScrollExtent,
            controller.position.maxScrollExtent,
          )
          .toDouble();
      _suppressVerticalSync = true;
      controller.jumpTo(clamped);
      _suppressVerticalSync = false;
    });
  }

  Widget _buildVertical(AppState state, QuranData data) {
    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        final TextStyle baseStyle = DefaultTextStyle.of(context).style;
        final TextScaler textScaler = MediaQuery.textScalerOf(context);
        final Locale? locale = Localizations.maybeLocaleOf(context);
        final TextHeightBehavior? textHeightBehavior =
            DefaultTextStyle.of(context).textHeightBehavior ??
            DefaultTextHeightBehavior.maybeOf(context);
        final bool boldText = MediaQuery.boldTextOf(context);
        final double? lineHeightScaleFactor =
            MediaQuery.maybeLineHeightScaleFactorOverrideOf(context);
        final double? letterSpacing =
            MediaQuery.maybeLetterSpacingOverrideOf(context);
        final double? wordSpacing =
            MediaQuery.maybeWordSpacingOverrideOf(context);
        final QuranVerticalPageLayout layout = quranVerticalPageLayoutFor(
          data: data,
          viewportWidth: constraints.maxWidth,
          viewportHeight: constraints.maxHeight,
          fontSize: state.fontSize.toDouble(),
          horizontalMargin: _pageHorizontalMargin,
          verticalMargin: _pageVerticalMargin,
          baseStyle: baseStyle,
          textScaler: textScaler,
          locale: locale,
          textHeightBehavior: textHeightBehavior,
          boldText: boldText,
          lineHeightScaleFactor: lineHeightScaleFactor,
          letterSpacing: letterSpacing,
          wordSpacing: wordSpacing,
        );
        final bool createController =
            _verticalController == null || _verticalNeedsRecreate;
        final QuranVerticalPageLayout? previousLayout = _verticalLayout;
        _verticalLayout = layout;
        if (createController) {
          _verticalLayoutRestorePending = false;
          _disposeVerticalControllerLater();
          _verticalController = _createVerticalController(_page, layout);
        } else if (!identical(previousLayout, layout)) {
          // تغيّر حجم الخط أو الأبعاد: نعيد تمركز الصفحة الحالية في التخطيط
          // الجديد بعد انتهاء الإطار حتى لا تتغير الصفحة المعروضة.
          _scheduleVerticalLayoutRestore(layout, _page);
        }
        final ScrollController controller = _verticalController!;
        return Listener(
          onPointerDown: _handleReadingPointerDown,
          child: NotificationListener<ScrollNotification>(
            onNotification: (ScrollNotification notification) =>
                _handleScrollNotification(notification, vertical: true),
            child: ListView.custom(
              key: const ValueKey<String>('quran-page-list-vertical'),
              controller: controller,
              physics: QuranVerticalPagingScrollPhysics(
                tracker: _verticalGesture,
                layout: layout,
                parent: ScrollConfiguration.of(
                  context,
                ).getScrollPhysics(context),
              ),
              scrollCacheExtent: const ScrollCacheExtent.pixels(0),
              itemExtentBuilder: (int index, dimensions) =>
                  index < data.pageCount ? layout.itemHeight(index + 1) : null,
              childrenDelegate: _QuranVerticalChildDelegate(
                layout: layout,
                childCount: data.pageCount,
                builder: (BuildContext context, int position) =>
                    _buildPageItem(state, data, position + 1),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildHorizontal(AppState state, QuranData data) {
    final PageController controller =
        _horizontalController ??= _createHorizontalController(_page);
    return Listener(
      onPointerDown: _handleReadingPointerDown,
      child: NotificationListener<ScrollNotification>(
        onNotification: (ScrollNotification notification) =>
            _handleScrollNotification(notification, vertical: false),
        child: PageView.builder(
          key: const ValueKey<String>('quran-page-view-horizontal'),
          controller: controller,
          scrollDirection: Axis.horizontal,
          pageSnapping: false,
          physics: QuranPagingScrollPhysics(
            tracker: _horizontalGesture,
            parent: ScrollConfiguration.of(context).getScrollPhysics(context),
          ),
          scrollCacheExtent: const ScrollCacheExtent.pixels(0),
          itemCount: data.pageCount,
          itemBuilder: (BuildContext context, int position) =>
              _buildPageItem(state, data, position + 1),
        ),
      ),
    );
  }

  Widget _buildPageItem(AppState state, QuranData data, int pageNumber) {
    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        final double pageWidth = math.min(
          math.max(
            0.0,
            constraints.maxWidth - _pageHorizontalMargin * 2,
          ),
          560.0,
        );
        final double pageHeight = math.max(
          60.0,
          constraints.maxHeight - _pageVerticalMargin * 2,
        );
        return Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: _pageHorizontalMargin,
            vertical: _pageVerticalMargin,
          ),
          child: Center(
            child: SizedBox(
              width: pageWidth,
              height: pageHeight,
              child: QuranPageSheet(
                key: ValueKey<String>('quran-page-$pageNumber'),
                data: data,
                page: pageNumber,
                surahOverride: _selectedSurahForPage(data, pageNumber),
                paletteIndex: state.quranPageColor,
                fontSize: state.fontSize.toDouble(),
                onAyahTap: (QuranAyah ayah) =>
                    _openAyahTafsir(state, data, ayah),
              ),
            ),
          ),
        );
      },
    );
  }
}

/// مندوب أبناء القائمة الرأسية الذي يوفّر امتدادًا دقيقًا للصفحات المقيسة
/// وتقديرًا أدنى للصفحات التي لم تُقَس بعد.
///
/// التقدير الافتراضي في [SliverChildBuilderDelegate] يعتمد على متوسط ارتفاع
/// العناصر المُنشأة فقط، وهذا يجعل نهاية التمرير غير دقيقة مع اختلاف ارتفاعات
/// الصفحات (خاصة الصفحات الطويلة) فيُقصّ الانتقال إلى الصفحات المتأخرة. هنا
/// تُستخدم ارتفاعات الصفحات المقيسة فعلًا، وتُقدَّر الصفحات غير المقيسة بأقل
/// ارتفاع ممكن (ارتفاع الشاشة) فلا تُقاس الصفحات الـ604 كلها عند أول فتح،
/// ويبقى الامتداد دقيقًا تمامًا عند الوصول إلى نهاية المصحف.
class _QuranVerticalChildDelegate extends SliverChildBuilderDelegate {
  _QuranVerticalChildDelegate({
    required this.layout,
    required int childCount,
    required NullableIndexedWidgetBuilder builder,
  }) : super(builder, childCount: childCount);

  final QuranVerticalPageLayout layout;

  @override
  double? estimateMaxScrollOffset(
    int firstIndex,
    int lastIndex,
    double leadingScrollOffset,
    double trailingScrollOffset,
  ) {
    return layout.estimatedTotalExtent;
  }
}

class _QuranHeaderBackground extends StatelessWidget {
  const _QuranHeaderBackground();

  @override
  Widget build(BuildContext context) {
    return Container(
      key: const ValueKey<String>('quran-header-background'),
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topRight,
          end: Alignment.bottomLeft,
          colors: <Color>[AppColors.deepGreen, AppColors.emerald],
        ),
      ),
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
    required this.onClose,
  });

  final int speed;
  final bool running;
  final VoidCallback onSlower;
  final VoidCallback onFaster;
  final VoidCallback onToggle;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    final AppStrings strings = AppStrings.of(context);
    final bool isArabic = strings.isArabic;
    final double width = math.min(MediaQuery.sizeOf(context).width - 24, 430);
    return Material(
      color: AppColors.deepGreen.withAlpha(235),
      elevation: 8,
      borderRadius: BorderRadius.circular(22),
      child: Container(
        key: const ValueKey<String>('quran-auto-scroll-panel'),
        width: width,
        padding: const EdgeInsets.fromLTRB(14, 10, 14, 12),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(22),
          border: Border.all(color: AppColors.gold.withAlpha(180)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Row(
              textDirection: TextDirection.ltr,
              children: <Widget>[
                IconButton(
                  onPressed: onClose,
                  tooltip: strings.close,
                  icon: const Icon(Icons.close_rounded, size: 24),
                  color: AppColors.ivory,
                ),
                const Spacer(),
                IconButton(
                  onPressed: speed > 1 ? onSlower : null,
                  tooltip: strings.speed,
                  icon: const Icon(Icons.keyboard_arrow_down_rounded, size: 30),
                  color: AppColors.gold,
                ),
                const SizedBox(width: 10),
                FilledButton(
                  onPressed: onToggle,
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.gold,
                    foregroundColor: AppColors.deepGreen,
                    shape: const CircleBorder(),
                    minimumSize: const Size(58, 58),
                    padding: EdgeInsets.zero,
                  ),
                  child: Icon(
                    running ? Icons.pause_rounded : Icons.play_arrow_rounded,
                    size: 34,
                  ),
                ),
                const SizedBox(width: 10),
                IconButton(
                  onPressed: speed < 10 ? onFaster : null,
                  tooltip: strings.speed,
                  icon: const Icon(Icons.keyboard_arrow_up_rounded, size: 30),
                  color: AppColors.gold,
                ),
                const Spacer(),
                const SizedBox(width: 48),
              ],
            ),
            const SizedBox(height: 4),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              textDirection: TextDirection.ltr,
              children: <Widget>[
                IconButton(
                  onPressed: speed < 10 ? onFaster : null,
                  tooltip: strings.speed,
                  icon: const Icon(Icons.add_circle_outline_rounded, size: 28),
                  color: AppColors.gold,
                ),
                Flexible(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 8),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: AppColors.gold.withAlpha(160)),
                  ),
                  child: Text(
                    isArabic
                        ? 'سرعة القراءة (${quranArabicDigits(speed)})'
                        : 'Reading speed ($speed)',
                    key: const ValueKey<String>('quran-auto-scroll-speed'),
                    style: const TextStyle(
                      color: AppColors.gold,
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                    ),
                    ),
                  ),
                    ),
                ),
                IconButton(
                  onPressed: speed > 1 ? onSlower : null,
                  tooltip: strings.speed,
                  icon: const Icon(Icons.remove_circle_outline_rounded, size: 28),
                  color: AppColors.gold,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
