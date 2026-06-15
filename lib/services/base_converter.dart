// lib/services/base_converter.dart

import '../models/converted_file.dart';

/// Every format-specific converter implements this contract.
/// To add a new type (e.g. audio), create a new class that extends [BaseConverter].
abstract class BaseConverter {
  /// Human-readable name shown in debug/logs.
  ///
  int get priority => 0;
  String get converterName;

  /// Returns the list of input extensions this converter can handle.
  List<String> get supportedInputFormats;

  /// Given an input extension, returns the list of valid output formats.
  List<String> outputFormatsFor(String inputExtension);

  /// Checks whether this converter can handle the given input extension.
  bool canConvert(String inputExtension) => supportedInputFormats.contains(inputExtension.toLowerCase());

  /// Performs the conversion.
  ///
  /// [file]          : The source file to convert.
  /// [targetFormat]  : The desired output format (e.g. 'png').
  /// [outputDir]     : Directory where the output file should be saved.
  /// [onProgress]    : Optional callback (0.0 – 1.0).
  Future<ConversionResult> convert({
    required SelectedFile file,
    required String targetFormat,
    required String outputDir,
    void Function(double progress)? onProgress,
  });
}
