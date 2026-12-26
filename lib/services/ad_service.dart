import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

import 'ad_config.dart';

/// Central AdMob service: consent (UMP), SDK init, interstitial + rewarded preloading and
/// frequency capping. Banners live in `widgets/banner_ad_widget.dart` (they need a widget lifecycle).
///
/// Every failure is swallowed (logged in debug): ads must never crash or block the reader.
class AdService {
  AdService._();
  static final AdService instance = AdService._();

  final DateTime _launchedAt = DateTime.now();
  DateTime? _lastInterstitialAt;
  int _transitions = 0;
  bool _initStarted = false;

  /// True once the SDK is initialised and consent allows ad requests.
  final ValueNotifier<bool> ready = ValueNotifier(false);

  InterstitialAd? _interstitial;
  bool _loadingInterstitial = false;
  RewardedAd? _rewarded;
  bool _loadingRewarded = false;

  /// Non-blocking: call without `await` from `main()`.
  Future<void> init() async {
    if (_initStarted) return;
    _initStarted = true;
    try {
      await _gatherConsent();
      if (!await ConsentInformation.instance.canRequestAds()) return;
      await MobileAds.instance.initialize();
      ready.value = true;
      _loadInterstitial();
      _loadRewarded();
    } catch (e) {
      _log('init failed: $e');
    }
  }

  /// Google UMP consent (required for EEA/UK users). Completes even when the request fails.
  Future<void> _gatherConsent() {
    final done = Completer<void>();
    ConsentInformation.instance.requestConsentInfoUpdate(
      ConsentRequestParameters(),
      () async {
        try {
          await ConsentForm.loadAndShowConsentFormIfRequired((_) {});
        } catch (e) {
          _log('consent form: $e');
        }
        if (!done.isCompleted) done.complete();
      },
      (error) {
        _log('consent info: ${error.message}');
        if (!done.isCompleted) done.complete();
      },
    );
    return done.future.timeout(const Duration(seconds: 20), onTimeout: () {});
  }

  // ------------------------------- Interstitial -------------------------------

  void _loadInterstitial() {
    if (_loadingInterstitial || _interstitial != null || !ready.value) return;
    _loadingInterstitial = true;
    InterstitialAd.load(
      adUnitId: AdConfig.interstitial,
      request: const AdRequest(),
      adLoadCallback: InterstitialAdLoadCallback(
        onAdLoaded: (ad) {
          _loadingInterstitial = false;
          _interstitial = ad;
        },
        onAdFailedToLoad: (e) {
          _loadingInterstitial = false;
          _log('interstitial load failed: ${e.message}');
        },
      ),
    );
  }

  /// Call at a natural break (opening a chapter from the chapter list), never at launch,
  /// mid-verse or on back. Runs [then] right after the ad closes, or immediately when no ad
  /// is shown, so navigation is never blocked.
  void maybeShowInterstitial(VoidCallback then) {
    _transitions++;
    final now = DateTime.now();
    final eligible = ready.value &&
        _interstitial != null &&
        now.difference(_launchedAt) >= AdConfig.interstitialWarmup &&
        (_lastInterstitialAt == null || now.difference(_lastInterstitialAt!) >= AdConfig.interstitialMinGap) &&
        _transitions % AdConfig.interstitialEveryNthTransition == 0;
    if (!eligible) {
      _loadInterstitial();
      then();
      return;
    }
    final ad = _interstitial!;
    _interstitial = null;
    var continued = false;
    void next() {
      if (continued) return;
      continued = true;
      then();
    }

    ad.fullScreenContentCallback = FullScreenContentCallback(
      onAdDismissedFullScreenContent: (a) {
        a.dispose();
        _loadInterstitial();
        next();
      },
      onAdFailedToShowFullScreenContent: (a, e) {
        _log('interstitial show failed: ${e.message}');
        a.dispose();
        _loadInterstitial();
        next();
      },
    );
    _lastInterstitialAt = now;
    try {
      ad.show();
    } catch (e) {
      _log('interstitial show threw: $e');
      next();
    }
  }

  // --------------------------------- Rewarded ---------------------------------

  void _loadRewarded() {
    if (_loadingRewarded || _rewarded != null || !ready.value) return;
    _loadingRewarded = true;
    RewardedAd.load(
      adUnitId: AdConfig.rewarded,
      request: const AdRequest(),
      rewardedAdLoadCallback: RewardedAdLoadCallback(
        onAdLoaded: (ad) {
          _loadingRewarded = false;
          _rewarded = ad;
        },
        onAdFailedToLoad: (e) {
          _loadingRewarded = false;
          _log('rewarded load failed: ${e.message}');
        },
      ),
    );
  }

  bool get rewardedAvailable => _rewarded != null;

  /// Shows a rewarded ad. [onReward] fires when the user earned the reward.
  /// [onUnavailable] fires when no ad could be shown (the caller decides the fallback).
  void showRewarded({required VoidCallback onReward, required VoidCallback onUnavailable}) {
    final ad = _rewarded;
    if (ad == null) {
      _loadRewarded();
      onUnavailable();
      return;
    }
    _rewarded = null;
    var earned = false;
    ad.fullScreenContentCallback = FullScreenContentCallback(
      onAdDismissedFullScreenContent: (a) {
        a.dispose();
        _loadRewarded();
        if (earned) onReward();
      },
      onAdFailedToShowFullScreenContent: (a, e) {
        _log('rewarded show failed: ${e.message}');
        a.dispose();
        _loadRewarded();
        onUnavailable();
      },
    );
    try {
      ad.show(onUserEarnedReward: (_, _) => earned = true);
    } catch (e) {
      _log('rewarded show threw: $e');
      onUnavailable();
    }
  }

  void _log(String m) {
    if (kDebugMode) debugPrint('[AdService] $m');
  }
}
