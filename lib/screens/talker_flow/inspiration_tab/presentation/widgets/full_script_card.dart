import 'package:flutter/material.dart';
import 'package:liste/core/utils/app_colors.dart';
import 'package:liste/core/utils/app_text_styles.dart';
import 'package:liste/core/utils/app_texts.dart';

class FullScriptCard extends StatelessWidget {
  final String aiTranscript;
  final bool isGeneratingAI;
  final VoidCallback onGenerate;
  final VoidCallback onReadFull;

  const FullScriptCard({
    super.key,
    required this.aiTranscript,
    required this.isGeneratingAI,
    required this.onGenerate,
    required this.onReadFull,
  });

  @override
  Widget build(BuildContext context) {
    final hasScript = aiTranscript.isNotEmpty;
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: Colors.grey[200]!),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.all(20),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      AppTexts.fullEpisodeScript,
                      style: AppTextStyles.font14Black.copyWith(
                        fontWeight: FontWeight.w900,
                        letterSpacing: 0.5,
                        fontSize: 13,
                      ),
                    ),
                    if (hasScript)
                      Container(
                        margin: const EdgeInsets.only(top: 4),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.green.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: const Text(
                          "AI GENERATED",
                          style: TextStyle(
                            color: Colors.green,
                            fontSize: 8,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                  ],
                ),
                if (!isGeneratingAI)
                  TextButton.icon(
                    onPressed: onGenerate,
                    icon: const Icon(Icons.auto_awesome, size: 16),
                    label: Text(
                      AppTexts.generateFull.toUpperCase(),
                      style: const TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 11,
                      ),
                    ),
                    style: TextButton.styleFrom(
                      foregroundColor: AppColors.primary2,
                      backgroundColor: AppColors.primary2.withValues(
                        alpha: 0.1,
                      ),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 8,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  )
                else
                  const Padding(
                    padding: EdgeInsets.all(8.0),
                    child: SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: AppColors.primary2,
                      ),
                    ),
                  ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
            width: double.infinity,
            decoration: BoxDecoration(
              color: hasScript ? Colors.grey[50] : Colors.transparent,
              borderRadius: const BorderRadius.only(
                bottomLeft: Radius.circular(24),
                bottomRight: Radius.circular(24),
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  aiTranscript.isEmpty ? AppTexts.aiScriptHint : aiTranscript,
                  maxLines: aiTranscript.isEmpty ? 2 : 10,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: aiTranscript.isEmpty ? Colors.grey : Colors.black87,
                    height: 1.6,
                    fontSize: 14,
                    fontStyle: aiTranscript.isEmpty ? FontStyle.italic : null,
                  ),
                ),
                if (hasScript) ...[
                  const SizedBox(height: 16),
                  const Divider(),
                  Center(
                    child: TextButton(
                      onPressed: onReadFull,
                      child: Text(
                        AppTexts.readFullScript.toUpperCase(),
                        style: const TextStyle(
                          color: AppColors.primary2,
                          fontSize: 12,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}
