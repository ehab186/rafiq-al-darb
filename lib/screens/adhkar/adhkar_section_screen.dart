import 'dart:async';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../l10n/app_strings.dart';
import '../../models/adhkar_content_models.dart';
import '../../models/adhkar_models.dart';
import '../../services/adhkar_content_repository.dart';
import '../../services/adhkar_progress_service.dart';
import '../../services/adhkar_share_service.dart';
import '../../theme/app_colors.dart';

class AdhkarSectionScreen extends StatefulWidget {
  const AdhkarSectionScreen({
    required this.sectionId,
    required this.controller,
    super.key,
  });

  final AdhkarSectionId sectionId;
  final AdhkarProgressController controller;

  @override
  State<AdhkarSectionScreen> createState() => _AdhkarSectionScreenState();
}

class _AdhkarSectionScreenState extends State<AdhkarSectionScreen> {
  final ScrollController _scrollController = ScrollController();
  final AdhkarShareService _shareService = const AdhkarShareService();
  final AdhkarContentRepository _contentRepository =
      const AdhkarContentRepository();
  Timer? _savePositionTimer;
  late final Future<AdhkarSectionContent> _contentFuture;
  late final double _savedScrollOffset;
  double _lastObservedScrollOffset = 0;
  bool _scrollPositionRestoreScheduled = false;
  bool _scrollPositionRestored = false;

  late AdhkarPrayerSession _selectedSession;
  bool _fullscreen = false;

  AdhkarSectionDefinition get _section =>
      AdhkarCatalog.definitionFor(widget.sectionId);

  bool get _hasSessions => _section.hasPrayerSessions;

  @override
  void initState() {
    super.initState();
    _contentFuture = _contentRepository.loadSection(widget.sectionId);
    final bool hasSavedPosition =
        widget.controller.lastSection == widget.sectionId;
    _savedScrollOffset = hasSavedPosition
        ? widget.controller.lastScrollOffset
        : 0;
    _lastObservedScrollOffset = _savedScrollOffset;
    _selectedSession = widget.controller.lastSection == widget.sectionId
        ? (widget.controller.lastSession ?? AdhkarPrayerSession.fajr)
        : AdhkarPrayerSession.fajr;
    _scrollController.addListener(_onScroll);
    unawaited(widget.controller.ensureCurrentDay());
    widget.controller.setLastPosition(
      section: widget.sectionId,
      item: 0,
      scrollOffset: _savedScrollOffset,
      session: _hasSessions ? _selectedSession : null,
    );
  }

  @override
  void dispose() {
    _savePositionTimer?.cancel();
    _saveCurrentPosition();
    if (_fullscreen) {
      SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    }
    _scrollController.removeListener(_onScroll);
    _scrollController.dispose();
    super.dispose();
  }

  void _recordCurrentScrollOffset() {
    if (_scrollController.hasClients) {
      _lastObservedScrollOffset = _scrollController.offset;
    }
  }

  void _saveCurrentPosition() {
    _recordCurrentScrollOffset();
    widget.controller.setLastPosition(
      section: widget.sectionId,
      item: 0,
      scrollOffset: _lastObservedScrollOffset,
      session: _hasSessions ? _selectedSession : null,
    );
  }

  void _onScroll() {
    _recordCurrentScrollOffset();
    _savePositionTimer?.cancel();
    _savePositionTimer = Timer(
      const Duration(milliseconds: 250),
      _saveCurrentPosition,
    );
  }

  void _onBack() {
    _savePositionTimer?.cancel();
    _saveCurrentPosition();
    Navigator.of(context).maybePop();
  }

