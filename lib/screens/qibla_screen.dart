import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../app.dart';
import '../l10n/app_strings.dart';
import '../state/app_state.dart';
import '../theme/app_colors.dart';
import '../widgets/location_controls.dart';

/// اتجاه القبلة بالدرجات من الشمال الحقيقي انطلاقًا من الإحداثيات المحفوظة.
double qiblaBearingDegrees({
  required double latitude,
  required double longitude,
}) {
  const double kaabaLat = 21.4225;
  const double kaabaLng = 39.8262;
  final double phi1 = latitude * math.pi / 180.0;
  final double phi2 = kaabaLat * math.pi / 180.0;
  final double deltaLng = (kaabaLng - longitude) * math.pi / 180.0;
  final double y = math.sin(deltaLng);
  final double x = math.cos(phi1) * math.tan(phi2) -
      math.sin(phi1) * math.cos(deltaLng);
  final double degrees = math.atan2(y, x) * 180.0 / math.pi;
  return (degrees + 360.0) % 360.0;
}

/// شاشة القبلة: تعرض الزاوية المحسوبة من الشمال الحقيقي دون بوصلة حية.
class QiblaScreen extends StatelessWidget {
  const QiblaScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final AppState state = AppScope.of(context);
    final AppStrings strings = AppStrings.of(context);
    final ColorScheme colors = Theme.of(context).colorScheme;
    final double? lat = state.latitude;
    final double? lng = state.longitude;

    if (lat == null || lng == null) {
      return Scaffold(
        appBar: AppBar(title: Text(strings.qiblaTitle)),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Icon(Icons.explore_rounded, size: 54, color: colors.primary),
                const SizedBox(height: 14),
                Text(
                  strings.qiblaNeedLocation,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: colors.onSurface,
                    fontSize: 15,
                    height: 1.6,
                  ),
                ),
                const SizedBox(height: 16),
                FilledButton.icon(
                  onPressed: state.locationBusy
                      ? null
                      : () => runLocationRefresh(context),
                  icon: const Icon(Icons.my_location_rounded, size: 18),
                  label: Text(strings.setLocation),
                ),
              ],
            ),
          ),
        ),
      );
    }

    final double bearing = qiblaBearingDegrees(latitude: lat, longitude: lng);
    final int rounded = bearing.round() % 360;

    return Scaffold(
      appBar: AppBar(title: Text(strings.qiblaTitle)),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(24, 24, 24, 32),
        children: <Widget>[
          Center(
            child: Container(
              width: 236,
              height: 236,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: colors.surfaceContainer,
                border: Border.all(color: AppColors.gold, width: 2.5),
              ),
              child: Stack(
                alignment: Alignment.center,
                children: <Widget>[
                  Container(
                    width: 204,
                    height: 204,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(color: colors.outlineVariant),
                    ),
                  ),
                  Positioned(
                    top: 8,
                    child: Text(
                      strings.qiblaNorth,
                      style: TextStyle(
                        color: colors.primary,
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  Transform.rotate(
                    angle: bearing * math.pi / 180.0,
                    child: const Icon(
                      Icons.navigation_rounded,
                      size: 116,
                      color: AppColors.gold,
                    ),
                  ),
                  Container(
                    width: 12,
                    height: 12,
                    decoration: const BoxDecoration(
                      shape: BoxShape.circle,
                      color: AppColors.emerald,
                      border: Border.fromBorderSide(
                        BorderSide(color: AppColors.gold, width: 2),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 22),
          Text(
            strings.qiblaBearing(rounded),
            textAlign: TextAlign.center,
            style: TextStyle(
              color: colors.onSurface,
              fontSize: 18,
              fontWeight: FontWeight.w800,
              height: 1.4,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            strings.qiblaCompassNote,
            textAlign: TextAlign.center,
            style: TextStyle(
              color: colors.onSurfaceVariant,
              fontSize: 12.5,
              height: 1.6,
            ),
          ),
          const SizedBox(height: 16),
          Text(
            '${lat.toStringAsFixed(4)}, ${lng.toStringAsFixed(4)}',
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
