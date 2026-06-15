import 'dart:io';
import 'package:flutter/foundation.dart';

class AppConfig {
  AppConfig._();

  static const String appName = 'FilCon';
  static const String appVersion = '1.0.0';
  static const String appTagline = 'Convert files. Offline. Instantly.';

  // ── Ad Unit IDs ─────────────────────────────────────────

  static String get bannerAdUnitId {
    if (kDebugMode) {
      // TEST ID for development
      return 'ca-app-pub-3940256099942544/6300978111';
    } else {
      // REAL Android ID
      return 'ca-app-pub-8738662793808894/1783954256';
    }
  }

  static String get interstitialAdUnitId {
    if (kDebugMode) {
      // TEST ID for development
      return 'ca-app-pub-3940256099942544/1033173712';
    } else {
      // REAL Android ID
      return 'ca-app-pub-8738662793808894/6050502323';
    }
  }

  // ── Supported Formats ─────────────────────────────────────────────────────
  static const List<String> imageFormats = [
    'jpg',
    'jpeg',
    'png',
  ];

  static const List<String> documentFormats = [
    'pdf',
    'txt',
    'docx',
    'doc',
  ];

  static List<String> get allSupportedFormats => [
        ...imageFormats,
        ...documentFormats,
      ];

  // ── Output Format Options per input extension ─────────────────────────────
  static const Map<String, List<String>> imageOutputFormats = {
    'jpg': ['png', 'webp', 'bmp', 'pdf'],
    'jpeg': ['png', 'webp', 'bmp', 'pdf'],
    'png': ['jpg', 'webp', 'bmp', 'pdf'],
  };

  static const Map<String, List<String>> documentOutputFormats = {
    'txt': ['pdf', 'docx'],
    'docx': ['pdf', 'txt'],
    'doc': ['pdf', 'txt'],
    'pdf': ['docx', 'txt'], // ← pdf → docx now supported
  };
}
