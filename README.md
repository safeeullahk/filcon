# FilCon · Offline file conversion and PDF tools

Turn several images into a PDF, convert files in batches or prepare a scanned page to share. FilCon processes files on the phone. The Flutter interface connects to native Android image processing through platform channels.

[View the interface and scanning workflow](https://safeeullahk.github.io/app-development-portfolio/#filcon) · [More Flutter projects](https://safeeullahk.github.io/app-development-portfolio/)

<img src="https://safeeullahk.github.io/app-development-portfolio/images/filcon/filcon-1.jpeg" width="230" alt="FilCon showing two selected images and the Convert to PDF button">

## Try a conversion

Choose two sample images, select PDF and run the conversion. Open the result and check that both pages appear in the intended order. Repeat in airplane mode to check offline conversion.

## ✨ Features
- **Image conversion**: JPG ↔ PNG ↔ WEBP ↔ BMP ↔ GIF ↔ TIFF
- **Document conversion**: TXT/DOCX/DOC/ODT/RTF → PDF, PDF/DOCX → TXT
- **Fully offline** — no cloud, no internet required for conversion
- **Batch conversion** — pick multiple files at once
- **Share** converted files via WhatsApp, email, etc.
- **Dark mode** toggle
- **Monetised** with Google AdMob banner + interstitial ads

---

## 🏗 Architecture

```
lib/
├── config/
│   ├── app_config.dart        # Constants, ad IDs, supported formats
│   └── app_theme.dart         # Light & dark ThemeData
├── models/
│   └── converted_file.dart    # SelectedFile, ConversionResult
├── services/
│   ├── base_converter.dart          # Abstract converter interface
│   ├── converter_registry.dart      # Plug-in registry (add new converters here)
│   ├── image_conversion_service.dart
│   ├── document_conversion_service.dart
│   └── ad_service.dart              # Banner + interstitial ad management
├── viewmodels/
│   ├── conversion_viewmodel.dart    # Core conversion state & logic
│   └── theme_viewmodel.dart         # Light/dark toggle
├── widgets/
│   ├── banner_ad_widget.dart
│   ├── convert_button.dart
│   ├── conversion_progress_widget.dart
│   ├── error_banner.dart
│   ├── file_picker_card.dart
│   ├── format_selector.dart
│   ├── results_panel.dart
│   ├── selected_files_panel.dart
│   └── step_indicator.dart
├── screens/
│   └── home_screen.dart
└── main.dart
```

---

## 🚀 Getting Started

### Prerequisites
- Flutter SDK ≥ 3.2.0
- Android Studio / Xcode
- An AdMob account (test IDs are pre-configured)

### 1. Clone & Install
```bash
git clone https://github.com/safeeullahk/filcon.git
cd filcon
flutter pub get
```

### 2. Run
```bash
flutter run
```

### 3. Build Release APK
```bash
flutter build apk --release
```

---

## 📱 AdMob Setup (Before Release)

1. Create an AdMob account at https://admob.google.com
2. Create an Android and/or iOS app in AdMob
3. Replace the test IDs in `lib/config/app_config.dart`:
   ```dart
   static String get bannerAdUnitId => 'ca-app-pub-XXXXXXXXXXXXXXXX/XXXXXXXXXX';
   static String get interstitialAdUnitId => 'ca-app-pub-XXXXXXXXXXXXXXXX/XXXXXXXXXX';
   ```
4. Replace the AdMob App ID in:
   - **Android**: `android/app/src/main/AndroidManifest.xml`
     ```xml
     <meta-data android:name="com.google.android.gms.ads.APPLICATION_ID"
         android:value="ca-app-pub-XXXXXXXXXXXXXXXX~XXXXXXXXXX"/>
     ```
   - **iOS**: `ios/Runner/Info.plist`
     ```xml
     <key>GADApplicationIdentifier</key>
     <string>ca-app-pub-XXXXXXXXXXXXXXXX~XXXXXXXXXX</string>
     ```

---

## ➕ Adding a New Converter (e.g. Audio)

1. Create `lib/services/audio_conversion_service.dart`:
   ```dart
   class AudioConversionService extends BaseConverter {
     @override String get converterName => 'AudioConversionService';
     @override List<String> get supportedInputFormats => ['mp3', 'wav'];
     @override List<String> outputFormatsFor(String ext) => ['mp3', 'wav'];
     @override Future<ConversionResult> convert({...}) async { ... }
   }
   ```
2. Register it in `lib/services/converter_registry.dart`:
   ```dart
   final List<BaseConverter> _converters = [
     ImageConversionService(),
     DocumentConversionService(),
     AudioConversionService(), // 👈 add here
   ];
   ```
3. Add allowed extensions to `FilePicker` in `ConversionViewModel.pickFiles()`.

That's it — no UI code changes needed.

---

## 📦 Key Dependencies

| Package | Purpose |
|---|---|
| `provider` | State management (MVVM) |
| `file_picker` | Multi-file selection |
| `image` | Image encode/decode |
| `pdf` | PDF generation |
| `syncfusion_flutter_pdf` | PDF text extraction |
| `path_provider` | Output directory |
| `share_plus` | Share sheet |
| `open_file` | Open converted files |
| `google_mobile_ads` | Banner & interstitial ads |
| `flutter_animate` | UI animations |
| `fluttertoast` | Toast notifications |

---

## 📄 Licence
MIT © FilCon
"# filcon" 
