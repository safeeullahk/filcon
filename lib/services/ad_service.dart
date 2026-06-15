// lib/services/ad_service.dart
import 'package:flutter/foundation.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import '../config/app_config.dart';

class AdService extends ChangeNotifier {
  // Banner ads - one per screen
  final Map<String, BannerAd?> _bannerAds = {};
  final Map<String, bool> _bannerLoadedStatus = {};

  // Interstitial (single instance)
  InterstitialAd? _interstitialAd;
  bool _isInterstitialReady = false;

  bool _initialized = false;

  // Getters for backward compatibility
  bool get isBannerLoaded => _isBannerLoaded;
  BannerAd? get bannerAd => _bannerAd;

  // Legacy getters (for old code that doesn't use screenKey)
  bool get _isBannerLoaded {
    // Return true if any banner is loaded
    return _bannerLoadedStatus.values.any((loaded) => loaded);
  }

  BannerAd? get _bannerAd {
    // Return first available banner
    for (var ad in _bannerAds.values) {
      if (ad != null) return ad;
    }
    return null;
  }

  Future<void> initialize() async {
    try {
      await MobileAds.instance.initialize();
      _initialized = true;
      _loadInterstitial();
      // Don't load banner here - load per screen instead
    } catch (e) {
      debugPrint('MobileAds initialize error: $e');
      _initialized = false;
    }
  }

  // Load banner for specific screen
  Future<void> loadBannerAd(String screenKey) async {
    if (!_initialized) return;

    // Don't reload if already loaded
    if (_bannerAds.containsKey(screenKey) && _bannerLoadedStatus[screenKey] == true) {
      return;
    }

    try {
      final bannerAd = BannerAd(
        adUnitId: AppConfig.bannerAdUnitId,
        size: AdSize.banner,
        request: const AdRequest(),
        listener: BannerAdListener(
          onAdLoaded: (_) {
            _bannerLoadedStatus[screenKey] = true;
            notifyListeners();
          },
          onAdFailedToLoad: (ad, error) {
            debugPrint('Banner ad failed for $screenKey: ${error.message}');
            ad.dispose();
            _bannerAds.remove(screenKey);
            _bannerLoadedStatus[screenKey] = false;
            notifyListeners();
          },
          onAdClosed: (ad) {
            ad.dispose();
            _bannerAds.remove(screenKey);
            _bannerLoadedStatus[screenKey] = false;
            notifyListeners();
          },
        ),
      );

      _bannerAds[screenKey] = bannerAd;
      await bannerAd.load();
    } catch (e) {
      debugPrint('Banner load error for $screenKey: $e');
      _bannerLoadedStatus[screenKey] = false;
    }
  }

  // Dispose banner for specific screen
  void disposeBannerAd(String screenKey) {
    _bannerAds[screenKey]?.dispose();
    _bannerAds.remove(screenKey);
    _bannerLoadedStatus[screenKey] = false;
  }

  // Get banner for specific screen
  BannerAd? getBannerAd(String screenKey) {
    return _bannerAds[screenKey];
  }

  // Check if banner is loaded for specific screen
  bool isBannerAdLoaded(String screenKey) {
    return _bannerLoadedStatus[screenKey] ?? false;
  }

  void _loadInterstitial() {
    if (!_initialized) return;
    try {
      InterstitialAd.load(
        adUnitId: AppConfig.interstitialAdUnitId,
        request: const AdRequest(),
        adLoadCallback: InterstitialAdLoadCallback(
          onAdLoaded: (ad) {
            _interstitialAd = ad;
            _isInterstitialReady = true;
            ad.setImmersiveMode(true);
          },
          onAdFailedToLoad: (error) {
            debugPrint('Interstitial failed: ${error.message}');
            _isInterstitialReady = false;
          },
        ),
      );
    } catch (e) {
      debugPrint('Interstitial load error: $e');
    }
  }

  Future<void> showInterstitial() async {
    if (!_isInterstitialReady || _interstitialAd == null) {
      _loadInterstitial();
      return;
    }
    try {
      _interstitialAd!.fullScreenContentCallback = FullScreenContentCallback(
        onAdDismissedFullScreenContent: (ad) {
          ad.dispose();
          _interstitialAd = null;
          _isInterstitialReady = false;
          _loadInterstitial();
        },
        onAdFailedToShowFullScreenContent: (ad, error) {
          ad.dispose();
          _interstitialAd = null;
          _isInterstitialReady = false;
          _loadInterstitial();
        },
      );
      await _interstitialAd!.show();
    } catch (e) {
      debugPrint('Interstitial show error: $e');
    }
  }

  @override
  void dispose() {
    // Dispose all banner ads
    for (var ad in _bannerAds.values) {
      ad?.dispose();
    }
    _bannerAds.clear();
    _bannerLoadedStatus.clear();

    // Dispose interstitial
    _interstitialAd?.dispose();
    super.dispose();
  }
}
