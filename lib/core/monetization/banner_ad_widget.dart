import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import 'package:liste/core/monetization/monetization_config.dart';
import 'package:liste/core/monetization/premium_cubit.dart';
import 'package:liste/core/monetization/premium_state.dart';
import 'package:liste/screens/listener_flow/user_home_tab/presentation/screens/widgets/home_page_theme.dart';

class HomeBannerAd extends StatefulWidget {
  const HomeBannerAd({super.key});

  @override
  State<HomeBannerAd> createState() => _HomeBannerAdState();
}

class _HomeBannerAdState extends State<HomeBannerAd> {
  BannerAd? _banner;
  bool _loaded = false;
  bool _loadStarted = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_loadStarted) return;
    if (context.read<PremiumCubit>().state.isPremium) return;
    _loadStarted = true;
    _loadAd();
  }

  Future<void> _loadAd() async {
    if (!MonetizationConfig.adsSupported) return;
    final width = MediaQuery.sizeOf(context).width.truncate();
    AdSize? size;
    try {
      size = await AdSize.getLargeAnchoredAdaptiveBannerAdSize(
        width,
      );
    } catch (_) {
      size = AdSize.banner;
    }
    if (!mounted) return;
    size ??= AdSize.banner;

    final banner = BannerAd(
      adUnitId: MonetizationConfig.bannerAdUnitId,
      size: size,
      request: const AdRequest(),
      listener: BannerAdListener(
        onAdLoaded: (ad) {
          if (!mounted) {
            ad.dispose();
            return;
          }
          setState(() => _loaded = true);
        },
        onAdFailedToLoad: (ad, error) {
          ad.dispose();
          if (mounted) {
            setState(() {
              _banner = null;
              _loaded = false;
            });
          }
        },
      ),
    );
    _banner = banner;
    await banner.load();
  }

  @override
  void dispose() {
    _banner?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<PremiumCubit, PremiumState>(
      listenWhen: (prev, next) => prev.isPremium != next.isPremium,
      listener: (context, state) {
        if (state.isPremium) {
          _banner?.dispose();
          _banner = null;
          if (_loaded) setState(() => _loaded = false);
        } else if (_banner == null && !_loadStarted) {
          _loadStarted = true;
          _loadAd();
        }
      },
      builder: (context, state) {
        if (state.isPremium || !_loaded || _banner == null) {
          return const SizedBox.shrink();
        }
        return Padding(
          padding: const EdgeInsets.fromLTRB(12, 8, 12, 4),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: ColoredBox(
              color: HomePageTheme.surface,
              child: SizedBox(
                width: _banner!.size.width.toDouble(),
                height: _banner!.size.height.toDouble(),
                child: AdWidget(ad: _banner!),
              ),
            ),
          ),
        );
      },
    );
  }
}
