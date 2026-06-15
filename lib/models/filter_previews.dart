// ============================================================================
//  models/filter_previews.dart
//  Pure data — thumbnail image paths for all filters, returned by C++ engine.
// ============================================================================

import 'filter_mode.dart';

class FilterPreviews {
  final String original;
  final String magic;
  final String gray;
  final String bw;
  final String sharpen;
  final String autoContrast;
  final String noShadow;

  const FilterPreviews({
    required this.original,
    required this.magic,
    required this.gray,
    required this.bw,
    required this.sharpen,
    required this.autoContrast,
    required this.noShadow,
  });

  factory FilterPreviews.fromJson(Map<String, dynamic> json) => FilterPreviews(
        original: json['original'] as String,
        magic: json['magic'] as String,
        gray: json['gray'] as String,
        bw: json['bw'] as String,
        sharpen: json['sharpen'] as String,
        autoContrast: json['autoContrast'] as String,
        noShadow: json['noShadow'] as String,
      );

  /// Convenient accessor used by the filter carousel
  String pathForFilter(FilterMode mode) {
    switch (mode) {
      case FilterMode.original:
        return original;
      case FilterMode.magic:
        return magic;
      case FilterMode.gray:
        return gray;
      case FilterMode.bw:
        return bw;
      case FilterMode.sharpen:
        return sharpen;
      case FilterMode.autoContrast:
        return autoContrast;
      case FilterMode.noShadow:
        return noShadow;
    }
  }
}
