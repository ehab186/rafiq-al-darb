import 'package:material_ui/material_ui.dart';

import '../../l10n/app_strings.dart';
import '../../models/adhkar_models.dart';
import '../../services/adhkar_progress_service.dart';
import '../../theme/app_colors.dart';
import 'adhkar_section_screen.dart';

class AdhkarHomeScreen extends StatefulWidget {
  const AdhkarHomeScreen({super.key});

  @override
  State<AdhkarHomeScreen> createState() => _AdhkarHomeScreenState();
}

class _AdhkarHomeScreenState extends State<AdhkarHomeScreen> {
  late final AdhkarProgressController _controller;
  late final Future<void> _loadFuture;

  @override
  void initState() {
    super.initState();
    _controller = AdhkarProgressController();
    _loadFuture = _controller.load();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _openSection(AdhkarSectionId id) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (BuildContext context) => AdhkarSectionScreen(
          sectionId: id,
          controller: _controller,
        ),
      ),
    );
  }

  void _continueReading() {
    _openSection(_controller.lastSection ?? AdhkarCatalog.sections.first.id);
  }

  @override
  Widget build(BuildContext context) {
    final AppStrings strings = AppStrings.of(context);
    return FutureBuilder<void>(
      future: _loadFuture,
      builder: (BuildContext context, AsyncSnapshot<void> snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return Scaffold(
            appBar: AppBar(title: Text(strings.adhkarTitle)),
            body: const Center(child: CircularProgressIndicator()),
          );
        }
        return AnimatedBuilder(
          animation: _controller,
          builder: (BuildContext context, Widget? child) {
            return _buildLoaded(context, strings);
          },
        );
      },
    );
  }

  Widget _buildLoaded(BuildContext context, AppStrings strings) {
    final ColorScheme colors = Theme.of(context).colorScheme;
    final TextDirection direction =
        strings.isArabic ? TextDirection.rtl : TextDirection.ltr;

    return Directionality(
      textDirection: direction,
      child: Scaffold(
        appBar: AppBar(title: Text(strings.adhkarTitle)),
        body: ListView(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
          children: <Widget>[
            _PreviewNotice(
              title: strings.adhkarPreviewTitle,
              body: strings.adhkarPreviewBody,
            ),
            const SizedBox(height: 12),
            _ContinueCard(
              strings: strings,
              onPressed: _continueReading,
            ),
            const SizedBox(height: 22),
            Text(
              strings.adhkarDoorsTitle,
              style: TextStyle(
                color: colors.onSurface,
                fontSize: 18,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 10),
            for (final AdhkarSectionDefinition section
                in AdhkarCatalog.sections) ...<Widget>[
              _SectionCard(
                title: strings.adhkarSectionName(section.id),
                icon: _sectionIcon(section.id),
                textDirection: direction,
                onTap: () => _openSection(section.id),
              ),
              const SizedBox(height: 10),
            ],
          ],
        ),
      ),
    );
  }
}

IconData _sectionIcon(AdhkarSectionId id) {
  return switch (id) {
    AdhkarSectionId.morning => Icons.wb_sunny_rounded,
    AdhkarSectionId.evening => Icons.nightlight_round,
    AdhkarSectionId.sleep => Icons.bedtime_rounded,
    AdhkarSectionId.waking => Icons.wb_twilight_rounded,
    AdhkarSectionId.afterPrayer => Icons.mosque_rounded,
    AdhkarSectionId.selected => Icons.auto_awesome_rounded,
  };
}

class _PreviewNotice extends StatelessWidget {
  const _PreviewNotice({required this.title, required this.body});

  final String title;
  final String body;

  @override
  Widget build(BuildContext context) {
    final ColorScheme colors = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: colors.secondaryContainer,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: colors.outlineVariant),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Icon(Icons.info_outline_rounded, color: colors.secondary, size: 21),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  title,
                  style: TextStyle(
                    color: colors.onSecondaryContainer,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  body,
                  style: TextStyle(
                    color: colors.onSecondaryContainer,
                    height: 1.5,
                    fontSize: 12.5,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ContinueCard extends StatelessWidget {
  const _ContinueCard({required this.strings, required this.onPressed});

  final AppStrings strings;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final ColorScheme colors = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: colors.surfaceContainer,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: colors.outlineVariant),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Text(
            strings.adhkarContinueTitle,
            style: TextStyle(
              color: colors.onSurface,
              fontSize: 16,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 10),
          FilledButton.icon(
            onPressed: onPressed,
            icon: const Icon(Icons.play_arrow_rounded),
            label: Text(strings.adhkarContinueButton),
          ),
        ],
      ),
    );
  }
}

class _SectionCard extends StatelessWidget {
  const _SectionCard({
    required this.title,
    required this.icon,
    required this.textDirection,
    required this.onTap,
  });

  final String title;
  final IconData icon;
  final TextDirection textDirection;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.emerald,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          height: 68,
          padding: const EdgeInsets.symmetric(horizontal: 12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppColors.gold.withAlpha(120)),
          ),
          child: Row(
            textDirection: textDirection,
            children: <Widget>[
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: AppColors.gold.withAlpha(34),
                  borderRadius: BorderRadius.circular(11),
                  border: Border.all(color: AppColors.gold.withAlpha(150)),
                ),
                child: Icon(icon, color: AppColors.gold, size: 23),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  title,
                  textAlign: TextAlign.start,
                  style: const TextStyle(
                    color: AppColors.cream,
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              Icon(
                textDirection == TextDirection.rtl
                    ? Icons.chevron_left_rounded
                    : Icons.chevron_right_rounded,
                color: AppColors.cream,
                size: 25,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
