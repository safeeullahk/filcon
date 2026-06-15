// ============================================================================
//  viewmodels/scanner_viewmodel.dart
//
//  FIX 1 — imread fails on external storage paths (Android 10+ scoped storage)
//    Native JNI / C++ cannot access /storage/emulated/0/... paths even when
//    Dart can. _resolveToFilePath now always copies the image to the app's
//    internal cache directory (/data/user/0/<pkg>/cache/) which is ALWAYS
//    readable by native code in the same app, regardless of Android version.
//    Only paths already inside the app's own cache/docs dirs skip the copy.
//
//  FIX 2 — detectEdges returned 0 corners → exception crash
//    When imread fails (img.empty() in C++) the engine returns corners:[].
//    Instead of throwing and crashing the whole flow, we now compute safe
//    fallback corners (5% margin from image edges) using _imageSize which
//    is already decoded on the Flutter/Dart side — so the user can still
//    manually adjust the crop even if auto-detection failed.
// ============================================================================

import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../models/edge_detection_result.dart';
import '../models/filter_mode.dart';
import '../models/filter_previews.dart';
import '../models/scanner_point.dart';
import '../services/scanner_service.dart';

enum ScanStep { crop, filter, done }

class ScannerViewModel extends ChangeNotifier {
  ScannerViewModel({
    required this.rawImagePath,
    ScannerService? service,
  }) : _service = service ?? ScannerService.instance;

  final String rawImagePath;
  String _resolvedPath = '';

  String get sourceImagePath => _resolvedPath.isNotEmpty ? _resolvedPath : rawImagePath;

  final ScannerService _service;

  ScanStep _step = ScanStep.crop;
  bool _loading = false;
  String? _error;

  ScanStep get step => _step;
  bool get loading => _loading;
  String? get error => _error;

  EdgeDetectionResult? _edgeResult;
  List<ScannerPoint> _currentCorners = [];
  Size _imageSize = Size.zero;

  EdgeDetectionResult? get edgeResult => _edgeResult;
  List<ScannerPoint> get currentCorners => _currentCorners;
  Size get imageSize => _imageSize;
  String? _previewPath;
  String? get previewPath => _previewPath;

  String? _warpedPath;
  FilterPreviews? _filterPreviews;
  FilterMode _selectedFilter = FilterMode.magic;

  String? get warpedPath => _warpedPath;
  FilterPreviews? get filterPreviews => _filterPreviews;
  FilterMode get selectedFilter => _selectedFilter;

  String? _finalPath;
  String? get finalPath => _finalPath;

  // ─────────────────────────────────────────────────────────────────────────
  // INIT
  // ─────────────────────────────────────────────────────────────────────────
  Future<void> init() async {
    _setLoading(true);
    try {
      _resolvedPath = await _resolveToFilePath(rawImagePath);

      if (_resolvedPath.isEmpty) {
        throw Exception(
          'Could not copy image to app storage.\nSource: $rawImagePath',
        );
      }

      await _runEdgeDetection();
    } catch (e) {
      _error = e.toString();
      _setLoading(false);
    }
  }

  // ─────────────────────────────────────────────────────────────────────────
  // FIX 1: path resolution
  //
  // Strategy: always copy into the app cache unless already there.
  // /data/user/0/<pkg>/cache/ is always accessible to native JNI.
  // External storage (/storage/emulated/0/) is NOT accessible to native
  // code on Android 10+ even with READ_EXTERNAL_STORAGE permission.
  // ─────────────────────────────────────────────────────────────────────────
  Future<String> _resolveToFilePath(String rawPath) async {
    final cacheDir = (await getTemporaryDirectory()).path;
    final docsDir = (await getApplicationDocumentsDirectory()).path;

    // Already inside the app's own native-accessible directories → use as-is
    if (rawPath.startsWith(cacheDir) || rawPath.startsWith(docsDir)) {
      return rawPath;
    }

    // Everything else (external paths, content:// URIs) → read bytes → cache
    final Uint8List bytes = await _readToBytes(rawPath);

    if (bytes.isEmpty) {
      debugPrint('[ScannerVM] Warning: read 0 bytes from $rawPath');
      return '';
    }

    return _writeBytesToCache(bytes);
  }

  /// Reads raw bytes from any supported source:
  ///   • content:// URI  → platform channel → fallback dart:io
  ///   • file path       → dart:io
  Future<Uint8List> _readToBytes(String path) async {
    if (path.startsWith('content://')) {
      // Try platform channel first (requires utils channel in MainActivity)
      try {
        return await _readContentUri(path);
      } on MissingPluginException {
        debugPrint('[ScannerVM] Utils channel not found, falling back to dart:io');
      } catch (e) {
        debugPrint('[ScannerVM] readContentUri error: $e, falling back to dart:io');
      }
    }

    // dart:io — works for file:// paths and some content:// on Android
    try {
      return await File(path).readAsBytes();
    } catch (e) {
      debugPrint('[ScannerVM] dart:io readAsBytes failed: $e');
      return Uint8List(0);
    }
  }

