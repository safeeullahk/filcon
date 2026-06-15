enum ConversionStatus { idle, converting, success, failed }

class SelectedFile {
  final String name;
  final String extension;
  final int sizeBytes;

  final String? path; // optional (legacy / desktop)
  final List<int>? bytes; // REQUIRED for Android 13+

  SelectedFile({
    required this.name,
    required this.extension,
    required this.sizeBytes,
    this.path,
    this.bytes,
  });

  bool get isImage => ['jpg', 'jpeg', 'png', 'webp', 'gif', 'bmp', 'tiff', 'tif'].contains(extension.toLowerCase());

  bool get isDocument => ['pdf', 'txt', 'docx', 'doc', 'odt', 'rtf'].contains(extension.toLowerCase());
  String get displaySize {
    final kb = sizeBytes / 1024;
    final mb = kb / 1024;

    if (mb >= 1) {
      return '${mb.toStringAsFixed(2)} MB';
    } else {
      return '${kb.toStringAsFixed(1)} KB';
    }
  }
}

class ConversionResult {
  final SelectedFile source;
  final String outputPath;
  final String outputFormat;
  final bool success;
  final String? errorMessage;

  const ConversionResult({
    required this.source,
    required this.outputPath,
    required this.outputFormat,
    required this.success,
    this.errorMessage,
  });

  String get outputFileName => outputPath.split('/').last;
}