  void _scheduleScrollPositionRestore() {
    if (_scrollPositionRestoreScheduled || _scrollPositionRestored) {
      return;
    }
    _scrollPositionRestoreScheduled = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _scrollPositionRestoreScheduled = false;
      if (!mounted || _scrollPositionRestored) {
        return;
      }
      if (!_scrollController.hasClients ||
          !_scrollController.position.hasContentDimensions) {
        _scheduleScrollPositionRestore();
        return;
      }
      _scrollPositionRestored = true;
      if (_savedScrollOffset > 0) {
        final double target = _savedScrollOffset.clamp(
          0.0,
          _scrollController.position.maxScrollExtent,
        );
        if (_scrollController.position.pixels != target) {
          _scrollController.jumpTo(target);
        }
        _lastObservedScrollOffset = target;
      }
    });
  }

  Future<void> _toggleFullscreen() async {
    final bool target = !_fullscreen;
    setState(() => _fullscreen = target);
    await SystemChrome.setEnabledSystemUIMode(
      target ? SystemUiMode.immersiveSticky : SystemUiMode.edgeToEdge,
    );
  }

  Future<void> _confirmReset(AppStrings strings) async {
    final bool? confirmed = await showDialog<bool>(
      context: context,
      builder: (BuildContext dialogContext) {
        return AlertDialog(
          title: Text(strings.adhkarResetTitle),
          content: Text(strings.adhkarResetBody),
          actions: <Widget>[
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: Text(strings.cancel),
            ),
            FilledButton(
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: Text(strings.adhkarResetConfirm),
            ),
          ],
        );
      },
    );
    if (confirmed == true) {
      widget.controller.resetSection(widget.sectionId);
    }
  }

  void _selectSession(AdhkarPrayerSession session) {
    if (session == _selectedSession) {
      return;
    }
    setState(() => _selectedSession = session);
    _recordCurrentScrollOffset();
    widget.controller.setLastPosition(
      section: widget.sectionId,
      item: 0,
      scrollOffset: _lastObservedScrollOffset,
      session: session,
    );
  }

  Future<void> _copyItem(
    BuildContext context,
    AppStrings strings,
    AdhkarContentItem item,
  ) async {
    await Clipboard.setData(ClipboardData(text: _itemText(item)));
    if (!context.mounted) {
      return;
    }
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(strings.adhkarCopied)),
    );
  }

  Future<void> _shareItem(
    BuildContext context,
    AppStrings strings,
    AdhkarContentItem item,
  ) async {
    final bool shared = await _shareService.shareText(_itemText(item));
    if (!context.mounted || shared) {
      return;
    }
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(strings.adhkarShareUnavailable)),
    );
  }

  /// نص الذكر المحدد فقط، بعنوانه ومتنه الأصلي.
  String _itemText(AdhkarContentItem item) => '${item.title}\n${item.text}';

  String _displayText(String value, bool showDiacritics) {
    if (showDiacritics) {
      return value;
    }
    return value.replaceAll(
      RegExp(r'[\u0610-\u061A\u064B-\u065F\u0670\u06D6-\u06ED]'),
      '',
    );
  }

  String _progressKey(AdhkarContentItem item) {
    return AdhkarProgressController.progressKey(
      section: widget.sectionId,
      itemId: item.id,
      session: _hasSessions ? _selectedSession : null,
    );
  }

  String _favoriteKey(AdhkarContentItem item) {
    return AdhkarProgressController.progressKey(
      section: widget.sectionId,
      itemId: item.id,
    );
  }

  bool _sectionComplete(List<AdhkarContentItem> items) {
    bool completeForSession(AdhkarPrayerSession? session) {
      return items.every((AdhkarContentItem item) {
        final String key = AdhkarProgressController.progressKey(
          section: widget.sectionId,
          itemId: item.id,
          session: session,
        );
        return widget.controller.progressFor(key) >= item.repeatCount;
      });
    }

    if (_hasSessions) {
      return AdhkarPrayerSession.values.every(completeForSession);
    }
    return completeForSession(null);
  }

  @override
  Widget build(BuildContext context) {
    final AppStrings strings = AppStrings.of(context);
    final TextDirection direction =
        strings.isArabic ? TextDirection.rtl : TextDirection.ltr;
    return Directionality(
      textDirection: direction,
      child: AnimatedBuilder(
        animation: widget.controller,
        builder: (BuildContext context, Widget? child) {
          return Scaffold(
            appBar: _fullscreen
                ? null
                : AppBar(
                    title: Text(strings.adhkarSectionName(widget.sectionId)),
                  ),
            body: CustomScrollView(
              controller: _scrollController,
              slivers: <Widget>[
                SliverPersistentHeader(
                  pinned: true,
                  delegate: _AdhkarToolsDelegate(
                    strings: strings,
                    fullscreen: _fullscreen,
                    showDiacritics: widget.controller.showDiacritics,
                    onBack: _onBack,
                    onFullscreen: _toggleFullscreen,
                    onDiacritics: () => widget.controller.setShowDiacritics(
                      !widget.controller.showDiacritics,
                    ),
                    onDecreaseFont: () => widget.controller.setFontSize(
                      widget.controller.fontSize - 1,
                    ),
                    onIncreaseFont: () => widget.controller.setFontSize(
                      widget.controller.fontSize + 1,
                    ),
                    onReset: () => _confirmReset(strings),
                  ),
                ),
                FutureBuilder<AdhkarSectionContent>(
                  future: _contentFuture,
                  builder: (
                    BuildContext context,
                    AsyncSnapshot<AdhkarSectionContent> snapshot,
                  ) {
                    if (snapshot.connectionState != ConnectionState.done) {
                      return SliverFillRemaining(
                        hasScrollBody: false,
                        child: Center(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: <Widget>[
                              const CircularProgressIndicator(),
                              const SizedBox(height: 12),
                              Text(strings.adhkarLoadingContent),
                            ],
                          ),
                        ),
                      );
                    }
                    if (snapshot.hasError || !snapshot.hasData) {
                      return SliverFillRemaining(
                        hasScrollBody: false,
                        child: Center(
                          child: Padding(
                            padding: const EdgeInsets.all(24),
                            child: Text(
                              strings.adhkarContentLoadError(
                                snapshot.error?.toString() ?? '',
                              ),
                              textAlign: TextAlign.center,
                              textDirection: strings.isArabic
                                  ? TextDirection.rtl
                                  : TextDirection.ltr,
                            ),
                          ),
                        ),
                      );
                    }

                    final AdhkarSectionContent content = snapshot.data!;
                    _scheduleScrollPositionRestore();
                    final List<AdhkarContentItem> items = content.items;
                    return SliverToBoxAdapter(
                      child: Column(
                        children: <Widget>[
                          _SectionIntro(
                            title: content.sectionTitle,
                            body: strings.adhkarItemsCount(items.length),
                            complete: _sectionComplete(items),
                          ),
                          if (_hasSessions)
                            _PrayerSessionPicker(
                              selected: _selectedSession,
                              strings: strings,
                              onSelected: _selectSession,
                            ),
                          Padding(
                            padding: const EdgeInsets.fromLTRB(16, 10, 16, 30),
                            child: Column(
                              children: <Widget>[
                                for (final AdhkarContentItem item in items)
                                  Padding(
                                    padding: const EdgeInsets.only(bottom: 12),
                                    child: _ContentDhikrCard(
                                      item: item,
                                      displayText: _displayText(
                                        item.text,
                                        widget.controller.showDiacritics,
                                      ),
                                      controller: widget.controller,
                                      progressKey: _progressKey(item),
                                      favoriteKey: _favoriteKey(item),
                                      strings: strings,
                                      onCopy: () => _copyItem(
                                        context,
                                        strings,
                                        item,
                                      ),
                                      onShare: () => _shareItem(
                                        context,
                                        strings,
                                        item,
                                      ),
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
              ],
            ),
          );
        },
      ),
    );
  }
}

class _AdhkarToolsDelegate extends SliverPersistentHeaderDelegate {
  const _AdhkarToolsDelegate({
    required this.strings,
    required this.fullscreen,
    required this.showDiacritics,
    required this.onBack,
    required this.onFullscreen,
    required this.onDiacritics,
    required this.onDecreaseFont,
    required this.onIncreaseFont,
    required this.onReset,
  });

  final AppStrings strings;
  final bool fullscreen;
  final bool showDiacritics;
  final VoidCallback onBack;
  final VoidCallback onFullscreen;
  final VoidCallback onDiacritics;
  final VoidCallback onDecreaseFont;
  final VoidCallback onIncreaseFont;
  final VoidCallback onReset;

  @override
  double get minExtent => 62;

  @override
  double get maxExtent => 62;

  @override
  Widget build(
    BuildContext context,
    double shrinkOffset,
    bool overlapsContent,
  ) {
    final ColorScheme colors = Theme.of(context).colorScheme;
    return Material(
      color: colors.surface,
      elevation: overlapsContent ? 2 : 0,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 8),
        child: Row(
          textDirection: strings.isArabic ? TextDirection.rtl : TextDirection.ltr,
          children: <Widget>[
            _ToolButton(
              icon: Icons.arrow_back_rounded,
              tooltip: strings.back,
              onPressed: onBack,
            ),
            _ToolButton(
              icon: fullscreen
                  ? Icons.fullscreen_exit_rounded
                  : Icons.fullscreen_rounded,
              tooltip: strings.adhkarFullscreen,
              onPressed: onFullscreen,
            ),
            _ToolButton(
              label: 'A/T',
              tooltip: strings.adhkarDiacritics,
              selected: showDiacritics,
              onPressed: onDiacritics,
            ),
            _ToolButton(
              icon: Icons.text_decrease_rounded,
              tooltip: strings.adhkarDecreaseFont,
              onPressed: onDecreaseFont,
            ),
            _ToolButton(
              icon: Icons.text_increase_rounded,
              tooltip: strings.adhkarIncreaseFont,
              onPressed: onIncreaseFont,
            ),
            const Spacer(),
            _ToolButton(
              icon: Icons.restart_alt_rounded,
              tooltip: strings.adhkarResetTitle,
              onPressed: onReset,
            ),
          ],
        ),
      ),
    );
  }

  @override
  bool shouldRebuild(covariant _AdhkarToolsDelegate oldDelegate) {
    return fullscreen != oldDelegate.fullscreen ||
        showDiacritics != oldDelegate.showDiacritics ||
        strings.isArabic != oldDelegate.strings.isArabic;
  }
}

class _ToolButton extends StatelessWidget {
  const _ToolButton({
    this.icon,
    this.label,
    required this.tooltip,
    required this.onPressed,
    this.selected = false,
  });

  final IconData? icon;
  final String? label;
  final String tooltip;
  final VoidCallback onPressed;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    final ColorScheme colors = Theme.of(context).colorScheme;
    return IconButton(
      onPressed: onPressed,
      tooltip: tooltip,
      constraints: const BoxConstraints(minWidth: 40, minHeight: 40),
      padding: const EdgeInsets.all(8),
      style: IconButton.styleFrom(
        backgroundColor: selected ? colors.primary.withAlpha(28) : null,
      ),
      icon: icon == null
          ? Text(
              label!,
              style: TextStyle(
                color: colors.primary,
                fontSize: 11,
                fontWeight: FontWeight.w800,
              ),
            )
          : Icon(icon, size: 21),
    );
  }
}

class _SectionIntro extends StatelessWidget {
  const _SectionIntro({
    required this.title,
    required this.body,
    required this.complete,
  });

  final String title;
  final String body;
  final bool complete;

  @override
  Widget build(BuildContext context) {
    final ColorScheme colors = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
      child: Container(
        padding: const EdgeInsets.fromLTRB(10, 10, 10, 10),
        decoration: BoxDecoration(
          color: colors.surfaceContainer,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: complete ? Colors.green : colors.outlineVariant,
          ),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: <Widget>[
            Icon(
              complete
                  ? Icons.check_circle_rounded
                  : Icons.menu_book_rounded,
              color: complete ? Colors.green : colors.primary,
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    title,
                    textDirection: TextDirection.rtl,
                    style: TextStyle(
                      color: colors.onSurface,
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    body,
                    style: TextStyle(
                      color: colors.onSurfaceVariant,
                      fontSize: 12.5,
                      height: 1.5,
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

class _DhikrToolButton extends StatelessWidget {
  const _DhikrToolButton({
    required this.icon,
    required this.tooltip,
    required this.onPressed,
    this.color,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback onPressed;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final ColorScheme colors = Theme.of(context).colorScheme;
    return IconButton(
      onPressed: onPressed,
      tooltip: tooltip,
      visualDensity: VisualDensity.compact,
      constraints: const BoxConstraints(minWidth: 36, minHeight: 36),
      padding: const EdgeInsets.all(6),
      icon: Icon(icon, size: 21, color: color ?? colors.onSurfaceVariant),
    );
  }
}

class _PrayerSessionPicker extends StatelessWidget {
  const _PrayerSessionPicker({
    required this.selected,
    required this.strings,
    required this.onSelected,
  });

  final AdhkarPrayerSession selected;
  final AppStrings strings;
  final ValueChanged<AdhkarPrayerSession> onSelected;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 58,
      child: ListView.separated(
        padding: const EdgeInsets.fromLTRB(16, 10, 16, 4),
        scrollDirection: Axis.horizontal,
        itemCount: AdhkarPrayerSession.values.length,
        separatorBuilder: (BuildContext context, int index) =>
            const SizedBox(width: 6),
        itemBuilder: (BuildContext context, int index) {
          final AdhkarPrayerSession session = AdhkarPrayerSession.values[index];
          return ChoiceChip(
            selected: session == selected,
            label: Text(strings.adhkarPrayerSessionName(session)),
            onSelected: (_) => onSelected(session),
          );
        },
      ),
    );
  }
}

class _ContentDhikrCard extends StatelessWidget {
  const _ContentDhikrCard({
    required this.item,
    required this.controller,
    required this.progressKey,
    required this.favoriteKey,
    required this.strings,
    required this.displayText,
    required this.onCopy,
    required this.onShare,
  });

  final AdhkarContentItem item;
  final AdhkarProgressController controller;
  final String progressKey;
  final String favoriteKey;
  final AppStrings strings;
  final String displayText;
  final VoidCallback onCopy;
  final VoidCallback onShare;

  @override
  Widget build(BuildContext context) {
    final ColorScheme colors = Theme.of(context).colorScheme;
    final int progress = controller.progressFor(progressKey);
    final int remaining =
        (item.repeatCount - progress).clamp(0, item.repeatCount).toInt();
    final bool complete = progress >= item.repeatCount;
    final bool isFavorite = controller.isFavorite(favoriteKey);

    return Container(
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 16),
      decoration: BoxDecoration(
        color: colors.surfaceContainer,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: complete ? Colors.green : colors.outlineVariant,
          width: complete ? 1.8 : 1,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Row(
            children: <Widget>[
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
                decoration: BoxDecoration(
                  color: colors.primary.withAlpha(25),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  '${item.order}',
                  style: TextStyle(
                    color: colors.primary,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  item.title,
                  textDirection: TextDirection.rtl,
                  style: TextStyle(
                    color: colors.onSurface,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              const SizedBox(width: 4),
              // أدوات هذا الذكر تحديدًا، وترتيبها من اليسار إلى اليمين:
              // النجمة ثم النسخ ثم المشاركة.
              Row(
                mainAxisSize: MainAxisSize.min,
                textDirection: TextDirection.ltr,
                children: <Widget>[
                  _DhikrToolButton(
                    icon: isFavorite
                        ? Icons.star_rounded
                        : Icons.star_border_rounded,
                    color: isFavorite ? AppColors.gold : colors.primary,
                    tooltip: strings.adhkarFavorite,
                    onPressed: () => controller.toggleFavorite(favoriteKey),
                  ),
                  _DhikrToolButton(
                    icon: Icons.copy_rounded,
                    tooltip: strings.adhkarCopy,
                    onPressed: onCopy,
                  ),
                  _DhikrToolButton(
                    icon: Icons.share_rounded,
                    tooltip: strings.adhkarShare,
                    onPressed: onShare,
                  ),
                ],
              ),
            ],
          ),
          const Divider(height: 18),
          Text(
            displayText,
            textDirection: TextDirection.rtl,
            textAlign: TextAlign.center,
            style: TextStyle(
              color: colors.onSurface,
              fontSize: controller.fontSize.toDouble(),
              height: 1.9,
              fontWeight: FontWeight.w600,
            ),
          ),
          if (item.steps.isNotEmpty) ...<Widget>[
            const SizedBox(height: 10),
            for (int index = 0; index < item.steps.length; index++)
              Padding(
                padding: const EdgeInsets.only(top: 5),
                child: Text(
                  '${index + 1}. ${item.steps[index]}',
                  textDirection: TextDirection.rtl,
                  style: TextStyle(
                    color: colors.onSurfaceVariant,
                    fontSize: 13,
                    height: 1.5,
                  ),
                ),
              ),
          ],
          if (_referenceText(item).isNotEmpty) ...<Widget>[
            const SizedBox(height: 10),
            Text(
              _referenceText(item),
              textDirection: TextDirection.rtl,
              style: TextStyle(
                color: colors.onSurfaceVariant,
                fontSize: 12,
                height: 1.5,
              ),
            ),
          ],
          if (item.notes?.trim().isNotEmpty ?? false) ...<Widget>[
            const SizedBox(height: 8),
            Text(
              item.notes!,
              textDirection: TextDirection.rtl,
              style: TextStyle(
                color: colors.onSurfaceVariant,
                fontSize: 12,
                height: 1.5,
              ),
            ),
          ],
          const SizedBox(height: 10),
          _TasbihButton(
            complete: complete,
            remaining: remaining,
            strings: strings,
            onPressed: () => controller.increment(
              key: progressKey,
              target: item.repeatCount,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            strings.adhkarCounter(progress, item.repeatCount),
            textAlign: TextAlign.center,
            style: TextStyle(
              color: colors.onSurfaceVariant,
              fontSize: 12,
            ),
          ),
        ],
      ),
    );
  }

  String _referenceText(AdhkarContentItem item) {
    final AdhkarContentReference reference = item.reference;
    final List<String> parts = <String>[];
    final String? collection = reference.stringValue('collection');
    final String? hadithNumber = reference.stringValue('hadith_number');
    final String? narrator = reference.stringValue('narrator');
    final String? surah = reference.stringValue('surah');
    final int? ayahStart = reference.intValue('ayah_start');
    final int? ayahEnd = reference.intValue('ayah_end');
    if (collection != null) {
      parts.add(collection);
    }
    if (hadithNumber != null) {
      parts.add('رقم $hadithNumber');
    }
    if (narrator != null) {
      parts.add('عن $narrator');
    }
    if (surah != null) {
      parts.add(
        ayahStart == null
            ? surah
            : ayahEnd == null || ayahEnd == ayahStart
                ? '$surah، الآية $ayahStart'
                : '$surah، الآيات $ayahStart–$ayahEnd',
      );
    }
    if (item.grading != null && item.grading!.trim().isNotEmpty) {
      final String authority = item.gradingAuthority?.trim() ?? '';
      parts.add(
        authority.isEmpty
            ? item.grading!.trim()
            : '${item.grading!.trim()} ($authority)',
      );
    }
    if (item.sourceUrl?.trim().isNotEmpty ?? false) {
      parts.add(item.sourceUrl!.trim());
    }
    return parts.join(' • ');
  }
}

/// زر التسبيح المجسّم بحالتي العد والاكتمال.
class _TasbihButton extends StatelessWidget {
  const _TasbihButton({
    required this.complete,
    required this.remaining,
    required this.strings,
    required this.onPressed,
  });

  static const Color _successGreen = Colors.green;

  final bool complete;
  final int remaining;
  final AppStrings strings;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme colors = theme.colorScheme;
    final bool dark = theme.brightness == Brightness.dark;
    final Color pageColor = theme.scaffoldBackgroundColor;
    final Color labelColor = dark ? Colors.white : colors.onSurface;
    final String count =
        strings.isArabic ? _arabicDigits(remaining) : '$remaining';
    final String label = complete
        ? strings.adhkarDhikrCompletedBlessed
        : strings.adhkarTapToCountWithRemaining(count);

    return Semantics(
      button: true,
      enabled: !complete,
      label: label,
      child: Container(
        decoration: BoxDecoration(
          color: pageColor,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: _successGreen, width: 2),
          boxShadow: <BoxShadow>[
            BoxShadow(
              color: _successGreen.withAlpha(dark ? 70 : 45),
              blurRadius: 12,
              offset: const Offset(0, 5),
            ),
            BoxShadow(
              color: Colors.black.withAlpha(dark ? 80 : 25),
              blurRadius: 4,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Material(
          color: Colors.transparent,
          borderRadius: BorderRadius.circular(14),
          child: InkWell(
            onTap: complete ? null : onPressed,
            borderRadius: BorderRadius.circular(14),
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: 14,
                vertical: 14,
              ),
              child: Row(
                children: <Widget>[
                  _leadingIcon(pageColor),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      label,
                      textDirection: Directionality.of(context),
                      style: TextStyle(
                        color: complete ? _successGreen : labelColor,
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                        height: 1.4,
                      ),
                    ),
                  ),
                  if (complete) ...<Widget>[
                    const SizedBox(width: 8),
                    const Icon(
                      Icons.check_circle_rounded,
                      color: _successGreen,
                      size: 22,
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _leadingIcon(Color pageColor) {
    if (complete) {
      return Container(
        width: 28,
        height: 28,
        decoration: const BoxDecoration(
          color: _successGreen,
          shape: BoxShape.circle,
        ),
        child: Icon(
          Icons.check_rounded,
          color: pageColor,
          size: 20,
        ),
      );
    }
    return const Icon(
      Icons.touch_app_rounded,
      color: AppColors.gold,
      size: 30,
    );
  }
}

/// تحويل الأرقام إلى الأرقام العربية الهندية (٠١٢٣٤٥٦٧٨٩).
String _arabicDigits(int value) {
  const List<String> digits = <String>[
    '٠',
    '١',
    '٢',
    '٣',
    '٤',
    '٥',
    '٦',
    '٧',
    '٨',
    '٩',
  ];
  final String text = value.abs().toString();
  final StringBuffer buffer = StringBuffer();
  if (value < 0) {
    buffer.write('-');
  }
  for (final String char in text.split('')) {
    buffer.write(digits[int.parse(char)]);
  }
  return buffer.toString();
}
