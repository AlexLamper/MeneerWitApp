import 'dart:async';
import 'dart:io' show Platform;

import 'package:app_tracking_transparency/app_tracking_transparency.dart';
import 'package:flutter/foundation.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import 'package:in_app_purchase/in_app_purchase.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'ad_config.dart';

const _kAdsRemoved = 'meneerwit_ads_removed';
const _kGamesEnded = 'meneerwit_games_ended';

/// The "remove ads" pop-up appears after the first game and then after
/// every 5th game after that (games 1, 6, 11, ...).
const kUpsellEvery = 5;

/// Ads after every game + the one-time "zonder advertenties" purchase.
///
/// The base class is the inert version (web, tests, screenshot mode): no ads,
/// nothing to buy. [StoreMonetization] is the real implementation.
class Monetization extends ChangeNotifier {
  Monetization({bool adsRemoved = false}) : _adsRemoved = adsRemoved;

  bool _adsRemoved;

  /// True once "zonder advertenties" was bought (or restored).
  bool get adsRemoved => _adsRemoved;

  /// Whether the purchase can be offered (store reachable, product found).
  bool get canPurchase => false;

  /// Localized price, e.g. "€ 1,99".
  String get price => kRemoveAdsFallbackPrice;

  /// A purchase or restore is in progress.
  bool get busy => false;

  /// Last user-facing store message (error / nothing to restore), if any.
  String? get message => null;

  /// The consent framework requires a "privacy settings" entry point.
  bool get privacyOptionsRequired => false;

  Future<void> init() async {}

  /// Shows the after-game interstitial (when there is one) and completes
  /// once the player may continue. Never throws and never blocks for long.
  Future<void> showAfterGameAd() async {}

  /// Counts a finished game and says whether to offer "zonder advertenties"
  /// now (first game, then every [kUpsellEvery] games).
  bool registerGameEndAndShouldOffer() => false;

  Future<void> buyRemoveAds() async {}

  Future<void> restorePurchases() async {}

  Future<void> showPrivacyOptions() async {}

  void clearMessage() {}

  @protected
  void setAdsRemoved(bool v) {
    if (_adsRemoved == v) return;
    _adsRemoved = v;
    notifyListeners();
  }
}

/// AdMob + App Store / Google Play implementation.
class StoreMonetization extends Monetization {
  StoreMonetization._(this._prefs)
      : super(adsRemoved: _prefs.getBool(_kAdsRemoved) ?? false);

  static Future<Monetization> create() async {
    final supported = !kIsWeb && (Platform.isAndroid || Platform.isIOS);
    final prefs = await SharedPreferences.getInstance();
    if (!supported) {
      return Monetization(adsRemoved: prefs.getBool(_kAdsRemoved) ?? false);
    }
    return StoreMonetization._(prefs);
  }

  final SharedPreferences _prefs;
  final InAppPurchase _iap = InAppPurchase.instance;
  StreamSubscription<List<PurchaseDetails>>? _purchaseSub;

  ProductDetails? _product;
  bool _busy = false;
  String? _message;
  bool _privacyOptionsRequired = false;

  bool _adsReady = false;
  InterstitialAd? _interstitial;
  bool _loadingAd = false;

  @override
  bool get canPurchase => _product != null && !adsRemoved;
  @override
  String get price => _product?.price ?? kRemoveAdsFallbackPrice;
  @override
  bool get busy => _busy;
  @override
  String? get message => _message;
  @override
  bool get privacyOptionsRequired => _privacyOptionsRequired;

  String? get _unitId => AdConfig.interstitialUnitId(defaultTargetPlatform);

  @override
  Future<void> init() async {
    // Store first: it decides whether ads are needed at all.
    await _initStore();
    // Consent + ads run in the background so app start is never delayed.
    unawaited(_initAds());
  }

  // ------------------------------------------------------------------ Store

  Future<void> _initStore() async {
    try {
      if (!await _iap.isAvailable()) return;
      _purchaseSub = _iap.purchaseStream.listen(
        _onPurchases,
        onError: (Object e) => _setMessage('Aankoop mislukt. Probeer het later opnieuw.'),
      );
      final resp = await _iap.queryProductDetails({kRemoveAdsProductId});
      _product = resp.productDetails.firstOrNull;
      notifyListeners();
      // Google Play restores silently, so a reinstall gets the purchase
      // back automatically. (On iOS restore can prompt for the Apple ID
      // password, so there it only happens from the "Herstel" button.)
      if (Platform.isAndroid && !adsRemoved) {
        await _iap.restorePurchases();
      }
    } catch (e) {
      debugPrint('IAP init failed: $e');
    }
  }

  bool _restoring = false;
  bool _restoredSomething = false;

  Future<void> _onPurchases(List<PurchaseDetails> purchases) async {
    for (final p in purchases) {
      if (p.productID != kRemoveAdsProductId) continue;
      switch (p.status) {
        case PurchaseStatus.purchased:
        case PurchaseStatus.restored:
          _restoredSomething = true;
          await _prefs.setBool(_kAdsRemoved, true);
          setAdsRemoved(true);
          _disposeAd();
          _setBusy(false);
        case PurchaseStatus.error:
          _setMessage('Aankoop mislukt. Probeer het later opnieuw.');
          _setBusy(false);
        case PurchaseStatus.canceled:
          _setBusy(false);
        case PurchaseStatus.pending:
          _setBusy(true);
      }
      if (p.pendingCompletePurchase) {
        await _iap.completePurchase(p);
      }
    }
  }

