import 'package:flutter/material.dart';
import 'package:liste/core/utils/app_texts.dart';
import 'package:liste/screens/listener_flow/user_home_tab/presentation/screens/widgets/home_page_theme.dart';
import 'package:liste/screens/talker_flow/inspiration_tab/data/studio_draft.dart';

class StudioDraftsList extends StatelessWidget {
  const StudioDraftsList({
    super.key,
    required this.drafts,
    required this.activeId,
    required this.onSelect,
    required this.onDelete,
    required this.formatDuration,
  });

  final List<StudioDraft> drafts;
  final String? activeId;
  final ValueChanged<StudioDraft> onSelect;
  final ValueChanged<StudioDraft> onDelete;
  final String Function(int seconds) formatDuration;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          AppTexts.studioDrafts,
          style: TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w800,
            color: HomePageTheme.inkPrimary,
          ),
        ),
        const SizedBox(height: 6),
        if (drafts.isEmpty)
          Text(
            AppTexts.noDraftsYet,
            style: TextStyle(fontSize: 12, color: HomePageTheme.inkMuted),
          )
        else
          SizedBox(
            height: 108,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: drafts.length,
              separatorBuilder: (_, __) => const SizedBox(width: 10),
              itemBuilder: (context, index) {
                final draft = drafts[index];
                final selected = draft.id == activeId;
                return _DraftCard(
                  draft: draft,
                  selected: selected,
                  durationLabel: formatDuration(draft.durationSeconds),
                  onSelect: () => onSelect(draft),
                  onDelete: () => onDelete(draft),
                );
              },
            ),
          ),
      ],
    );
  }
}

class _DraftCard extends StatelessWidget {
  const _DraftCard({
    required this.draft,
    required this.selected,
    required this.durationLabel,
    required this.onSelect,
    required this.onDelete,
  });

  final StudioDraft draft;
  final bool selected;
  final String durationLabel;
  final VoidCallback onSelect;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onSelect,
        borderRadius: BorderRadius.circular(18),
        child: Ink(
          width: 196,
          padding: const EdgeInsets.fromLTRB(12, 12, 8, 12),
          decoration: BoxDecoration(
            color: selected
                ? HomePageTheme.inkPrimary
                : HomePageTheme.surface,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: selected
                  ? HomePageTheme.inkPrimary
                  : HomePageTheme.hairline,
            ),
          ),
          child: Row(
            children: [
              Icon(
                Icons.graphic_eq_rounded,
                color: selected
                    ? HomePageTheme.canvas
                    : HomePageTheme.inkPrimary,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      draft.title.trim().isEmpty
                          ? AppTexts.podcastStudio
                          : draft.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 13,
                        color: selected
                            ? HomePageTheme.canvas
                            : HomePageTheme.inkPrimary,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      durationLabel,
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: selected
                            ? HomePageTheme.canvas.withValues(alpha: 0.8)
                            : HomePageTheme.inkMuted,
                      ),
                    ),
                  ],
                ),
              ),
              IconButton(
                tooltip: AppTexts.deleteDraft,
                onPressed: onDelete,
                icon: Icon(
                  Icons.delete_outline_rounded,
                  size: 20,
                  color: selected
                      ? HomePageTheme.canvas
                      : HomePageTheme.inkMuted,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
