import 'package:flutter/material.dart';
import 'package:liste/core/utils/app_text_styles.dart';
import 'package:liste/core/utils/app_texts.dart';

class MixerHeader extends StatelessWidget {
  final bool isGenerating;
  final VoidCallback onGenerate;
  final VoidCallback onApplyMagicMontage;

  const MixerHeader({
    super.key,
    required this.isGenerating,
    required this.onGenerate,
    required this.onApplyMagicMontage,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              AppTexts.montageEnhancements.toUpperCase(),
              style: AppTextStyles.font14Black.copyWith(
                fontWeight: FontWeight.w900,
                letterSpacing: 0.5,
                fontSize: 13,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              "Polish your audio with one tap",
              style: TextStyle(color: Colors.grey[500], fontSize: 11),
            ),
          ],
        ),
        Row(
          children: [
            if (isGenerating)
              const SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(strokeWidth: 2),
              )
            else
              IconButton(
                onPressed: onGenerate,
                icon: const Icon(Icons.auto_awesome_outlined, size: 20),
                color: Colors.indigo,
                tooltip: AppTexts.generateFull,
              ),
            const SizedBox(width: 8),
            GestureDetector(
              onTap: onApplyMagicMontage,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Colors.indigo, Colors.deepPurple],
                  ),
                  borderRadius: BorderRadius.circular(12),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.indigo.withValues(alpha: 0.3),
                      blurRadius: 8,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.auto_fix_high, color: Colors.white, size: 14),
                    const SizedBox(width: 8),
                    Text(
                      AppTexts.magicMaster.toUpperCase(),
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 10,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 0.5,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}
