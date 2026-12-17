import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../l10n/app_strings.dart';
import '../theme/app_colors.dart';

/// شعار التطبيق: دائرة خضراء بإطار ذهبي وكتاب مفتوح.
class AppLogo extends StatelessWidget {
  const AppLogo({this.size = 96, super.key});

  final double size;

  @override
  Widget build(BuildContext context) {
    final String label = AppStrings.of(context).logoLabel;
    final double inner = size * 0.851;
    final double diamond = size * 0.0676;
    final double dot = size * 0.034;
    return Semantics(
      image: true,
      label: label,
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: <Color>[AppColors.emerald, Color(0xFF0A392D)],
          ),
          border: Border.all(
            color: AppColors.gold,
            width: size * 0.0135,
          ),
          boxShadow: const <BoxShadow>[
            BoxShadow(
              color: Color(0x33102D26),
              blurRadius: 18,
              offset: Offset(0, 8),
            ),
          ],
        ),
        child: Stack(
          alignment: Alignment.center,
          children: <Widget>[
            Container(
              width: inner,
              height: inner,
              decoration: const BoxDecoration(
                shape: BoxShape.circle,
                border: Border.fromBorderSide(
                  BorderSide(color: Color(0x66D6AD65)),
                ),
              ),
            ),
            Icon(
              Icons.menu_book_rounded,
              size: size * 0.432,
              color: AppColors.cream,
            ),
            Positioned(
              top: size * 0.148,
              child: Transform.rotate(
                angle: math.pi / 4,
                child: Container(
                  width: diamond,
                  height: diamond,
                  decoration: const BoxDecoration(
                    color: AppColors.gold,
                    borderRadius: BorderRadius.all(Radius.circular(2)),
                  ),
                ),
              ),
            ),
            Positioned(
              bottom: size * 0.176,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  _LogoDot(size: dot),
                  SizedBox(width: size * 0.04),
                  _LogoDot(size: dot),
                  SizedBox(width: size * 0.04),
                  _LogoDot(size: dot),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _LogoDot extends StatelessWidget {
  const _LogoDot({required this.size, super.key});

  final double size;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: const BoxDecoration(
        shape: BoxShape.circle,
        color: AppColors.gold,
      ),
      child: SizedBox(width: size, height: size),
    );
  }
}

/// اسم التطبيق بالعربية والإنجليزية بجانب الشعار.
class AppBrandTitle extends StatelessWidget {
  const AppBrandTitle({this.logoSize = 36, super.key});

  final double logoSize;

  @override
  Widget build(BuildContext context) {
    final AppStrings strings = AppStrings.of(context);
    final ColorScheme colors = Theme.of(context).colorScheme;
    final bool isArabic = strings.isArabic;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        AppLogo(size: logoSize),
        const SizedBox(width: 10),
        Flexible(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              FittedBox(
                fit: BoxFit.scaleDown,
                alignment: AlignmentDirectional.centerStart,
                child: Text(
                  strings.appName,
                  maxLines: 1,
                  style: TextStyle(
                    color: colors.onSurface,
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    height: 1.2,
                  ),
                ),
              ),
              FittedBox(
                fit: BoxFit.scaleDown,
                alignment: AlignmentDirectional.centerStart,
                child: Text(
                  strings.secondaryName,
                  maxLines: 1,
                  style: TextStyle(
                    color: colors.primary,
                    fontSize: 10.5,
                    fontWeight: FontWeight.w600,
                    letterSpacing: isArabic ? 1.4 : 0,
                    height: 1.25,
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
