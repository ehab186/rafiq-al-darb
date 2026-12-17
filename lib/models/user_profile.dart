/// الأشكال الرمزية المدمجة لصورة المستخدم.
enum AvatarPreset { person, book, star }

/// بيانات الملف الشخصي المحفوظة محليًا.
class UserProfile {
  const UserProfile({
    required this.name,
    required this.preset,
    this.imageBase64,
  });

  static const String defaultName = 'مستخدم رفيق الدرب';

  static const UserProfile initial = UserProfile(
    name: defaultName,
    preset: AvatarPreset.person,
  );

  final String name;
  final AvatarPreset preset;

  /// صورة مختارة من المعرض بصيغة Base64، أو null عند استخدام شكل رمزي.
  final String? imageBase64;

  bool get hasImage => imageBase64 != null && imageBase64!.isNotEmpty;

  UserProfile copyWith({
    String? name,
    AvatarPreset? preset,
    String? imageBase64,
    bool clearImage = false,
  }) {
    return UserProfile(
      name: name ?? this.name,
      preset: preset ?? this.preset,
      imageBase64: clearImage ? null : (imageBase64 ?? this.imageBase64),
    );
  }

  static AvatarPreset presetFromName(String? value) {
    for (final AvatarPreset preset in AvatarPreset.values) {
      if (preset.name == value) {
        return preset;
      }
    }
    return AvatarPreset.person;
  }
}
