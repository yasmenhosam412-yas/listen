import 'package:flutter/material.dart';
import 'package:liste/core/monetization/monetization_config.dart';
import 'package:liste/core/monetization/premium_access.dart';
import 'package:liste/core/utils/app_texts.dart';
import 'package:liste/screens/listener_flow/user_home_tab/presentation/screens/widgets/home_page_theme.dart';

class StudioMixer extends StatelessWidget {
  final List<String> selectedEffects;
  final Function(String) onToggleEffect;

  const StudioMixer({
    super.key,
    required this.selectedEffects,
    required this.onToggleEffect,
  });

  @override
  Widget build(BuildContext context) {
    final premium = PremiumAccess.unlocksNonCore(context);
    return GridView.count(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      crossAxisCount: 2,
      mainAxisSpacing: 12,
      crossAxisSpacing: 12,
      childAspectRatio: 1.35,
      children: [
        MixerCard(
          icon: Icons.graphic_eq_rounded,
          title: AppTexts.clarityBoost,
          isActive: selectedEffects.contains(
            MonetizationConfig.studioEffectClarity,
          ),
          locked: !premium,
          onTap: () {
            if (!PremiumAccess.guard(
              context,
              toast: AppTexts.premiumMixerLocked,
            )) {
              return;
            }
            onToggleEffect(MonetizationConfig.studioEffectClarity);
          },
        ),
        MixerCard(
          icon: Icons.record_voice_over_rounded,
          title: AppTexts.radioDeep,
          isActive: selectedEffects.contains(
            MonetizationConfig.studioEffectRadio,
          ),
          locked: !premium,
          onTap: () {
            if (!PremiumAccess.guard(
              context,
              toast: AppTexts.premiumMixerLocked,
            )) {
              return;
            }
            onToggleEffect(MonetizationConfig.studioEffectRadio);
          },
        ),
        MixerCard(
          icon: Icons.bolt_rounded,
          title: AppTexts.dynamicPace,
          isActive: selectedEffects.contains(
            MonetizationConfig.studioEffectPace,
          ),
          locked: !premium,
          onTap: () {
            if (!PremiumAccess.guard(
              context,
              toast: AppTexts.premiumMixerLocked,
            )) {
              return;
            }
            onToggleEffect(MonetizationConfig.studioEffectPace);
          },
        ),
        MixerCard(
          icon: Icons.waves_rounded,
          title: AppTexts.proStudioReverb,
          isActive: selectedEffects.contains(
            MonetizationConfig.studioEffectReverb,
          ),
          locked: !premium,
          onTap: () {
            if (!PremiumAccess.guard(
              context,
              toast: AppTexts.premiumMixerLocked,
            )) {
              return;
            }
            onToggleEffect(MonetizationConfig.studioEffectReverb);
          },
        ),
      ],
    );
  }
}

class MixerCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final bool isActive;
  final VoidCallback onTap;
  final bool locked;

  const MixerCard({
    super.key,
    required this.icon,
    required this.title,
    required this.isActive,
    required this.onTap,
    this.locked = false,
  });

  @override
  Widget build(BuildContext context) {
    final bg = isActive ? HomePageTheme.inkPrimary : HomePageTheme.surface;
    final fg = isActive ? HomePageTheme.canvas : HomePageTheme.inkPrimary;
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(HomePageTheme.radiusLg),
          border: Border.all(
            color: isActive ? HomePageTheme.inkPrimary : HomePageTheme.hairline,
          ),
          boxShadow: HomePageTheme.cardShadow,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: isActive
                    ? HomePageTheme.canvas.withValues(alpha: 0.16)
                    : HomePageTheme.surfaceMuted,
                borderRadius: BorderRadius.circular(HomePageTheme.radiusSm),
              ),
              child: Icon(
                locked ? Icons.lock_rounded : icon,
                color: fg,
                size: 20,
              ),
            ),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Text(
                    title,
                    style: TextStyle(
                      fontWeight: FontWeight.w800,
                      color: fg,
                      fontSize: 12,
                    ),
                  ),
                ),
                Icon(
                  locked
                      ? Icons.lock_outline_rounded
                      : isActive
                          ? Icons.check_circle_rounded
                          : Icons.add_circle_outline_rounded,
                  color: isActive
                      ? HomePageTheme.canvas
                      : HomePageTheme.inkMuted.withValues(alpha: 0.5),
                  size: 16,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
