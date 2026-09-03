import 'package:flutter/material.dart';
import 'package:liste/core/utils/app_texts.dart';
import 'package:liste/screens/listener_flow/user_home_tab/presentation/screens/widgets/home_page_theme.dart';

class StudioEpisodeHelpers extends StatelessWidget {
  const StudioEpisodeHelpers({
    super.key,
    required this.notesController,
    required this.enabled,
    required this.onInsertPrompt,
  });

  final TextEditingController notesController;
  final bool enabled;
  final ValueChanged<String> onInsertPrompt;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          AppTexts.studioPlanner,
          style: TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w800,
            color: HomePageTheme.inkPrimary,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          AppTexts.developEpisodeIdeaHint,
          style: TextStyle(fontSize: 12, color: HomePageTheme.inkMuted),
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            _PromptChip(
              label: AppTexts.promptHook,
              onTap: enabled
                  ? () => onInsertPrompt(AppTexts.promptHookBody)
                  : null,
            ),
            _PromptChip(
              label: AppTexts.promptPoints,
              onTap: enabled
                  ? () => onInsertPrompt(AppTexts.promptPointsBody)
                  : null,
            ),
            _PromptChip(
              label: AppTexts.promptStory,
              onTap: enabled
                  ? () => onInsertPrompt(AppTexts.promptStoryBody)
                  : null,
            ),
            _PromptChip(
              label: AppTexts.promptCta,
              onTap: enabled
                  ? () => onInsertPrompt(AppTexts.promptCtaBody)
                  : null,
            ),
          ],
        ),
        const SizedBox(height: 12),
        TextField(
          controller: notesController,
          enabled: enabled,
          minLines: 4,
          maxLines: 8,
          textCapitalization: TextCapitalization.sentences,
          style: TextStyle(
            fontWeight: FontWeight.w600,
            height: 1.45,
            color: HomePageTheme.inkPrimary,
          ),
          decoration: InputDecoration(
            hintText: AppTexts.talkingPointsHint,
            hintStyle: TextStyle(color: HomePageTheme.inkMuted),
            filled: true,
            fillColor: HomePageTheme.surface,
            contentPadding: const EdgeInsets.all(16),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(16),
              borderSide: BorderSide(color: HomePageTheme.hairline),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(16),
              borderSide: BorderSide(color: HomePageTheme.hairline),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(16),
              borderSide: BorderSide(
                color: HomePageTheme.inkPrimary,
                width: 1.4,
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _PromptChip extends StatelessWidget {
  const _PromptChip({required this.label, this.onTap});

  final String label;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final enabled = onTap != null;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: Ink(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
            color: HomePageTheme.surface,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: HomePageTheme.hairline),
          ),
          child: Text(
            label,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: enabled
                  ? HomePageTheme.inkPrimary
                  : HomePageTheme.inkMuted,
            ),
          ),
        ),
      ),
    );
  }
}
