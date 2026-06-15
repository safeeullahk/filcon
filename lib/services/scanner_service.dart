// ============================================================================
//  services/scanner_service.dart
//  Sole responsibility: talk to the C++ JNI engine via MethodChannel.
//  NO state, NO business logic, NO UI dependencies.
//  Every method maps 1-to-1 to a JNI function in scanner_engine.cpp.
// ============================================================================

import 'dart:convert';
import 'package:flutter/services.dart';

import '../models/edge_detection_result.dart';
import '../models/filter_mode.dart';
import '../models/filter_previews.dart';
import '../models/scanner_point.dart';

class ScannerService {
  ScannerService._();
  static final ScannerService instance = ScannerService._();

  static const _channel = MethodChannel('com.filcon.app/scanner');

  // ── detectEdges ────────────────────────────────────────────────────────────
  /// Runs document contour detection on [imagePath].
  /// Returns 4 corners (or full-image fallback) in image-pixel coords.
  Future<EdgeDetectionResult> detectEdges(String imagePath) async {
    final String raw = await _channel.invokeMethod('detectEdges', {
      'imagePath': imagePath,
    });
    return EdgeDetectionResult.fromJson(jsonDecode(raw));
  }

  // ── perspectiveWarp ────────────────────────────────────────────────────────
  /// Applies 4-point perspective warp using [corners] (TL, TR, BR, BL).
  /// Returns the file path of the warped (cropped) image.
  Future<String> perspectiveWarp({
    required String imagePath,
    required List<ScannerPoint> corners,
  }) async {
    return await _channel.invokeMethod('perspectiveWarp', {
      'imagePath': imagePath,
      'cornersJson': jsonEncode(corners.map((p) => p.toJson()).toList()),
    });
  }

  // ── removeShadow ───────────────────────────────────────────────────────────
  /// Removes shadow and normalises background lighting.
  /// Returns the output image file path.
  Future<String> removeShadow(String imagePath) async {
    return await _channel.invokeMethod('removeShadow', {
      'imagePath': imagePath,
    });
  }

  // ── magicColor ─────────────────────────────────────────────────────────────
  /// Applies CamScanner-style Magic Color enhancement.
  /// Returns the output image file path.
  Future<String> magicColor(String imagePath) async {
    return await _channel.invokeMethod('magicColor', {
      'imagePath': imagePath,
    });
  }

  // ── generateFilterPreviews ─────────────────────────────────────────────────
  /// Generates downscaled thumbnails for ALL filters in one call.
  /// Returns [FilterPreviews] whose fields are file paths Flutter can display.
  Future<FilterPreviews> generateFilterPreviews(String imagePath) async {
    final String raw = await _channel.invokeMethod('generateFilterPreviews', {
      'imagePath': imagePath,
    });
    return FilterPreviews.fromJson(jsonDecode(raw));
  }

  // ── applyFilter ────────────────────────────────────────────────────────────
  /// Applies [filter] at full resolution to [imagePath].
  /// Returns the output image file path.
  Future<String> applyFilter({
    required String imagePath,
    required FilterMode filter,
  }) async {
    return await _channel.invokeMethod('applyFilter', {
      'imagePath': imagePath,
      'filterName': filter.engineName,
    });
  }

  // ── renderStack ────────────────────────────────────────────────────────────
  /// Applies a custom sequence of operations defined by [stack].
  /// Returns the output image file path.
  ///
  /// Example stack:
  /// ```dart
  /// [
  ///   {'type': 'rotate',     'params': {'angle': 90}},
  ///   {'type': 'brightness', 'params': {'beta': 30}},
  ///   {'type': 'magic'},
  /// ]
  /// ```
  Future<String> renderStack({
    required String imagePath,
    required List<Map<String, dynamic>> stack,
  }) async {
    return await _channel.invokeMethod('renderStack', {
      'imagePath': imagePath,
      'stackJson': jsonEncode(stack),
    });
  }
}
