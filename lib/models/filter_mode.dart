// ============================================================================
//  models/filter_mode.dart
//  Pure data — enum of all supported scanner filters.
// ============================================================================

enum FilterMode {
  original,
  magic,
  gray,
  bw,
  sharpen,
  autoContrast,
  noShadow,
}

extension FilterModeX on FilterMode {
  /// Human-readable label shown in the filter carousel
  String get label {
    switch (this) {
      case FilterMode.original:
        return 'Original';
      case FilterMode.magic:
        return 'Magic';
      case FilterMode.gray:
        return 'Grayscale';
      case FilterMode.bw:
        return 'B & W';
      case FilterMode.sharpen:
        return 'Sharpen';
      case FilterMode.autoContrast:
        return 'Auto';
      case FilterMode.noShadow:
        return 'No Shadow';
    }
  }

  /// Name sent to the C++ engine via JNI
  String get engineName {
    switch (this) {
      case FilterMode.original:
        return 'original';
      case FilterMode.magic:
        return 'magic';
      case FilterMode.gray:
        return 'gray';
      case FilterMode.bw:
        return 'bw';
      case FilterMode.sharpen:
        return 'sharpen';
      case FilterMode.autoContrast:
        return 'autoContrast';
      case FilterMode.noShadow:
        return 'noShadow';
    }
  }
}
