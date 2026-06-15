// lib/viewmodels/conversion_viewmodel.dart

import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:file_picker/file_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import '../services/image_conversion_service.dart';
import '../models/converted_file.dart';
import '../services/converter_registry.dart';
import '../services/ad_service.dart';
import 'dart:typed_data';

enum AppStep { idle, filesSelected, formatChosen, converting, done }

class ConversionViewModel extends ChangeNotifier {
  final AdService _adService;

  ConversionViewModel({required AdService adService}) : _adService = adService;

  // ── State ──────────────────────────────────────────────────────────────────
  AppStep _step = AppStep.idle;
  AppStep get step => _step;

  List<SelectedFile> _selectedFiles = [];
  List<SelectedFile> get selectedFiles => _selectedFiles;

  String? _targetFormat;
  String? get targetFormat => _targetFormat;

  double _progress = 0.0;
  double get progress => _progress;

  List<ConversionResult> _results = [];
  List<ConversionResult> get results => _results;

  String? _errorMessage;
  String? get errorMessage => _errorMessage;

  /// Available output formats based on first selected file.
  List<String> get availableOutputFormats {
    if (_selectedFiles.isEmpty) return [];
    final ext = _selectedFiles.first.extension;
    return ConverterRegistry.instance.outputFormatsFor(ext);
  }

  bool get hasSelectedFiles => _selectedFiles.isNotEmpty;
  bool get canConvert => _selectedFiles.isNotEmpty && _targetFormat != null;
  bool get isConverting => _step == AppStep.converting;

  List<ConversionResult> get successResults => _results.where((r) => r.success).toList();
  List<ConversionResult> get failedResults => _results.where((r) => !r.success).toList();

  // ── Actions ────────────────────────────────────────────────────────────────

  /// Request storage permission (needed for file picker on Android 12 and below)

  /// Helper to get Android API level

  Future<void> pickFiles() async {
    _clearError();
    try {
      final result = await FilePicker.platform.pickFiles(
        allowMultiple: true,
        type: FileType.custom,
        withData: true, // ✅ KEY FIX (no permission needed)
        allowedExtensions: [
          'jpg',
          'jpeg',
          'png',
          'webp',
          'gif',
          'bmp',
          'tiff',
          'tif',
          'pdf',
          'txt',
          'docx',
          'doc',
          'odt',
          'rtf',
        ],
      );

      if (result == null || result.files.isEmpty) return;

      final files = result.files.map((f) {
        return SelectedFile(
          name: f.name,
          path: f.path, // may be null
          bytes: f.bytes, // 👈 IMPORTANT
          extension: f.extension ?? '',
          sizeBytes: f.size,
        );
      }).toList();

      // Validate: all files must be the same category
      final allImages = files.every((f) => f.isImage);
      final allDocs = files.every((f) => f.isDocument);
      if (!allImages && !allDocs) {
        _setError('Please select files of the same type (all images or all documents).');
        return;
      }

      // Validate: same extension
      final exts = files.map((f) => f.extension.toLowerCase()).toSet();
      if (exts.length > 1) {
        _setError('Please select files with the same extension for batch conversion.');
        return;
      }

      _selectedFiles = files;
      _targetFormat = null;
      _results = [];
      _step = AppStep.filesSelected;
      notifyListeners();
    } catch (e) {
      _setError('Failed to pick files: ${e.toString()}');
    }
  }

  void selectOutputFormat(String format) {
    _targetFormat = format;
    _step = AppStep.formatChosen;
    _clearError();
    notifyListeners();
  }

