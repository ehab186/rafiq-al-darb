import 'dart:async';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../l10n/app_strings.dart';
import '../../models/adhkar_models.dart';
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
  Timer? _savePositionTimer;

  late AdhkarPrayerSession _selectedSession;
  bool _fullscreen = false;

  AdhkarSectionDefinition get _section =>
      AdhkarCatalog.definitionFor(widget.sectionId);

  bool get _hasSessions => _section.hasPrayerSessions;

  @override
  void initState() {
    super.initState();
    _selectedSession = widget.controller.lastSection == widget.sectionId
        ? (widget.controller.lastSession ?? AdhkarPrayerSession.fajr)
        : AdhkarPrayerSession.fajr;
    _scrollController.addListener(_onScroll);
    unawaited(widget.controller.ensureCurrentDay());
    widget.controller.setLastPosition(
      section: widget.sectionId,
      item: 0,
      scrollOffset: widget.controller.lastSection == widget.sectionId
          ? widget.controller.lastScrollOffset
          : 0,
      session: _hasSessions ? _selectedSession : null,
    );
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || widget.controller.lastSection != widget.sectionId) {
        return;
      }
      final double offset = widget.controller.lastScrollOffset;
      if (offset > 0 && _scrollController.hasClients) {
        _scrollController.jumpTo(
          offset.clamp(0, _scrollController.position.maxScrollExtent),
        );
      }
    });
  }

  @override
  void dispose() {
    _savePositionTimer?.cancel();
    if (_fullscreen) {
      SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    }
    _scrollController.removeListener(_onScroll);
    _scrollController.dispose();
    super.dispose();
  }

  void _onScroll() {
    _savePositionTimer?.cancel();
    _savePositionTimer = Timer(const Duration(milliseconds: 250), () {
      widget.controller.setLastPosition(
        section: widget.sectionId,
        item: 0,
        scrollOffset: _scrollController.hasClients ? _scrollController.offset : 0,
        session: _hasSessions ? _selectedSession : null,
      );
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
    widget.controller.setLastPosition(
      section: widget.sectionId,
      item: 0,
      scrollOffset: _scrollController.hasClients ? _scrollController.offset : 0,
      session: session,
    );
  }

  Future<void> _copyPreview(
    BuildContext context,
    AppStrings strings,
    _PreviewAdhkarItem item,
  ) async {
    await Clipboard.setData(ClipboardData(text: item.textAr));
    if (!context.mounted) {
      return;
    }
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(strings.adhkarCopied)),
    );
  }

  Future<void> _sharePreview(
    BuildContext context,
    AppStrings strings,
    _PreviewAdhkarItem item,
  ) async {
    final bool shared = await _shareService.shareText(item.textAr);
    if (!context.mounted || shared) {
      return;
    }
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(strings.adhkarShareUnavailable)),
    );
  }

  String _previewText(String value, bool showDiacritics) {
    if (showDiacritics) {
      return value;
    }
    return value.replaceAll(
      RegExp(r'[\u0610-\u061A\u064B-\u065F\u0670\u06D6-\u06ED]'),
      '',
    );
  }

  String _progressKey(_PreviewAdhkarItem item) {
    return AdhkarProgressController.progressKey(
      section: widget.sectionId,
      itemId: item.id,
      session: _hasSessions ? _selectedSession : null,
    );
  }

  String _favoriteKey(_PreviewAdhkarItem item) {
    return AdhkarProgressController.progressKey(
      section: widget.sectionId,
      itemId: item.id,
    );
  }

  bool _sectionPreviewComplete() {
    final _PreviewAdhkarItem item = _PreviewAdhkarItem.demo;
    if (_hasSessions) {
      return AdhkarPrayerSession.values.every(
        (AdhkarPrayerSession session) =>
            widget.controller.progressFor(
              AdhkarProgressController.progressKey(
                section: widget.sectionId,
                itemId: item.id,
                session: session,
              ),
            ) >=
            item.requiredCount,
      );
    }
    return widget.controller.progressFor(_progressKey(item)) >= item.requiredCount;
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
                    onBack: () => Navigator.of(context).maybePop(),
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
                SliverToBoxAdapter(
                  child: _SectionIntro(
                    title: strings.adhkarPreviewItemTitle,
                    body: strings.adhkarPreviewItemBody,
                    complete: _sectionPreviewComplete(),
                  ),
                ),
                if (_hasSessions)
                  SliverToBoxAdapter(
                    child: _PrayerSessionPicker(
                      selected: _selectedSession,
                      strings: strings,
                      onSelected: _selectSession,
                    ),
                  ),
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(16, 10, 16, 30),
                  sliver: SliverList(
                    delegate: SliverChildListDelegate(<Widget>[
                      _PreviewDhikrCard(
                        item: _PreviewAdhkarItem.demo,
                        controller: widget.controller,
                        progressKey: _progressKey(_PreviewAdhkarItem.demo),
                        favoriteKey: _favoriteKey(_PreviewAdhkarItem.demo),
                        strings: strings,
                        previewText: _previewText(
                          _PreviewAdhkarItem.demo.textAr,
                          widget.controller.showDiacritics,
                        ),
                        onCopy: () => _copyPreview(
                          context,
                          strings,
                          _PreviewAdhkarItem.demo,
                        ),
                        onShare: () => _sharePreview(
                          context,
                          strings,
                          _PreviewAdhkarItem.demo,
                        ),
                      ),
                    ]),
                  ),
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
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: colors.surfaceContainer,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: complete ? Colors.green : colors.outlineVariant,
          ),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Icon(
              complete
                  ? Icons.check_circle_rounded
                  : Icons.menu_book_rounded,
              color: complete ? Colors.green : colors.primary,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    title,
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

class _PreviewAdhkarItem {
  const _PreviewAdhkarItem({
    required this.id,
    required this.textAr,
    required this.requiredCount,
  });

  static const _PreviewAdhkarItem demo = _PreviewAdhkarItem(
    id: 'preview_item_1',
    textAr: 'نَصٌّ تَجْرِيبِيٌّ لِلْوَاجِهَةِ — بَانْتِظَارِ اعْتِمَادِ الْمُحْتَوَى.',
    requiredCount: 3,
  );

  final String id;
  final String textAr;
  final int requiredCount;
}

class _PreviewDhikrCard extends StatelessWidget {
  const _PreviewDhikrCard({
    required this.item,
    required this.controller,
    required this.progressKey,
    required this.favoriteKey,
    required this.strings,
    required this.previewText,
    required this.onCopy,
    required this.onShare,
  });

  final _PreviewAdhkarItem item;
  final AdhkarProgressController controller;
  final String progressKey;
  final String favoriteKey;
  final AppStrings strings;
  final String previewText;
  final VoidCallback onCopy;
  final VoidCallback onShare;

  @override
  Widget build(BuildContext context) {
    final ColorScheme colors = Theme.of(context).colorScheme;
    final int progress = controller.progressFor(progressKey);
    final int remaining = (item.requiredCount - progress).clamp(0, item.requiredCount);
    final bool complete = progress >= item.requiredCount;
    final Color stateColor = complete ? Colors.green : colors.primary;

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
                  '1',
                  style: TextStyle(
                    color: colors.primary,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  strings.adhkarPreviewItemTitle,
                  style: TextStyle(
                    color: colors.onSurface,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              IconButton(
                onPressed: () => controller.toggleFavorite(favoriteKey),
                tooltip: strings.adhkarFavorite,
                icon: Icon(
                  controller.isFavorite(favoriteKey)
                      ? Icons.favorite_rounded
                      : Icons.favorite_border_rounded,
                  color: controller.isFavorite(favoriteKey)
                      ? Colors.redAccent
                      : colors.primary,
                ),
              ),
            ],
          ),
          const Divider(height: 18),
          Text(
            previewText,
            textDirection: TextDirection.rtl,
            textAlign: TextAlign.center,
            style: TextStyle(
              color: colors.onSurface,
              fontSize: controller.fontSize.toDouble(),
              height: 1.9,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 10),
          Text(
            strings.adhkarNoVirtuePreview,
            textAlign: TextAlign.center,
            style: TextStyle(
              color: colors.onSurfaceVariant,
              fontSize: 12,
              height: 1.5,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            strings.adhkarSourcePending,
            textAlign: TextAlign.center,
            style: TextStyle(
              color: colors.onSurfaceVariant,
              fontSize: 11.5,
              height: 1.5,
            ),
          ),
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: <Widget>[
              IconButton(
                onPressed: onCopy,
                tooltip: strings.adhkarCopy,
                icon: const Icon(Icons.copy_rounded),
              ),
              IconButton(
                onPressed: onShare,
                tooltip: strings.adhkarShare,
                icon: const Icon(Icons.share_rounded),
              ),
            ],
          ),
          const SizedBox(height: 4),
          FilledButton.icon(
            onPressed: complete
                ? null
                : () => controller.increment(
                      key: progressKey,
                      target: item.requiredCount,
                    ),
            icon: Icon(
              complete
                  ? Icons.check_circle_rounded
                  : Icons.touch_app_rounded,
            ),
            label: Text(
              complete
                  ? strings.adhkarPreviewComplete
                  : strings.adhkarTapToCount,
            ),
            style: complete
                ? FilledButton.styleFrom(
                    backgroundColor: Colors.green,
                    foregroundColor: Colors.white,
                  )
                : null,
          ),
          const SizedBox(height: 8),
          Text(
            complete
                ? strings.adhkarPreviewComplete
                : strings.adhkarRemaining(remaining),
            textAlign: TextAlign.center,
            style: TextStyle(
              color: stateColor,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 5),
          Text(
            strings.adhkarCounter(progress, item.requiredCount),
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
}
