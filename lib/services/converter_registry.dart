// lib/services/converter_registry.dart
//
// To add a new converter (e.g. AudioConversionService):
//   1. Create lib/services/audio_conversion_service.dart extending BaseConverter.
//   2. Register it here: _converters.add(AudioConversionService());
//   No UI code needs to change.

import 'base_converter.dart';
import 'image_conversion_service.dart';
import 'document_conversion_service.dart';

class ConverterRegistry {
  ConverterRegistry._();
  static final ConverterRegistry instance = ConverterRegistry._();
  final Map<String, BaseConverter> _cache = {};
  final List<BaseConverter> _converters = [
    ImageConversionService(),
    DocumentConversionService(),
    // 👉 Add new converters here
  ];

  /// Returns the converter that handles [extension], or null if none.
  BaseConverter? finderFor(String extension) {
    final ext = extension.toLowerCase();

    if (_cache.containsKey(ext)) {
      return _cache[ext];
    }

    final matching = _converters.where((c) => c.canConvert(ext)).toList();

    if (matching.isEmpty) return null;

    matching.sort((a, b) => b.priority.compareTo(a.priority));

    final selected = matching.first;
    _cache[ext] = selected;

    return selected;
  }

  /// Returns output formats available for [extension].
  List<String> outputFormatsFor(String extension) {
    final converter = finderFor(extension);
    return converter?.outputFormatsFor(extension) ?? [];
  }

  /// True if at least one converter supports [extension].
  bool isSupported(String extension) => finderFor(extension) != null;

  List<BaseConverter> get all => List.unmodifiable(_converters);
}