  Future<void> startConversion() async {
    if (!canConvert) return;
    _step = AppStep.converting;
    _progress = 0.0;
    _results = [];
    _clearError();
    notifyListeners();

    try {
      final outputDir = await _resolveOutputDir();
      final total = _selectedFiles.length;

      // ✅ ALL image → PDF conversions (1 or more) go here
      if (_targetFormat == 'pdf') {
        final converter = ConverterRegistry.instance.finderFor(_selectedFiles.first.extension);

        if (converter is ImageConversionService) {
          final result = await converter.convertImagesToSinglePdf(
            files: _selectedFiles,
            outputDir: outputDir,
          );

          _results = [result];
          _progress = 1.0;
          _step = AppStep.done;
          notifyListeners();
          await _adService.showInterstitial();
          return;
        }
      }

      // Non-PDF conversions
      for (int i = 0; i < total; i++) {
        final file = _selectedFiles[i];
        final converter = ConverterRegistry.instance.finderFor(file.extension);

        if (converter == null) {
          _results.add(ConversionResult(
            source: file,
            outputPath: '',
            outputFormat: _targetFormat!,
            success: false,
            errorMessage: 'No converter available for .${file.extension}',
          ));
        } else {
          final result = await compute<Map<String, dynamic>, Map<String, dynamic>>(
            _convertInBackground,
            {
              'file': {
                'name': file.name,
                'path': file.path,
                'extension': file.extension,
                'sizeBytes': file.sizeBytes,
                'bytes': file.bytes, // ✅ always pass bytes
              },
              'targetFormat': _targetFormat!,
              'outputDir': outputDir,
            },
          );

          _results.add(ConversionResult(
            source: SelectedFile(
              name: result['source']['name'],
              path: result['source']['path'],
              extension: result['source']['extension'],
              sizeBytes: result['source']['sizeBytes'],
            ),
            outputPath: result['outputPath'],
            outputFormat: result['outputFormat'],
            success: result['success'],
            errorMessage: result['errorMessage'],
          ));
        }

        _progress = (i + 1) / total;
        notifyListeners();
      }

      _step = AppStep.done;
      notifyListeners();
      await _adService.showInterstitial();
    } catch (e) {
      _setError('Conversion error: ${e.toString()}');
      _step = AppStep.formatChosen;
      notifyListeners();
    }
  }

  Future<void> shareFile(ConversionResult result) async {
    try {
      await Share.shareXFiles(
        [XFile(result.outputPath)],
        text: 'Converted with FilCon',
      );
    } catch (e) {
      _setError('Could not share file: ${e.toString()}');
      notifyListeners();
    }
  }

  Future<void> shareAll() async {
    final paths = successResults.map((r) => XFile(r.outputPath)).toList();
    if (paths.isEmpty) return;
    try {
      await Share.shareXFiles(paths, text: 'Converted with FilCon');
    } catch (e) {
      _setError('Could not share files: ${e.toString()}');
      notifyListeners();
    }
  }

  void reset() {
    _step = AppStep.idle;
    _selectedFiles = [];
    _targetFormat = null;
    _progress = 0.0;
    _results = [];
    _errorMessage = null;
    notifyListeners();
  }

  void removeFile(SelectedFile file) {
    _selectedFiles = _selectedFiles.where((f) => f.path != file.path).toList();
    if (_selectedFiles.isEmpty) {
      reset();
    } else {
      _targetFormat = null;
      _step = AppStep.filesSelected;
      notifyListeners();
    }
  }

  // ── Helpers ────────────────────────────────────────────────────────────────

  Future<String> _resolveOutputDir() async {
    Directory dir;
    if (Platform.isAndroid) {
      // Use app cache dir — no storage permission required on any Android version
      final cacheDir = await getTemporaryDirectory();
      dir = Directory('${cacheDir.path}/FilCon');
    } else {
      final docs = await getApplicationDocumentsDirectory();
      dir = Directory('${docs.path}/FilCon');
    }
    if (!await dir.exists()) {
      await dir.create(recursive: true);
    }
    return dir.path;
  }

  void _setError(String message) {
    _errorMessage = message;
    notifyListeners();
  }

  void _clearError() {
    _errorMessage = null;
  }
}
// 🔽 OUTSIDE the class (VERY IMPORTANT)

Future<Map<String, dynamic>> _convertInBackground(Map<String, dynamic> args) async {
  final fileMap = args['file'] as Map<String, dynamic>;
  final file = SelectedFile(
    name: fileMap['name'],
    path: fileMap['path'],
    bytes: fileMap['bytes'] != null ? Uint8List.fromList(List<int>.from(fileMap['bytes'])) : null,
    extension: fileMap['extension'],
    sizeBytes: fileMap['sizeBytes'],
  );

  final targetFormat = args['targetFormat'] as String;
  final outputDir = args['outputDir'] as String;

  final converter = ConverterRegistry.instance.finderFor(file.extension);

  if (converter == null) {
    return {
      'source': fileMap,
      'outputPath': '',
      'outputFormat': targetFormat,
      'success': false,
      'errorMessage': 'No converter available',
    };
  }

  final result = await converter.convert(
    file: file,
    targetFormat: targetFormat,
    outputDir: outputDir,
  );

  return {
    'source': fileMap,
    'outputPath': result.outputPath,
    'outputFormat': result.outputFormat,
    'success': result.success,
    'errorMessage': result.errorMessage,
  };
}
