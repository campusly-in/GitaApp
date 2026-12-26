import 'package:flutter/foundation.dart';

/// ============================ ADMOB CONFIG (single file) ============================
///
/// TO GO LIVE: paste your real Ad Unit IDs below (AdMob console > Apps > Ad units).
/// Also swap the App ID in android/app/src/main/AndroidManifest.xml.
///
/// Real IDs are only used in release builds, and only when they are filled in.
/// Debug builds, and any unit left empty, always use Google's official test units,
/// so you can never accidentally click or serve real ads while developing.
class AdConfig {
  AdConfig._();

  /// Force test ads even in release (e.g. for a demo video or a QA build).
  static const bool forceTestAds = false;

  // ----- Your real Android Ad Unit IDs (leave '' until created) -----
  static const String _realBanner = '';
  static const String _realInterstitial = '';
  static const String _realRewarded = '';

  // ----- Google's official Android test Ad Unit IDs -----
  static const String _testBanner = 'ca-app-pub-3940256099942544/9214589741'; // adaptive banner
  static const String _testInterstitial = 'ca-app-pub-3940256099942544/1033173712';
  static const String _testRewarded = 'ca-app-pub-3940256099942544/5224354917';

  static bool get useTestAds => kDebugMode || forceTestAds;

  static String get banner => _pick(_realBanner, _testBanner);
  static String get interstitial => _pick(_realInterstitial, _testInterstitial);
  static String get rewarded => _pick(_realRewarded, _testRewarded);

  static String _pick(String real, String test) => (useTestAds || real.isEmpty) ? test : real;

  // ----- Interstitial frequency capping -----
  /// Minimum gap between two interstitials.
  static const Duration interstitialMinGap = Duration(minutes: 3);

  /// No interstitial during the first minute after launch.
  static const Duration interstitialWarmup = Duration(seconds: 60);

  /// Show at most on every Nth eligible chapter transition.
  static const int interstitialEveryNthTransition = 2;
}
