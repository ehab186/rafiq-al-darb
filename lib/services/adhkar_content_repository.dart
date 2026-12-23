import 'dart:convert';

import 'package:flutter/services.dart';

import '../models/adhkar_content_models.dart';
import '../models/adhkar_models.dart';

class AdhkarContentRepository {
  const AdhkarContentRepository({AssetBundle? bundle}) : _bundle = bundle;

  final AssetBundle? _bundle;

  static const Map<AdhkarSectionId, _AdhkarAsset> _assets =
      <AdhkarSectionId, _AdhkarAsset>{
    AdhkarSectionId.morning:
        _AdhkarAsset('assets/adhkar/morning_adhkar.json', 'morning'),
    AdhkarSectionId.evening:
        _AdhkarAsset('assets/adhkar/evening_adhkar.json', 'evening'),
    AdhkarSectionId.sleep:
        _AdhkarAsset('assets/adhkar/sleep_adhkar.json', 'sleep'),
    AdhkarSectionId.waking:
        _AdhkarAsset('assets/adhkar/waking_adhkar.json', 'waking'),
    AdhkarSectionId.afterPrayer:
        _AdhkarAsset('assets/adhkar/after_prayer_adhkar.json', 'after_prayer'),
    AdhkarSectionId.selected:
        _AdhkarAsset('assets/adhkar/selected_adhkar.json', 'selected'),
  };

  Future<AdhkarSectionContent> loadSection(AdhkarSectionId section) async {
    final _AdhkarAsset? asset = _assets[section];
    if (asset == null) {
      throw FormatException('لا يوجد ملف محتوى للباب ${section.name}.');
    }

    final String raw;
    try {
      raw = await (_bundle ?? rootBundle).loadString(asset.path);
    } on Object catch (error) {
      throw FormatException('تعذر تحميل ملف الأذكار ${asset.path}: $error');
    }

    final Object? decoded;
    try {
      decoded = jsonDecode(raw);
    } on FormatException catch (error) {
      throw FormatException('ملف الأذكار ${asset.path} ليس JSON صالحًا: $error');
    }

    final AdhkarSectionContent content = AdhkarSectionContent.fromJson(decoded);
    if (content.sectionId != asset.sectionId) {
      throw FormatException(
        'معرّف الباب في ${asset.path} هو ${content.sectionId}، '
        'والمتوقع ${asset.sectionId}.',
      );
    }
    final int expectedCount = AdhkarCatalog.definitionFor(section).declaredItemCount;
    if (content.items.length != expectedCount) {
      throw FormatException(
        'عدد الأذكار في ${asset.path} هو ${content.items.length}، '
        'والمتوقع $expectedCount.',
      );
    }
    final Set<String> ids = <String>{};
    for (final AdhkarContentItem item in content.items) {
      if (!ids.add(item.id)) {
        throw FormatException(
          'المعرّف ${item.id} مكرر في ملف الأذكار ${asset.path}.',
        );
      }
    }
    return content;
  }
}

class _AdhkarAsset {
  const _AdhkarAsset(this.path, this.sectionId);

  final String path;
  final String sectionId;
}
