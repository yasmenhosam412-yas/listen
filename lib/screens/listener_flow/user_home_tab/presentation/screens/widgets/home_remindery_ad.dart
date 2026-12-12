import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:liste/core/utils/ad_click_store.dart';
import 'package:liste/core/utils/app_images.dart';
import 'package:liste/core/utils/app_texts.dart';
import 'package:liste/core/utils/store_launcher.dart';
import 'package:liste/core/utils/toasts.dart';
import 'package:liste/screens/listener_flow/user_home_tab/presentation/screens/widgets/home_page_theme.dart';

Future<void> _openStore(String adId, Future<bool> Function() launcher) async {
  HapticFeedback.lightImpact();
  unawaited(AdClickStore.record(adId));
  final opened = await launcher();
  if (!opened) {
    Toasts.displayToast(AppTexts.joyBannerOpenFailed);
  }
}

class _AppBanner {
  const _AppBanner({
    required this.iconPath,
    required this.title,
    required this.subtitle,
    required this.cta,
    required this.accent,
    required this.wash,
    required this.washDark,
    required this.onTap,
  });

  final String iconPath;
  final String title;
  final String subtitle;
  final String cta;
  final Color accent;
  final Color wash;
  final Color washDark;
  final VoidCallback onTap;
}

/// Playo, Remindery, and Pockio as one banner carousel.
class HomeAppsBannerCarousel extends StatefulWidget {
  const HomeAppsBannerCarousel({super.key});

  @override
  State<HomeAppsBannerCarousel> createState() => _HomeAppsBannerCarouselState();
}

class _HomeAppsBannerCarouselState extends State<HomeAppsBannerCarousel> {
  final _page = PageController(viewportFraction: 0.9);
  Timer? _timer;
  int _index = 0;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 4), (_) {
      if (!mounted || !_page.hasClients) return;
      final next = (_index + 1) % 3;
      _page.animateToPage(
        next,
        duration: const Duration(milliseconds: 480),
        curve: Curves.easeOutCubic,
      );
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    _page.dispose();
    super.dispose();
  }

  List<_AppBanner> _banners() {
    return [
      _AppBanner(
        iconPath: AppImages.playoAppIcon,
        title: AppTexts.playoBannerTitle,
        subtitle: AppTexts.playoBannerSubtitle,
        cta: AppTexts.playoBannerCta,
        accent: const Color(0xFF1493C9),
        wash: const Color(0xFFD9F1FB),
        washDark: const Color(0xFF143044),
        onTap: () => _openStore(AdClickStore.playo, openPlayoOnPlayStore),
      ),
      _AppBanner(
        iconPath: AppImages.reminderyAppIcon,
        title: AppTexts.reminderyBannerTitle,
        subtitle: AppTexts.reminderyBannerSubtitle,
        cta: AppTexts.reminderyBannerCta,
        accent: const Color(0xFF3B82F6),
        wash: const Color(0xFFE4F0FF),
        washDark: const Color(0xFF1A2C4A),
        onTap: () =>
            _openStore(AdClickStore.remindery, openReminderyOnPlayStore),
      ),
      _AppBanner(
        iconPath: AppImages.pocketlyAppIcon,
        title: AppTexts.pocketlyBannerTitle,
        subtitle: AppTexts.pocketlyBannerSubtitle,
        cta: AppTexts.pocketlyBannerCta,
        accent: const Color(0xFFE07A4A),
        wash: const Color(0xFFFDE8DF),
        washDark: const Color(0xFF3A261E),
        onTap: () => _openStore(AdClickStore.pocketly, openPocketlyOnPlayStore),
      ),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final banners = _banners();
    final accent = banners[_index].accent;
    return Padding(
      padding: const EdgeInsets.only(top: 12, bottom: 2),
      child: Column(
        children: [
          SizedBox(
            height: 132,
            child: PageView.builder(
              controller: _page,
              itemCount: banners.length,
              onPageChanged: (index) => setState(() => _index = index),
              itemBuilder: (context, index) {
                return _BannerCard(banner: banners[index]);
              },
            ),
          ),
          const SizedBox(height: 10),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              for (var i = 0; i < banners.length; i++)
                AnimatedContainer(
                  duration: const Duration(milliseconds: 240),
                  curve: Curves.easeOutCubic,
                  margin: const EdgeInsets.symmetric(horizontal: 3),
                  width: i == _index ? 22 : 7,
                  height: 4,
                  decoration: BoxDecoration(
                    color: i == _index
                        ? accent
                        : HomePageTheme.inkMuted.withValues(alpha: 0.35),
                    borderRadius: BorderRadius.circular(99),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _BannerCard extends StatelessWidget {
  const _BannerCard({required this.banner});

  final _AppBanner banner;

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final ink = HomePageTheme.inkPrimary;
    final muted = HomePageTheme.inkMuted;
    final rtl = Directionality.of(context) == TextDirection.rtl;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 6),
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(22),
          boxShadow: HomePageTheme.cardShadow,
        ),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            borderRadius: BorderRadius.circular(22),
            onTap: banner.onTap,
            child: Ink(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(22),
                border: Border.all(color: HomePageTheme.hairline),
                gradient: LinearGradient(
                  begin: AlignmentDirectional.centerStart,
                  end: AlignmentDirectional.centerEnd,
                  colors: [
                    dark ? banner.washDark : banner.wash,
                    HomePageTheme.surface,
                  ],
                  stops: const [0.0, 0.55],
                ),
              ),
              child: Padding(
                padding: const EdgeInsetsDirectional.fromSTEB(12, 12, 14, 12),
                child: Row(
                  children: [
                    Container(
                      width: 76,
                      height: 76,
                      decoration: BoxDecoration(
                        color: dark
                            ? const Color(0xFF12100E)
                            : Colors.white,
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(
                          color: banner.accent.withValues(alpha: 0.28),
                        ),
                      ),
                      padding: const EdgeInsets.all(6),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(12),
                        child: Image.asset(
                          banner.iconPath,
                          fit: BoxFit.contain,
                        ),
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  banner.title,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    color: ink,
                                    fontSize: 18,
                                    fontWeight: FontWeight.w800,
                                    letterSpacing: -0.2,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 6,
                                  vertical: 2,
                                ),
                                decoration: BoxDecoration(
                                  color: banner.accent.withValues(alpha: 0.14),
                                  borderRadius: BorderRadius.circular(6),
                                ),
                                child: Text(
                                  AppTexts.reminderyBannerAd,
                                  style: TextStyle(
                                    color: banner.accent,
                                    fontSize: 10,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 4),
                          Text(
                            banner.subtitle,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: muted,
                              fontSize: 12.5,
                              height: 1.25,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                banner.cta,
                                style: TextStyle(
                                  color: banner.accent,
                                  fontSize: 13,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              const SizedBox(width: 2),
                              Icon(
                                rtl
                                    ? Icons.arrow_back_rounded
                                    : Icons.arrow_forward_rounded,
                                size: 16,
                                color: banner.accent,
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
