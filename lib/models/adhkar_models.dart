/// أبواب قسم «أذكار المسلم» المعتمدة في الفهرس.
///
/// هذه البيانات تصف الهيكل فقط. لا تحتوي على نصوص أو مصادر شرعية.
enum AdhkarSectionId {
  morning,
  evening,
  sleep,
  waking,
  afterPrayer,
  selected,
}

extension AdhkarSectionIdStorage on AdhkarSectionId {
  String get storageKey => name;

  static AdhkarSectionId? fromStorageKey(String? value) {
    for (final AdhkarSectionId id in AdhkarSectionId.values) {
      if (id.storageKey == value) {
        return id;
      }
    }
    return null;
  }
}

enum AdhkarPrayerSession { fajr, dhuhr, asr, maghrib, isha }

extension AdhkarPrayerSessionStorage on AdhkarPrayerSession {
  String get storageKey => name;

  static AdhkarPrayerSession? fromStorageKey(String? value) {
    for (final AdhkarPrayerSession session in AdhkarPrayerSession.values) {
      if (session.storageKey == value) {
        return session;
      }
    }
    return null;
  }
}

class AdhkarSectionDefinition {
  const AdhkarSectionDefinition({
    required this.id,
    required this.declaredItemCount,
    this.hasPrayerSessions = false,
  });

  final AdhkarSectionId id;

  /// العدد المعتمد للباب، محفوظ كبيانات هيكلية فقط في مرحلة المعاينة.
  final int declaredItemCount;

  final bool hasPrayerSessions;
}

abstract final class AdhkarCatalog {
  static const List<AdhkarSectionDefinition> sections = <AdhkarSectionDefinition>[
    AdhkarSectionDefinition(
      id: AdhkarSectionId.morning,
      declaredItemCount: 14,
    ),
    AdhkarSectionDefinition(
      id: AdhkarSectionId.evening,
      declaredItemCount: 16,
    ),
    AdhkarSectionDefinition(
      id: AdhkarSectionId.sleep,
      declaredItemCount: 13,
    ),
    AdhkarSectionDefinition(
      id: AdhkarSectionId.waking,
      declaredItemCount: 4,
    ),
    AdhkarSectionDefinition(
      id: AdhkarSectionId.afterPrayer,
      declaredItemCount: 12,
      hasPrayerSessions: true,
    ),
    AdhkarSectionDefinition(
      id: AdhkarSectionId.selected,
      declaredItemCount: 17,
    ),
  ];

  static AdhkarSectionDefinition definitionFor(AdhkarSectionId id) {
    return sections.firstWhere(
      (AdhkarSectionDefinition section) => section.id == id,
    );
  }
}
