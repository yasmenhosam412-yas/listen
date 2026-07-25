import 'package:flutter/material.dart';
import 'package:liste/core/utils/app_colors.dart';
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
          color: AppColors.primary2,
          isActive: selectedEffects.contains("e_volume:max,e_volume:10"),
          onTap: () => onToggleEffect("e_volume:max,e_volume:10"),
        ),
        MixerCard(
          icon: Icons.record_voice_over_rounded,
          title: AppTexts.radioDeep,
          color: const Color(0xFFE67E22),
          isActive: selectedEffects.contains("e_pitch:-8,e_volume:30"),
          onTap: () => onToggleEffect("e_pitch:-8,e_volume:30"),
        ),
        MixerCard(
          icon: Icons.bolt_rounded,
          title: AppTexts.dynamicPace,
          color: const Color(0xFFD4A017),
          isActive: selectedEffects.contains("e_accelerate:5"),
          onTap: () => onToggleEffect("e_accelerate:5"),
        ),
        MixerCard(
          icon: Icons.waves_rounded,
          title: AppTexts.proStudioReverb,
          color: const Color(0xFF2A9D8F),
          isActive: selectedEffects.contains("e_echo:20"),
          onTap: () => onToggleEffect("e_echo:20"),
        ),
      ],
    );
  }
}

class MixerCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final Color color;
  final bool isActive;
  final VoidCallback onTap;

  const MixerCard({
    super.key,
    required this.icon,
    required this.title,
    required this.color,
    required this.isActive,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: isActive ? color : HomePageTheme.surface,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: isActive ? color : HomePageTheme.hairline,
            width: 1.2,
          ),
          boxShadow: isActive
              ? [
                  BoxShadow(
                    color: color.withValues(alpha: 0.28),
                    blurRadius: 14,
                    offset: const Offset(0, 6),
                  ),
                ]
              : HomePageTheme.cardShadow,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: isActive
                    ? Colors.white.withValues(alpha: 0.2)
                    : color.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(
                icon,
                color: isActive ? Colors.white : color,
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
                      color: isActive
                          ? Colors.white
                          : HomePageTheme.inkPrimary,
                      fontSize: 12,
                    ),
                  ),
                ),
                Icon(
                  isActive
                      ? Icons.check_circle_rounded
                      : Icons.add_circle_outline_rounded,
                  color: isActive
                      ? Colors.white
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
