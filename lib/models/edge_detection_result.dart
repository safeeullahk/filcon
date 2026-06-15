// ============================================================================
//  models/edge_detection_result.dart
//  Pure data — result returned by the C++ detectEdges JNI call.
// ============================================================================

import 'scanner_point.dart';

class EdgeDetectionResult {
  /// Whether a document quad was confidently found (vs full-image fallback)
  final bool found;

  /// 4 corners in image-pixel coordinates: [topLeft, topRight, bottomRight, bottomLeft]
  final List<ScannerPoint> corners;

  final int imageWidth;
  final int imageHeight;

  const EdgeDetectionResult({
    required this.found,
    required this.corners,
    required this.imageWidth,
    required this.imageHeight,
  });

  factory EdgeDetectionResult.fromJson(Map<String, dynamic> json) => EdgeDetectionResult(
        found: json['found'] as bool,
        corners: (json['corners'] as List).map((c) => ScannerPoint.fromJson(c as Map<String, dynamic>)).toList(),
        imageWidth: json['imageWidth'] as int,
        imageHeight: json['imageHeight'] as int,
      );
}
