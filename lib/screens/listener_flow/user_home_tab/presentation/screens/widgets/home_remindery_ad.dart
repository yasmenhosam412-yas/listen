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

/// PLAYO promo shown at the top of the listener home feed.
class HomePlayoAd extends StatelessWidget {
  const HomePlayoAd({super.key});

  static const Color _navy = Color(0xFF0B1524);
  static const Color _cyan = Color(0xFF3DDCFF);
  static const Color _lime = Color(0xFFC6F135);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
      child: Material(
        color: _navy,
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: () => _openStore(AdClickStore.playo, openPlayoOnPlayStore),
          child: Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: _cyan.withValues(alpha: 0.45)),
            ),
            padding: const EdgeInsets.fromLTRB(12, 12, 12, 12),
            child: Row(
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: Image.asset(
                    AppImages.playoAppIcon,
                    width: 52,
                    height: 52,
                    fit: BoxFit.cover,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Flexible(
                            child: Text(
                              AppTexts.playoBannerTitle,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w800,
                                color: Colors.white,
                              ),
                            ),
                          ),
                          const SizedBox(width: 6),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 5,
                              vertical: 1,
                            ),
                            decoration: BoxDecoration(
                              color: _cyan.withValues(alpha: 0.16),
                              borderRadius: BorderRadius.circular(4),
                            ),
                            child: Text(
                              AppTexts.reminderyBannerAd,
                              style: const TextStyle(
                                fontSize: 9,
                                fontWeight: FontWeight.w700,
                                color: _cyan,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        AppTexts.playoBannerSubtitle,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 12,
                          height: 1.25,
                          color: Colors.white.withValues(alpha: 0.78),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: _lime,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    AppTexts.playoBannerCta,
                    style: const TextStyle(
                      color: _navy,
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Side-by-side cross-promos for Remindery and Pocketly on the home feed.
class HomeSisterAppsAd extends StatelessWidget {
  const HomeSisterAppsAd({super.key});

  static const Color _remindery = Color(0xFF4A9FD4);
  static const Color _reminderyDark = Color(0xFF2B6CB0);
  static const Color _pocketly = Color(0xFF2A9D8F);
  static const Color _pocketlyDark = Color(0xFF1B6B61);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 6, 12, 2),
      child: Row(
        children: [
          Expanded(
            child: _AppPromoCard(
              iconPath: AppImages.reminderyAppIcon,
              title: AppTexts.reminderyBannerTitle,
              subtitle: AppTexts.reminderyBannerSubtitle,
              cta: AppTexts.reminderyBannerCta,
              adLabel: AppTexts.reminderyBannerAd,
              accent: _remindery,
              accentDark: _reminderyDark,
              onTap: () => _openStore(AdClickStore.remindery, openReminderyOnPlayStore),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: _AppPromoCard(
              iconPath: AppImages.pocketlyAppIcon,
              title: AppTexts.pocketlyBannerTitle,
              subtitle: AppTexts.pocketlyBannerSubtitle,
              cta: AppTexts.pocketlyBannerCta,
              adLabel: AppTexts.reminderyBannerAd,
              accent: _pocketly,
              accentDark: _pocketlyDark,
              onTap: () => _openStore(AdClickStore.pocketly, openPocketlyOnPlayStore),
            ),
          ),
        ],
      ),
    );
  }
}

/// Kept for older imports; shows the Remindery and Pocketly row.
class HomeReminderyAd extends StatelessWidget {
  const HomeReminderyAd({super.key});

  @override
  Widget build(BuildContext context) => const HomeSisterAppsAd();
}

class _AppPromoCard extends StatelessWidget {
  const _AppPromoCard({
    required this.iconPath,
    required this.title,
    required this.subtitle,
    required this.cta,
    required this.adLabel,
    required this.accent,
    required this.accentDark,
    required this.onTap,
  });

  final String iconPath;
  final String title;
  final String subtitle;
  final String cta;
  final String adLabel;
  final Color accent;
  final Color accentDark;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: HomePageTheme.surface,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: accent.withValues(alpha: 0.28)),
          ),
          padding: const EdgeInsets.fromLTRB(8, 8, 8, 8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(9),
                    child: Image.asset(
                      iconPath,
                      width: 32,
                      height: 32,
                      fit: BoxFit.cover,
                    ),
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                        color: HomePageTheme.inkPrimary,
                      ),
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 4,
                      vertical: 1,
                    ),
                    decoration: BoxDecoration(
                      color: accent.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: Text(
                      adLabel,
                      style: TextStyle(
                        fontSize: 8,
                        fontWeight: FontWeight.w700,
                        color: accentDark.withValues(alpha: 0.9),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                subtitle,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 10,
                  height: 1.25,
                  color: HomePageTheme.inkMuted,
                ),
              ),
              const SizedBox(height: 8),
              Align(
                alignment: AlignmentDirectional.centerEnd,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: accent,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    cta,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 10,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
