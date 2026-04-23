import 'package:flutter/material.dart';
import 'package:liste/core/utils/app_colors.dart';
import 'package:liste/core/utils/app_texts.dart';

class StudioMixer extends StatelessWidget {
  final List<String> selectedEffects;
  final Function(String) onToggleEffect;
  final VoidCallback onMagicMontage;

  const StudioMixer({
    super.key,
    required this.selectedEffects,
    required this.onToggleEffect,
    required this.onMagicMontage,
  });

  @override
  Widget build(BuildContext context) {
    return GridView.count(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      crossAxisCount: 2,
      mainAxisSpacing: 12,
      crossAxisSpacing: 12,
      childAspectRatio: 1.3,
      children: [
        MixerCard(
          icon: Icons.graphic_eq,
          title: AppTexts.clarityBoost,
          fx: "e_volume:max,e_volume:10",
          color: Colors.blue,
          isActive: selectedEffects.contains("e_volume:max,e_volume:10"),
          onTap: () => onToggleEffect("e_volume:max,e_volume:10"),
        ),
        MixerCard(
          icon: Icons.record_voice_over,
          title: AppTexts.radioDeep,
          fx: "e_pitch:-8,e_volume:30",
          color: Colors.deepOrange,
          isActive: selectedEffects.contains("e_pitch:-8,e_volume:30"),
          onTap: () => onToggleEffect("e_pitch:-8,e_volume:30"),
        ),
        MixerCard(
          icon: Icons.bolt,
          title: AppTexts.dynamicPace,
          fx: "e_accelerate:5",
          color: Colors.amber[700]!,
          isActive: selectedEffects.contains("e_accelerate:5"),
          onTap: () => onToggleEffect("e_accelerate:5"),
        ),
        MixerCard(
          icon: Icons.waves,
          title: AppTexts.proStudioReverb,
          fx: "e_echo:20",
          color: Colors.purple,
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
  final String fx;
  final Color color;
  final bool isActive;
  final VoidCallback onTap;

  const MixerCard({
    super.key,
    required this.icon,
    required this.title,
    required this.fx,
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
          color: isActive ? color : Colors.white,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(
            color: isActive ? color : Colors.grey[200]!,
            width: 1.5,
          ),
          boxShadow: [
            if (isActive)
              BoxShadow(
                color: color.withValues(alpha: 0.3),
                blurRadius: 12,
                offset: const Offset(0, 6),
              )
            else
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.02),
                blurRadius: 4,
                offset: const Offset(0, 2),
              ),
          ],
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
                    : color.withValues(alpha: 0.1),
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
                      fontWeight: FontWeight.w900,
                      color: isActive ? Colors.white : AppColors.primary2,
                      fontSize: 12,
                    ),
                  ),
                ),
                Icon(
                  isActive ? Icons.check_circle : Icons.add_circle_outline,
                  color: isActive ? Colors.white : Colors.grey[300],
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