  @override
  bool registerGameEndAndShouldOffer() {
    if (adsRemoved) return false;
    final n = (_prefs.getInt(_kGamesEnded) ?? 0) + 1;
    _prefs.setInt(_kGamesEnded, n);
    return canPurchase && (n - 1) % kUpsellEvery == 0;
  }

  @override
  Future<void> buyRemoveAds() async {
    final product = _product;
    if (product == null || _busy || adsRemoved) return;
    _message = null;
    _setBusy(true);
    try {
      await _iap.buyNonConsumable(
        purchaseParam: PurchaseParam(productDetails: product),
      );
    } catch (e) {
      _setMessage('Aankoop kon niet worden gestart.');
      _setBusy(false);
    }
  }

  @override
  Future<void> restorePurchases() async {
    if (_busy || _restoring) return;
    _message = null;
    _restoring = true;
    _restoredSomething = false;
    _setBusy(true);
    try {
      await _iap.restorePurchases();
      // Restored purchases arrive on the stream shortly after.
      await Future<void>.delayed(const Duration(seconds: 3));
      if (!_restoredSomething && !adsRemoved) {
        _setMessage('Geen eerdere aankoop gevonden voor dit account.');
      }
    } catch (e) {
      _setMessage('Herstellen mislukt. Probeer het later opnieuw.');
    } finally {
      _restoring = false;
      _setBusy(false);
    }
  }

  void _setBusy(bool v) {
    if (_busy == v) return;
    _busy = v;
    notifyListeners();
  }

  void _setMessage(String m) {
    _message = m;
    notifyListeners();
  }

  @override
  void clearMessage() {
    if (_message == null) return;
    _message = null;
    notifyListeners();
  }

  // -------------------------------------------------------------------- Ads

  Future<void> _initAds() async {
    try {
      // No ads configured for this build, or already bought: no consent
      // message, no tracking prompt, no ad SDK.
      if (_unitId == null || adsRemoved) return;
      // GDPR/EU consent (Google UMP). Required before requesting ads in
      // the EEA; elsewhere it completes without showing anything.
      await _gatherConsent();
      // iOS: ask for tracking permission (personalised ads) after the
      // consent message, as Apple requires before using the IDFA.
      if (Platform.isIOS) {
        try {
          final status =
              await AppTrackingTransparency.trackingAuthorizationStatus;
          if (status == TrackingStatus.notDetermined) {
            await AppTrackingTransparency.requestTrackingAuthorization();
          }
        } catch (_) {}
      }
      if (adsRemoved) return;
      if (!await ConsentInformation.instance.canRequestAds()) return;
      await MobileAds.instance.initialize();
      _adsReady = true;
      _loadAd();
    } catch (e) {
      debugPrint('Ads init failed: $e');
    }
  }

  Future<void> _gatherConsent() {
    final done = Completer<void>();
    ConsentInformation.instance.requestConsentInfoUpdate(
      ConsentRequestParameters(),
      () async {
        await ConsentForm.loadAndShowConsentFormIfRequired((_) {});
        await _refreshPrivacyOptions();
        if (!done.isCompleted) done.complete();
      },
      (_) {
        if (!done.isCompleted) done.complete();
      },
    );
    return done.future.timeout(const Duration(seconds: 30), onTimeout: () {});
  }

  Future<void> _refreshPrivacyOptions() async {
    final status =
        await ConsentInformation.instance.getPrivacyOptionsRequirementStatus();
    _privacyOptionsRequired =
        status == PrivacyOptionsRequirementStatus.required;
    notifyListeners();
  }

  @override
  Future<void> showPrivacyOptions() async {
    try {
      await ConsentForm.showPrivacyOptionsForm((_) {});
      // Consent may have just been given: start ads if they weren't yet.
      if (!_adsReady && !adsRemoved && _unitId != null &&
          await ConsentInformation.instance.canRequestAds()) {
        await MobileAds.instance.initialize();
        _adsReady = true;
        _loadAd();
      }
    } catch (e) {
      debugPrint('Privacy options failed: $e');
    }
  }

  void _loadAd() {
    final unitId = _unitId;
    if (!_adsReady || adsRemoved || unitId == null) return;
    if (_interstitial != null || _loadingAd) return;
    _loadingAd = true;
    InterstitialAd.load(
      adUnitId: unitId,
      request: const AdRequest(),
      adLoadCallback: InterstitialAdLoadCallback(
        onAdLoaded: (ad) {
          _loadingAd = false;
          _interstitial = ad;
        },
        onAdFailedToLoad: (err) {
          _loadingAd = false;
          debugPrint('Interstitial failed to load: $err');
          // Try again later; the next game end will simply skip the ad.
          Future.delayed(const Duration(seconds: 60), _loadAd);
        },
      ),
    );
  }

  void _disposeAd() {
    _interstitial?.dispose();
    _interstitial = null;
  }

  @override
  Future<void> showAfterGameAd() async {
    final ad = _interstitial;
    if (adsRemoved || ad == null) {
      _loadAd();
      return;
    }
    _interstitial = null;
    final closed = Completer<void>();
    void finish() {
      if (!closed.isCompleted) closed.complete();
      _loadAd(); // preload the next one
    }

    ad.fullScreenContentCallback = FullScreenContentCallback(
      onAdDismissedFullScreenContent: (ad) {
        ad.dispose();
        finish();
      },
      onAdFailedToShowFullScreenContent: (ad, err) {
        ad.dispose();
        finish();
      },
    );
    try {
      await ad.show();
    } catch (_) {
      finish();
    }
    return closed.future;
  }

  @override
  void dispose() {
    _purchaseSub?.cancel();
    _disposeAd();
    super.dispose();
  }
}
