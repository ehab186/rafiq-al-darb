import 'package:material_ui/material_ui.dart';

import '../l10n/app_strings.dart';

/// نافذة معلومات بسيطة بعنوان ونص وزر «حسنًا».
void showInfoDialog(BuildContext context, String title, String body) {
  showDialog<void>(
    context: context,
    builder: (BuildContext dialogContext) {
      final AppStrings strings = AppStrings.of(dialogContext);
      return AlertDialog(
        title: Row(
          children: <Widget>[
            Expanded(child: Text(title)),
            IconButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              tooltip: strings.close,
              icon: const Icon(Icons.close_rounded, size: 26),
            ),
          ],
        ),
        content: SingleChildScrollView(
          child: Text(
            body,
            style: TextStyle(
              color: Theme.of(dialogContext).colorScheme.onSurfaceVariant,
              fontSize: 13.5,
              height: 1.7,
            ),
          ),
        ),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: Text(strings.ok),
          ),
        ],
      );
    },
  );
}
