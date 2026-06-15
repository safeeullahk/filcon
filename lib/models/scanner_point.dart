// ============================================================================
//  models/scanner_point.dart
//  Pure data — a 2D point in image-pixel coordinates.
// ============================================================================

import 'package:flutter/rendering.dart';

class ScannerPoint {
  final double x;
  final double y;

  const ScannerPoint(this.x, this.y);

  factory ScannerPoint.fromJson(Map<String, dynamic> json) => ScannerPoint(
        (json['x'] as num).toDouble(),
        (json['y'] as num).toDouble(),
      );

  Map<String, dynamic> toJson() => {'x': x, 'y': y};

  /// Convert to Flutter Offset for painting / hit-testing
  Offset toOffset() => Offset(x, y);

  ScannerPoint copyWith({double? x, double? y}) => ScannerPoint(x ?? this.x, y ?? this.y);

  @override
  String toString() => 'ScannerPoint($x, $y)';
}
