import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:liste/core/utils/app_images.dart';
import 'package:liste/core/utils/app_texts.dart';
import 'package:liste/core/utils/store_launcher.dart';
import 'package:liste/core/utils/toasts.dart';
import 'package:liste/screens/listener_flow/user_home_tab/presentation/screens/widgets/home_page_theme.dart';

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
              onTap: () => _open(openReminderyOnPlayStore),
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
              onTap: () => _open(openPocketlyOnPlayStore),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _open(Future<bool> Function() launcher) async {
    HapticFeedback.lightImpact();
    final opened = await launcher();
    if (!opened) {
      Toasts.displayToast(AppTexts.joyBannerOpenFailed);
    }
  }
}

/// Kept for older imports; prefers the side-by-side sister apps row.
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
