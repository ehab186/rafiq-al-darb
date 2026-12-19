import 'dart:convert';
import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';

import '../l10n/app_strings.dart';
import '../models/user_profile.dart';
import '../theme/app_colors.dart';

/// أيقونة الشكل الرمزي المختار.
IconData avatarIconFor(AvatarPreset preset) {
  return switch (preset) {
    AvatarPreset.person => Icons.person_rounded,
    AvatarPreset.book => Icons.auto_stories_rounded,
    AvatarPreset.star => Icons.star_rounded,
  };
}

/// صورة المستخدم الدائرية: صورة من المعرض إن وُجدت، وإلا شكل رمزي.
class UserAvatar extends StatelessWidget {
  const UserAvatar({
    required this.profile,
    this.size = 56,
    this.highlighted = false,
    super.key,
  });

  final UserProfile profile;
  final double size;
  final bool highlighted;

  Uint8List? _decodeImage() {
    final String? raw = profile.imageBase64;
    if (raw == null || raw.isEmpty) {
      return null;
    }
    try {
      return base64Decode(raw);
    } catch (_) {
      return null;
    }
  }

  Widget _preset() {
    return DecoratedBox(
      decoration: const BoxDecoration(
        shape: BoxShape.circle,
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: <Color>[AppColors.emerald, AppColors.deepGreen],
        ),
      ),
      child: Center(
        child: Icon(
          avatarIconFor(profile.preset),
          size: size * 0.56,
          color: AppColors.cream,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final Uint8List? bytes = _decodeImage();
    final String semanticsLabel = profile.name.trim().isEmpty
        ? AppStrings.of(context).userNamePlaceholder
        : profile.name;
    final Widget inner;
    if (bytes != null) {
      inner = Image.memory(
        bytes,
        width: size,
        height: size,
        fit: BoxFit.cover,
        errorBuilder: (
          BuildContext context,
          Object error,
          StackTrace? stackTrace,
        ) =>
            _preset(),
      );
    } else {
      inner = _preset();
    }

    return Semantics(
      image: true,
      label: semanticsLabel,
      child: Container(
        width: size,
        height: size,
        padding: EdgeInsets.all(size * 0.04),
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: AppColors.deepGreen,
          border: Border.all(
            color: highlighted ? AppColors.gold : AppColors.gold.withAlpha(160),
            width: highlighted ? 2.5 : 1.5,
          ),
        ),
        child: ClipOval(child: inner),
      ),
    );
  }
}
