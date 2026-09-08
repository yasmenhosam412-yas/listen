import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import 'package:liste/core/monetization/ads_service.dart';
import 'package:liste/core/monetization/monetization_config.dart';
import 'package:liste/core/monetization/premium_cubit.dart';
import 'package:liste/core/monetization/premium_state.dart';
import 'package:liste/screens/listener_flow/user_home_tab/presentation/screens/widgets/home_page_theme.dart';

/// Home banner. Hidden for Premium and when the ad fails to load.
class BannerAdWidget extends StatefulWidget {
  const BannerAdWidget({super.key});

  @override
  State<BannerAdWidget> createState() => _BannerAdWidgetState();
}

typedef HomeBannerAd = BannerAdWidget;

class _BannerAdWidgetState extends State<BannerAdWidget> {
  BannerAd? _banner;
  bool _loaded = false;
  bool _loadStarted = false;
  int _failCount = 0;

  static const _horizontalPadding = 12.0;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_loadStarted || _loaded) return;
    if (context.read<PremiumCubit>().state.isPremium) return;
    _startLoad();
  }

  void _startLoad() {
    if (_loadStarted || !MonetizationConfig.adsSupported) return;
    _loadStarted = true;
    _loadAd();
  }

  Future<void> _loadAd() async {
    final premiumCubit = context.read<PremiumCubit>();
    await AdsService.instance.init();
    if (!mounted) return;
    if (premiumCubit.state.isPremium) {
      _loadStarted = false;
      return;
    }

    _banner?.dispose();
    _banner = null;

    final banner = BannerAd(
      adUnitId: MonetizationConfig.bannerAdUnitId,
      size: AdSize.banner,
      request: const AdRequest(),
      listener: BannerAdListener(
        onAdLoaded: (ad) {
          if (!mounted) {
            ad.dispose();
            return;
          }
          if (kDebugMode) debugPrint('Banner ad loaded');
          setState(() {
            _loaded = true;
            _failCount = 0;
          });
        },
        onAdFailedToLoad: (ad, error) {
          if (kDebugMode) {
            debugPrint('Banner ad failed to load: $error');
          }
          ad.dispose();
          _banner = null;
          _loaded = false;
          _loadStarted = false;
          _failCount += 1;
          if (mounted) setState(() {});
          if (_failCount < 3 && mounted) {
            Future<void>.delayed(const Duration(seconds: 2), () {
              if (!mounted || _loaded || _loadStarted) return;
              if (premiumCubit.state.isPremium) return;
              _startLoad();
            });
          }
        },
      ),
    );
    _banner = banner;
    await banner.load();
  }

  void _disposeBanner() {
    _banner?.dispose();
    _banner = null;
    _loaded = false;
    _loadStarted = false;
  }

  @override
  void dispose() {
    _banner?.dispose();
    _banner = null;
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<PremiumCubit, PremiumState>(
      listenWhen: (prev, next) => prev.isPremium != next.isPremium,
      listener: (context, state) {
        if (state.isPremium) {
          _disposeBanner();
          setState(() {});
          return;
        }
        if (!_loaded && !_loadStarted) {
          _startLoad();
        }
      },
      builder: (context, state) {
        if (state.isPremium || !_loaded || _banner == null) {
          return const SizedBox.shrink();
        }
        return ColoredBox(
          color: HomePageTheme.canvas,
          child: SafeArea(
            top: false,
            bottom: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(
                _horizontalPadding,
                6,
                _horizontalPadding,
                6,
              ),
              child: Center(
                child: SizedBox(
                  width: AdSize.banner.width.toDouble(),
                  height: AdSize.banner.height.toDouble(),
                  child: AdWidget(ad: _banner!),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