  Future<String> _writeBytesToCache(Uint8List bytes) async {
    final cacheDir = await getTemporaryDirectory();
    final dest = p.join(
      cacheDir.path,
      'scan_${DateTime.now().millisecondsSinceEpoch}.jpg',
    );
    await File(dest).writeAsBytes(bytes, flush: true); // flush: true ensures fully written
    return dest;
  }

  static const _utilChannel = MethodChannel('com.filcon.app/utils');

  Future<Uint8List> _readContentUri(String uri) async {
    final Uint8List bytes = await _utilChannel.invokeMethod(
      'readContentUri',
      {'uri': uri},
    );
    return bytes;
  }

  // ─────────────────────────────────────────────────────────────────────────
  // EDGE DETECTION
  // ─────────────────────────────────────────────────────────────────────────
  Future<void> _runEdgeDetection() async {
    _setLoading(true);
    try {
      // Decode image size on Flutter side first (always works since we have
      // the cached file readable by Dart)
      final bytes = await File(_resolvedPath).readAsBytes();
      final codec = await ui.instantiateImageCodec(bytes);
      final frame = await codec.getNextFrame();
      _imageSize = Size(
        frame.image.width.toDouble(),
        frame.image.height.toDouble(),
      );

      // Run C++ edge detection
      final result = await _service.detectEdges(_resolvedPath);

      if (result.corners.length == 4) {
        // ── Happy path: C++ found corners ─────────────────────────────────
        _edgeResult = result;
        _currentCorners = List.from(result.corners);
      } else {
        // ── FIX 2: C++ returned 0 corners (imread failed in native) ───────
        // Compute safe fallback corners using image size we decoded in Dart.
        // The user can still drag the corners manually — nothing crashes.
        debugPrint(
          '[ScannerVM] detectEdges returned ${result.corners.length} corners, '
          'using full-image fallback.',
        );
        _currentCorners = _fullImageFallbackCorners(_imageSize);
        _edgeResult = EdgeDetectionResult(
          found: false,
          corners: _currentCorners,
          imageWidth: _imageSize.width.toInt(),
          imageHeight: _imageSize.height.toInt(),
        );
      }

      _error = null;
    } catch (e) {
      _error = 'Edge detection failed: $e';
    } finally {
      _setLoading(false);
    }
  }

  /// Returns 4 corners with a 5% margin from each edge.
  /// Order: [TL, TR, BR, BL] — same as C++ output.
  List<ScannerPoint> _fullImageFallbackCorners(Size size) {
    const margin = 0.05;
    final w = size.width;
    final h = size.height;
    return [
      ScannerPoint(w * margin, h * margin), // TL
      ScannerPoint(w * (1 - margin), h * margin), // TR
      ScannerPoint(w * (1 - margin), h * (1 - margin)), // BR
      ScannerPoint(w * margin, h * (1 - margin)), // BL
    ];
  }

  Future<void> reDetectEdges() => _runEdgeDetection();

  void updateCorners(List<ScannerPoint> corners) {
    _currentCorners = corners;
  }

  // ─────────────────────────────────────────────────────────────────────────
  // CROP CONFIRMED
  // ─────────────────────────────────────────────────────────────────────────
  Future<void> confirmCrop() async {
    if (_currentCorners.length != 4) return;
    _setLoading(true);
    try {
      final warped = await _service.perspectiveWarp(
        imagePath: _resolvedPath,
        corners: _currentCorners,
      );

      if (warped.isEmpty) throw Exception('perspectiveWarp returned empty path');

      final previews = await _service.generateFilterPreviews(warped);

      _warpedPath = warped;
      _filterPreviews = previews;
      _selectedFilter = FilterMode.magic;
      _error = null;
      _step = ScanStep.filter;
    } catch (e) {
      _error = 'Crop failed: $e';
    } finally {
      _setLoading(false);
    }
  }

  // ─────────────────────────────────────────────────────────────────────────
  // FILTER
  // ─────────────────────────────────────────────────────────────────────────
  Future<void> selectFilter(FilterMode mode) async {
    if (_warpedPath == null) return;

    _selectedFilter = mode;
    notifyListeners();

    try {
      _previewPath = await _service.applyFilter(
        imagePath: _warpedPath!,
        filter: mode,
      );

      notifyListeners();
    } catch (_) {}
  }

  Future<void> confirmFilter() async {
    if (_warpedPath == null) return;
    _setLoading(true);
    try {
      final finalPath = await _service.applyFilter(
        imagePath: _warpedPath!,
        filter: _selectedFilter,
      );

      if (finalPath.isEmpty) throw Exception('applyFilter returned empty path');

      _finalPath = finalPath;
      _error = null;
      _step = ScanStep.done;
    } catch (e) {
      _error = 'Filter failed: $e';
    } finally {
      _setLoading(false);
    }
  }

  // ─────────────────────────────────────────────────────────────────────────
  // BACK NAVIGATION
  // ─────────────────────────────────────────────────────────────────────────
  bool goBack() {
    switch (_step) {
      case ScanStep.filter:
        _step = ScanStep.crop;
        notifyListeners();
        return true;
      case ScanStep.done:
        _step = ScanStep.filter;
        notifyListeners();
        return true;
      case ScanStep.crop:
        return false;
    }
  }

  void _setLoading(bool v) {
    _loading = v;
    notifyListeners();
  }
}
