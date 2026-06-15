// lib/main.dart
import 'dart:async';
import 'package:filcon/screens/main_screen.dart';
import 'package:filcon/services/create_pdf_service.dart';
import 'package:filcon/viewmodels/navbar_viewmodel.dart';
import 'package:filcon/viewmodels/pdf_creator_viewmodel.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'config/app_theme.dart';
import 'services/ad_service.dart';
import 'viewmodels/conversion_viewmodel.dart';
import 'viewmodels/theme_viewmodel.dart';
import 'package:flutter_quill/flutter_quill.dart';

void main() {
  runZonedGuarded(
    () async {
      WidgetsFlutterBinding.ensureInitialized();

      // Lock to portrait
      await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp, DeviceOrientation.portraitDown]);

      // Initialise ads safely — crash here must not kill the app
      final adService = AdService();
      try {
        await adService.initialize();
      } catch (e) {
        debugPrint('AdService init failed (non-fatal): $e');
      }

      runApp(FilConApp(
        adService: adService,
      ));
    },
    (error, stack) {
      debugPrint('Uncaught error: $error\n$stack');
    },
  );
}

class FilConApp extends StatelessWidget {
  final AdService adService;

  const FilConApp({super.key, required this.adService});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        // Theme
        ChangeNotifierProvider(create: (_) => ThemeViewModel()),

        // Ads
        ChangeNotifierProvider.value(value: adService),

        // Conversion (depends on AdService)
        ChangeNotifierProxyProvider<AdService, ConversionViewModel>(
          create: (ctx) => ConversionViewModel(
            adService: ctx.read<AdService>(),
          ),
          update: (ctx, ads, prev) => prev ?? ConversionViewModel(adService: ads),
        ),
        // Navigation
        ChangeNotifierProvider(create: (_) => NavbarViewModel()),
        // PDF Creator
        ChangeNotifierProvider(
          create: (_) => PdfCreatorViewModel(
            pdfService: PdfService(),
          ),
        ),
      ],
      child: Consumer<ThemeViewModel>(
        builder: (context, themeVm, _) {
          return MaterialApp(
            title: 'FilCon',
            localizationsDelegates: const [
              FlutterQuillLocalizations.delegate,
            ],
            supportedLocales: const [
              Locale('en'),
            ],
            debugShowCheckedModeBanner: false,
            theme: AppTheme.light,
            darkTheme: AppTheme.dark,
            themeMode: themeVm.themeMode,
            home: const MainScreen(),
          );
        },
      ),
    );
  }
}
