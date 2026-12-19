import 'package:material_ui/material_ui.dart';

import '../app.dart';
import '../l10n/app_strings.dart';
import '../services/location_service.dart';
import '../state/app_state.dart';

/// رسالة مناسبة لحالة تحديد الموقع.
String locationResultMessage(
  AppStrings strings,
  LocationResult result,
) {
  return switch (result.status) {
    LocationStatus.success => result.nameResolved
        ? strings.locationUpdated
        : strings.locationNameUnavailable,
    LocationStatus.serviceDisabled => strings.locationServiceDisabled,
    LocationStatus.permissionDenied => strings.locationPermissionDenied,
    LocationStatus.permissionDeniedForever =>
      strings.locationPermissionDeniedForever,
    LocationStatus.failed => strings.locationFailed,
  };
}

/// نافذة إدخال اسم المدينة والدولة يدويًا بعد تحديد الإحداثيات.
Future<void> showManualLocationDialog(BuildContext context) async {
  final AppState state = AppScope.of(context);
  final AppStrings strings = AppStrings.of(context);
  final TextEditingController cityController =
      TextEditingController(text: state.city ?? '');
  final TextEditingController countryController =
      TextEditingController(text: state.country ?? '');

  await showDialog<void>(
    context: context,
    builder: (BuildContext dialogContext) {
      return AlertDialog(
        title: Text(strings.manualLocationName),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              Text(
                strings.manualLocationHint,
                style: TextStyle(
                  color: Theme.of(dialogContext).colorScheme.onSurfaceVariant,
                  fontSize: 13,
                  height: 1.5,
                ),
              ),
              const SizedBox(height: 14),
              TextField(
                controller: cityController,
                textInputAction: TextInputAction.next,
                decoration: InputDecoration(
                  labelText: strings.cityLabel,
                  border: const OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: countryController,
                textInputAction: TextInputAction.done,
                decoration: InputDecoration(
                  labelText: strings.countryLabel,
                  border: const OutlineInputBorder(),
                ),
              ),
            ],
          ),
        ),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: Text(strings.cancel),
          ),
          FilledButton(
            onPressed: () {
              state.setManualLocationName(
                city: cityController.text,
                country: countryController.text,
              );
              Navigator.of(dialogContext).pop();
            },
            child: Text(strings.save),
          ),
        ],
      );
    },
  );

  cityController.dispose();
  countryController.dispose();
}

/// تحديث الموقع ثم إظهار رسالة النتيجة.
///
/// عند إغلاق خدمة GPS أو رفض الإذن نهائيًا يفتح النظام إعداداته، وبعد عودة
/// المستخدم إلى التطبيق يُعاد الفحص تلقائيًا عبر [AppState.didChangeAppLifecycleState].
/// في الشاشة الرئيسية (المسار الأول) لا تُفتح نافذة إدخال اسم المدينة يدويًا،
/// بينما تحتفظ الشاشات الأخرى (القبلة ومواقيت الصلاة) بفتحها تلقائيًا عند
/// تعذر معرفة اسم المدينة.
Future<void> runLocationRefresh(BuildContext context) async {
  final AppState state = AppScope.of(context);
  final AppStrings strings = AppStrings.of(context);
  final LocationResult result = await state.refreshLocation();
  if (!context.mounted) {
    return;
  }
  final String message = locationResultMessage(strings, result);
  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(content: Text(message)),
  );
  final bool isHomeRoute = ModalRoute.of(context)?.isFirst ?? false;
  if (!isHomeRoute &&
      result.status == LocationStatus.success &&
      !result.nameResolved) {
    await showManualLocationDialog(context);
  }
}
