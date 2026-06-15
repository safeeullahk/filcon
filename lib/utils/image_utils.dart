import 'dart:io';

class ImageUtils {
  static Future<void> deleteTempFile(String path) async {
    final file = File(path);

    if (await file.exists()) {
      await file.delete();
    }
  }
}
