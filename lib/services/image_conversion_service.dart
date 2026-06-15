// lib/services/image_conversion_service.dart

import 'dart:io';
import 'package:image/image.dart' as img;
import 'package:path/path.dart' as p;
import 'package:pdf/widgets.dart' as pw;
import '../config/app_config.dart';
import '../models/converted_file.dart';
import 'base_converter.dart';
import 'package:flutter/foundation.dart';
import 'package:pdf/pdf.dart'; // ✅ REQUIRED

class ImageConversionService extends BaseConverter {
  @override
  int get priority => 10;
  String get converterName => 'ImageConversionService';

  @override
  List<String> get supportedInputFormats => AppConfig.imageFormats;

  @override
  List<String> outputFormatsFor(String inputExtension) {
    final ext = inputExtension.toLowerCase();
    return AppConfig.imageOutputFormats[ext] ?? [];
  }

  @override
  Future<ConversionResult> convert({
    required SelectedFile file,
    required String targetFormat,
    required String outputDir,
    void Function(double progress)? onProgress,
  }) async {
    try {
      onProgress?.call(0.1);

      Uint8List bytes;

      if (file.bytes != null) {
        bytes = file.bytes as Uint8List;
      } else if (file.path != null && file.path!.isNotEmpty) {
        bytes = await File(file.path!).readAsBytes();
      } else {
        throw Exception('No accessible file data (path & bytes both null)');
      }
      debugPrint('=== FILE EXT: ${file.extension}');
      debugPrint('=== BYTES LENGTH: ${bytes.length}');
      try {
        final test = img.decodeImage(bytes);
        debugPrint('=== decodeImage result: $test');
        debugPrint('=== numFrames: ${test?.numFrames}');
      } catch (e) {
        debugPrint('=== decodeImage error: $e');
      }
      try {
        final test2 = img.decodeGif(bytes);
        debugPrint('=== decodeGif result: $test2');
        debugPrint('=== gif numFrames: ${test2?.numFrames}');
      } catch (e) {
        debugPrint('=== decodeGif error: $e');
      }
      onProgress?.call(0.3);

      final decoded = _decodeImage(bytes, file.extension.toLowerCase());
      if (decoded == null) {
        return ConversionResult(
          source: file,
          outputPath: '',
          outputFormat: targetFormat,
          success: false,
          errorMessage: 'Could not decode image. File may be corrupt.',
        );
      }

      onProgress?.call(0.6);

      final Uint8List encoded = _encode(decoded, targetFormat);
      onProgress?.call(0.85);

      final baseName = p.basenameWithoutExtension(file.name);
      final outputFileName = '${baseName}_filcon.$targetFormat';
      final outputPath = p.join(outputDir, outputFileName);

      await File(outputPath).writeAsBytes(encoded);
      onProgress?.call(1.0);

      return ConversionResult(
        source: file,
        outputPath: outputPath,
        outputFormat: targetFormat,
        success: true,
      );
    } catch (e) {
      return ConversionResult(
        source: file,
        outputPath: '',
        outputFormat: targetFormat,
        success: false,
        errorMessage: 'Image conversion failed: ${e.toString()}',
      );
    }
  }

  /// Safely decodes any image format.
  /// For GIF, extracts the first frame to avoid range errors.
  img.Image? _decodeImage(Uint8List bytes, String ext) {
    try {
      switch (ext) {
        case 'gif':
          try {
            final gif = img.decodeGif(bytes);
            if (gif == null) return null;

            if (gif.numFrames > 0) {
              return gif.getFrame(0);
            } else if (gif.frames.isNotEmpty) {
              return gif.frames[0];
            } else {
              // Fallback to static decode
              return img.decodeImage(bytes);
            }
          } catch (e) {
            debugPrint('GIF decode failed, falling back: $e');
            return img.decodeImage(bytes);
          }

        case 'tiff':
        case 'tif':
          final tiff = img.decodeTiff(bytes);
          return tiff?.numFrames != null && tiff!.numFrames > 0 ? tiff.getFrame(0) : tiff;

        case 'bmp':
          return img.decodeBmp(bytes);

        case 'png':
          return img.decodePng(bytes);

        case 'jpg':
        case 'jpeg':
          return img.decodeJpg(bytes);

        case 'webp':
          return img.decodeWebP(bytes);

        default:
          return img.decodeImage(bytes);
      }
    } catch (e) {
      debugPrint('General decode error: $e');
      return null;
    }
  }

