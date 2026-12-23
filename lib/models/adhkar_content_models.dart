/// Parsed data models for the bundled adhkar JSON files.
///
/// The original JSON fields are retained so references with mixed or future
/// fields are not discarded while the UI reads the known values.
class AdhkarSectionContent {
  const AdhkarSectionContent({
    required this.schemaVersion,
    required this.sectionId,
    required this.sectionTitle,
    required this.contentStatus,
    required this.items,
    required this.rawFields,
  });

  final int schemaVersion;
  final String sectionId;
  final String sectionTitle;
  final String contentStatus;
  final List<AdhkarContentItem> items;
  final Map<String, Object?> rawFields;

  factory AdhkarSectionContent.fromJson(Object? value) {
    final Map<String, Object?> json = _jsonMap(value, r'$');
    final Object? rawItems = json['items'];
    if (rawItems is! List<Object?>) {
      throw const FormatException(r'$.items must be an array');
    }

    return AdhkarSectionContent(
      schemaVersion: _requiredInt(json, 'schema_version', r'$'),
      sectionId: _requiredString(json, 'section_id', r'$'),
      sectionTitle: _requiredString(json, 'section_title', r'$'),
      contentStatus: _requiredString(json, 'content_status', r'$'),
      items: List<AdhkarContentItem>.unmodifiable(<AdhkarContentItem>[
        for (int index = 0; index < rawItems.length; index++)
          AdhkarContentItem.fromJson(rawItems[index], r'$.items[' + '$index]'),
      ]),
      rawFields: Map<String, Object?>.unmodifiable(json),
    );
  }
}

class AdhkarContentItem {
  const AdhkarContentItem({
    required this.id,
    required this.title,
    required this.text,
    required this.repeatCount,
    required this.reference,
    required this.grading,
    required this.gradingAuthority,
    required this.sourceUrl,
    required this.notes,
    required this.steps,
    required this.order,
    required this.rawFields,
  });

  final String id;
  final String title;
  final String text;
  final int repeatCount;
  final AdhkarContentReference reference;
  final String? grading;
  final String? gradingAuthority;
  final String? sourceUrl;
  final String? notes;
  final List<String> steps;
  final int order;
  final Map<String, Object?> rawFields;

  factory AdhkarContentItem.fromJson(Object? value, String path) {
    final Map<String, Object?> json = _jsonMap(value, path);
    final Object? rawSteps = json['steps'];
    if (rawSteps != null && rawSteps is! List<Object?>) {
      throw FormatException('$path.steps must be an array of strings');
    }
    final List<Object?> stepValues = rawSteps as List<Object?>? ??
        const <Object?>[];
    final Object? rawReference = json['reference'];

    return AdhkarContentItem(
      id: _requiredString(json, 'id', path),
      title: _requiredString(json, 'title', path),
      text: _requiredString(json, 'text', path),
      repeatCount: _requiredInt(json, 'repeat_count', path),
      reference: AdhkarContentReference.fromJson(rawReference, '$path.reference'),
      grading: _optionalString(json, 'grading', path),
      gradingAuthority: _optionalString(json, 'grading_authority', path),
      sourceUrl: _optionalString(json, 'source_url', path),
      notes: _optionalString(json, 'notes', path),
      steps: List<String>.unmodifiable(<String>[
        for (int index = 0; index < stepValues.length; index++)
          _stepString(stepValues[index], '$path.steps[$index]'),
      ]),
      order: _requiredInt(json, 'order', path),
      rawFields: Map<String, Object?>.unmodifiable(json),
    );
  }
}

/// Flexible reference model. [rawFields] preserves every JSON key, including
/// Quran and hadith data that may coexist in the same reference object.
class AdhkarContentReference {
  const AdhkarContentReference(this.rawFields);

  final Map<String, Object?> rawFields;

  String? stringValue(String key) {
    final Object? value = rawFields[key];
    return value is String && value.trim().isNotEmpty ? value : null;
  }

  int? intValue(String key) {
    final Object? value = rawFields[key];
    return value is int ? value : null;
  }

  factory AdhkarContentReference.fromJson(Object? value, String path) {
    return AdhkarContentReference(
      Map<String, Object?>.unmodifiable(_jsonMap(value, path)),
    );
  }
}

Map<String, Object?> _jsonMap(Object? value, String path) {
  if (value is! Map) {
    throw FormatException('$path must be an object');
  }
  for (final Object? key in value.keys) {
    if (key is! String) {
      throw FormatException('$path contains a non-string key');
    }
  }
  return Map<String, Object?>.from(value);
}

String _requiredString(Map<String, Object?> json, String key, String path) {
  final Object? value = json[key];
  if (value is! String) {
    throw FormatException('$path.$key must be a string');
  }
  return value;
}

String? _optionalString(Map<String, Object?> json, String key, String path) {
  final Object? value = json[key];
  if (value == null) {
    return null;
  }
  if (value is! String) {
    throw FormatException('$path.$key must be a string or null');
  }
  return value;
}

int _requiredInt(Map<String, Object?> json, String key, String path) {
  final Object? value = json[key];
  if (value is! int) {
    throw FormatException('$path.$key must be an integer');
  }
  return value;
}

String _stepString(Object? value, String path) {
  if (value is! String) {
    throw FormatException('$path must be a string');
  }
  return value;
}
