import 'dart:async';
import 'dart:developer' as developer;

import 'package:flutter/foundation.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

class AdService {
  AdService._();

  static final AdService instance = AdService._();

  static const _testInterstitialAdUnitId =
      'ca-app-pub-3940256099942544/1033173712';
  static const _releaseInterstitialAdUnitId =
      'ca-app-pub-1179508842519286/3439398469';

  InterstitialAd? _interstitialAd;
  Future<void>? _initialization;
  bool _adsCanBeRequested = false;
  bool _adsInitialized = false;
  bool _privacyOptionsRequired = false;
  bool _loadingAd = false;

  Future<void> initialize() => _initialization ??= _initializeWithConsent();

  Future<void> _initializeWithConsent() async {
    if (defaultTargetPlatform != TargetPlatform.android) return;

    final consentFlowCompleted = Completer<void>();
    void completeConsentFlow() {
      if (!consentFlowCompleted.isCompleted) {
        consentFlowCompleted.complete();
      }
    }

    ConsentInformation.instance.requestConsentInfoUpdate(
      ConsentRequestParameters(),
      () async {
        try {
          await ConsentForm.loadAndShowConsentFormIfRequired((error) {
            if (error != null) {
              developer.log(
                'No se pudo mostrar el formulario de consentimiento de anuncios.',
                error: error,
              );
            }
          });
        } catch (error, stackTrace) {
          developer.log(
            'Falló la carga del formulario de consentimiento de anuncios.',
            error: error,
            stackTrace: stackTrace,
          );
        }
        await _updateConsentAndLoadAd();
        completeConsentFlow();
      },
      (error) async {
        developer.log(
          'No se pudo actualizar el consentimiento de anuncios.',
          error: error,
        );
        await _updateConsentAndLoadAd();
        completeConsentFlow();
      },
    );

    await consentFlowCompleted.future;
  }

  Future<void> _updateConsentAndLoadAd() async {
    try {
      _adsCanBeRequested = await ConsentInformation.instance.canRequestAds();
      _privacyOptionsRequired =
          await ConsentInformation.instance
              .getPrivacyOptionsRequirementStatus() ==
          PrivacyOptionsRequirementStatus.required;

      if (!_adsCanBeRequested) {
        final ad = _interstitialAd;
        _interstitialAd = null;
        if (ad != null) await _disposeAd(ad);
        return;
      }

      if (!_adsInitialized) {
        await MobileAds.instance.initialize();
        _adsInitialized = true;
      }
      _loadInterstitialAd();
    } catch (error, stackTrace) {
      developer.log(
        'No se pudo inicializar la publicidad.',
        error: error,
        stackTrace: stackTrace,
      );
    }
  }

  Future<bool> get privacyOptionsRequired async {
    await initialize();
    return _privacyOptionsRequired;
  }

  Future<void> showPrivacyOptions() async {
    await initialize();
    if (!_privacyOptionsRequired) return;

    try {
      await ConsentForm.showPrivacyOptionsForm((error) {
        if (error != null) {
          developer.log(
            'No se pudieron abrir las opciones de privacidad de anuncios.',
            error: error,
          );
        }
      });
      await _updateConsentAndLoadAd();
    } catch (error, stackTrace) {
      developer.log(
        'Falló la presentación de las opciones de privacidad de anuncios.',
        error: error,
        stackTrace: stackTrace,
      );
    }
  }

  Future<void> showInterstitialForRetry() async {
    if (!_adsCanBeRequested) return;

    final ad = _interstitialAd;
    if (ad == null) {
      _loadInterstitialAd();
      return;
    }

    _interstitialAd = null;
    final adClosed = Completer<void>();
    var finished = false;

    void finish() {
      if (finished) return;
      finished = true;
      unawaited(_disposeAd(ad));
      _loadInterstitialAd();
      adClosed.complete();
    }

    ad.fullScreenContentCallback = FullScreenContentCallback(
      onAdDismissedFullScreenContent: (_) => finish(),
      onAdFailedToShowFullScreenContent: (_, error) {
        developer.log(
          'No se pudo mostrar el anuncio intersticial.',
          error: error,
        );
        finish();
      },
    );

    try {
      await ad.show();
      await adClosed.future;
    } catch (error, stackTrace) {
      developer.log(
        'Falló la presentación del anuncio intersticial.',
        error: error,
        stackTrace: stackTrace,
      );
      finish();
      await adClosed.future;
    }
  }

  void _loadInterstitialAd() {
    if (!_adsInitialized ||
        !_adsCanBeRequested ||
        _loadingAd ||
        _interstitialAd != null) {
      return;
    }

    _loadingAd = true;
    InterstitialAd.load(
      adUnitId: kDebugMode
          ? _testInterstitialAdUnitId
          : _releaseInterstitialAdUnitId,
      request: const AdRequest(),
      adLoadCallback: InterstitialAdLoadCallback(
        onAdLoaded: (ad) {
          _loadingAd = false;
          if (!_adsCanBeRequested) {
            unawaited(_disposeAd(ad));
            return;
          }
          _interstitialAd = ad;
        },
        onAdFailedToLoad: (error) {
          _loadingAd = false;
          developer.log(
            'No se pudo cargar el anuncio intersticial.',
            error: error,
          );
        },
      ),
    );
  }

  Future<void> _disposeAd(Ad ad) async {
    try {
      await ad.dispose();
    } catch (error, stackTrace) {
      developer.log(
        'No se pudo liberar el anuncio intersticial.',
        error: error,
        stackTrace: stackTrace,
      );
    }
  }
}
