import 'package:flutter/foundation.dart';

/// AdMob configuration.
///
/// Ad unit IDs are not secret — they ship inside every app binary — so the
/// production IDs live here. While a production ID is empty, release builds
/// show no ads at all (and debug builds use Google's test ads), so the app is
/// always safe to ship.
///
/// The AdMob *app* IDs live in the native config:
/// - Android: `android/app/src/main/AndroidManifest.xml`
///   (`com.google.android.gms.ads.APPLICATION_ID`)
/// - iOS: `ios/Runner/Info.plist` (`GADApplicationIdentifier`)
class AdConfig {
  AdConfig._();

  // ---- Production interstitial ad unit IDs (AdMob → Apps → Ad units) ----
  static const _androidInterstitial =
      'ca-app-pub-5158083181827933/5041885056';
  static const _iosInterstitial = 'ca-app-pub-5158083181827933/2296961350';

  // ---- Google's official test IDs ----
  static const _testAndroidInterstitial =
      'ca-app-pub-3940256099942544/1033173712';
  static const _testIosInterstitial = 'ca-app-pub-3940256099942544/4411468910';

  /// Interstitial shown after every finished game, or null when ads are not
  /// configured for this platform/build.
  static String? interstitialUnitId(TargetPlatform platform) {
    final isIos = platform == TargetPlatform.iOS;
    if (kReleaseMode) {
      final id = isIos ? _iosInterstitial : _androidInterstitial;
      return id.isEmpty ? null : id;
    }
    return isIos ? _testIosInterstitial : _testAndroidInterstitial;
  }
}

/// Store product for "Meneer Wit zonder advertenties" (non-consumable,
/// €1,99). Same ID in Google Play Console and App Store Connect.
const kRemoveAdsProductId = 'remove_ads';

/// Shown until the store returns the localized price.
const kRemoveAdsFallbackPrice = '€1,99';
