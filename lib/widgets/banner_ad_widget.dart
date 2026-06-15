// lib/widgets/banner_ad_widget.dart
import 'package:flutter/material.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import 'package:provider/provider.dart';
import '../services/ad_service.dart';

class BannerAdWidget extends StatefulWidget {
  final String screenKey;

  const BannerAdWidget({
    super.key,
    required this.screenKey,
  });

  @override
  State<BannerAdWidget> createState() => _BannerAdWidgetState();
}

class _BannerAdWidgetState extends State<BannerAdWidget> {
  late AdService adService;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    adService = context.read<AdService>(); // ✅ SAFE HERE
    if (!adService.isBannerAdLoaded(widget.screenKey)) {
      adService.loadBannerAd(widget.screenKey);
    }
  }

  @override
  void dispose() {
    adService.disposeBannerAd(widget.screenKey); // ✅ NO CONTEXT
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<AdService>(
      builder: (context, adService, _) {
        final bannerAd = adService.getBannerAd(widget.screenKey);
        final isLoaded = adService.isBannerAdLoaded(widget.screenKey);

        if (!isLoaded || bannerAd == null) {
          return const SizedBox.shrink();
        }

        return Container(
          alignment: Alignment.center,
          width: bannerAd.size.width.toDouble(),
          height: bannerAd.size.height.toDouble(),
          child: AdWidget(ad: bannerAd),
        );
      },
    );
  }
}