  Uint8List _encode(img.Image image, String format) {
    switch (format.toLowerCase()) {
      case 'jpg':
      case 'jpeg':
        return Uint8List.fromList(img.encodeJpg(image, quality: 90));
      case 'png':
        return Uint8List.fromList(img.encodePng(image));
      case 'webp':
        // `image` package does not natively encode webp; fall back to png
        return Uint8List.fromList(img.encodePng(image));
      case 'bmp':
        return Uint8List.fromList(img.encodeBmp(image));
      case 'gif':
        return Uint8List.fromList(img.encodeGif(image));
      default:
        return Uint8List.fromList(img.encodePng(image));
    }
  }

  Future<ConversionResult> convertImagesToSinglePdf({
    required List<SelectedFile> files,
    required String outputDir,
  }) async {
    debugPrint('=== PDF START: ${files.length} file(s)');

    final doc = pw.Document();
    int addedPages = 0;

    for (final file in files) {
      debugPrint('=== Processing: ${file.name}, ext: ${file.extension}');
      debugPrint('=== bytes null? ${file.bytes == null}, path: ${file.path}');

      try {
        Uint8List imageBytes;

        if (file.bytes != null) {
          debugPrint('=== Reading from bytes, length: ${file.bytes!.length}');
          imageBytes = Uint8List.fromList(file.bytes!);
        } else if (file.path != null && file.path!.isNotEmpty) {
          debugPrint('=== Reading from path');
          imageBytes = await File(file.path!).readAsBytes();
          debugPrint('=== Path bytes length: ${imageBytes.length}');
        } else {
          debugPrint('=== SKIP: no bytes or path');
          continue;
        }

        debugPrint('=== Decoding image...');
        final decoded = _decodeImage(imageBytes, file.extension.toLowerCase());
        debugPrint('=== Decoded: $decoded');

        if (decoded == null) {
          debugPrint('=== SKIP: decode returned null');
          continue;
        }

        debugPrint('=== Resizing...');
        final resized = img.copyResize(decoded, width: 1000);
        debugPrint('=== Encoding to JPG...');
        final cleanBytes = Uint8List.fromList(img.encodeJpg(resized, quality: 85));
        debugPrint('=== Encoded bytes length: ${cleanBytes.length}');

        if (cleanBytes.isEmpty) {
          debugPrint('=== SKIP: empty encoded bytes');
          continue;
        }

        debugPrint('=== Creating MemoryImage...');
        final pdfImage = pw.MemoryImage(cleanBytes);

        debugPrint('=== Adding page...');
        doc.addPage(
          pw.Page(
            pageFormat: PdfPageFormat.a4,
            margin: const pw.EdgeInsets.all(16),
            build: (context) => pw.Center(
              child: pw.Image(pdfImage, fit: pw.BoxFit.contain),
            ),
          ),
        );

        addedPages++;
        debugPrint('=== Page added. Total pages: $addedPages');
      } catch (e, stack) {
        debugPrint('=== ERROR on file ${file.name}: $e');
        debugPrint('=== STACK: $stack'); // <-- this will show exact line
        continue;
      }
    }

    debugPrint('=== Total pages added: $addedPages');

    if (addedPages == 0) {
      debugPrint('=== RETURNING EARLY: no pages added');
      return ConversionResult(
        source: files.first,
        outputPath: '',
        outputFormat: 'pdf',
        success: false,
        errorMessage: 'No valid images could be processed into PDF.',
      );
    }

    debugPrint('=== Calling doc.save()...');
    final pdfBytes = await doc.save();
    debugPrint('=== PDF bytes length: ${pdfBytes.length}');

    if (pdfBytes.isEmpty) {
      debugPrint('=== ERROR: pdfBytes is empty');
      return ConversionResult(
        source: files.first,
        outputPath: '',
        outputFormat: 'pdf',
        success: false,
        errorMessage: 'PDF generation produced empty output.',
      );
    }

    final timestamp = DateTime.now().millisecondsSinceEpoch;
    final outputPath = '$outputDir/filcon_merged_$timestamp.pdf';

    debugPrint('=== Writing to: $outputPath');
    await File(outputPath).writeAsBytes(pdfBytes, flush: true);
    debugPrint('=== PDF written successfully: ${pdfBytes.length} bytes');

    return ConversionResult(
      source: files.first,
      outputPath: outputPath,
      outputFormat: 'pdf',
      success: true,
    );
  }
}
