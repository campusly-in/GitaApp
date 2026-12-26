import 'package:flutter/material.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

import '../services/ad_config.dart';
import '../services/ad_service.dart';

/// Anchored adaptive banner. Put it in `Scaffold.bottomNavigationBar` so it sits below the
/// content and never overlaps buttons. Collapses to nothing if the ad fails to load.
class BannerAdWidget extends StatefulWidget {
  const BannerAdWidget({super.key});

  @override
  State<BannerAdWidget> createState() => _BannerAdWidgetState();
}

class _BannerAdWidgetState extends State<BannerAdWidget> {
  BannerAd? _ad;
  bool _loaded = false;
  int? _loadedWidth;

  @override
  void initState() {
    super.initState();
    AdService.instance.ready.addListener(_retry);
  }

  void _retry() {
    if (mounted && _ad == null) setState(() => _loadedWidth = null);
  }

  Future<void> _load(int width) async {
    _loadedWidth = width;
    if (!AdService.instance.ready.value) return;
    final size = await AdSize.getCurrentOrientationAnchoredAdaptiveBannerAdSize(width);
    if (size == null || !mounted) return;
    final ad = BannerAd(
      adUnitId: AdConfig.banner,
      size: size,
      request: const AdRequest(),
      listener: BannerAdListener(
        onAdLoaded: (a) {
          if (!mounted) {
            a.dispose();
            return;
          }
          setState(() {
            _ad = a as BannerAd;
            _loaded = true;
          });
        },
        onAdFailedToLoad: (a, e) {
          a.dispose();
          if (mounted) setState(() => _loaded = false);
        },
      ),
    );
    await ad.load();
  }

  @override
  void dispose() {
    AdService.instance.ready.removeListener(_retry);
    _ad?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width.truncate();
    if (_loadedWidth != width && _ad == null) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _load(width));
    }
    final ad = _ad;
    if (!_loaded || ad == null) return const SizedBox.shrink();
    return SafeArea(
      top: false,
      child: Container(
        color: Theme.of(context).colorScheme.surface,
        // Clear gap above the ad so it is never mistaken for a control.
        padding: const EdgeInsets.only(top: 6),
        width: double.infinity,
        height: ad.size.height + 6.0,
        alignment: Alignment.center,
        child: SizedBox(width: ad.size.width.toDouble(), height: ad.size.height.toDouble(), child: AdWidget(ad: ad)),
      ),
    );
  }
}
