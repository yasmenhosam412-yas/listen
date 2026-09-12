import 'package:flutter/material.dart';
import 'package:liste/core/utils/app_texts.dart';

import '../coach_character.dart';
import 'cartoon_coach_avatar.dart';

class CoachPicker extends StatelessWidget {
  const CoachPicker({
    super.key,
    required this.selectedId,
    required this.onSelected,
    this.compact = false,
  });

  final String? selectedId;
  final ValueChanged<String> onSelected;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          AppTexts.coachPickTitle,
          style: TextStyle(
            fontSize: compact ? 15 : 17,
            fontWeight: FontWeight.w800,
            color: isDark ? Colors.white : Colors.black87,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          AppTexts.coachPickHint,
          style: TextStyle(
            fontSize: 13,
            height: 1.35,
            color: isDark ? Colors.white70 : Colors.black54,
          ),
        ),
        const SizedBox(height: 14),
        ...CoachCharacter.catalog.map((coach) {
          final selected = selectedId == coach.storageId;
          return Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: _CoachChoiceTile(
              coach: coach,
              selected: selected,
              onTap: () => onSelected(coach.storageId),
            ),
          );
        }),
      ],
    );
  }
}

class _CoachChoiceTile extends StatelessWidget {
  const _CoachChoiceTile({
    required this.coach,
    required this.selected,
    required this.onTap,
  });

  final CoachCharacter coach;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            color: selected
                ? coach.primary.withValues(alpha: isDark ? 0.28 : 0.14)
                : (isDark
                    ? Colors.white.withValues(alpha: 0.04)
                    : Colors.black.withValues(alpha: 0.03)),
            border: Border.all(
              color: selected
                  ? coach.primary
                  : (isDark
                      ? Colors.white24
                      : Colors.black.withValues(alpha: 0.08)),
              width: selected ? 2 : 1,
            ),
          ),
          child: Row(
            children: [
              CartoonCoachAvatar(
                character: coach,
                size: 72,
                selected: selected,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      coach.name,
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                        color: isDark ? Colors.white : Colors.black87,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      coach.title,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: coach.primary,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      coach.bio,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 12,
                        height: 1.3,
                        color: isDark ? Colors.white70 : Colors.black54,
                      ),
                    ),
                  ],
                ),
              ),
              if (selected)
                Icon(Icons.check_circle_rounded, color: coach.primary),
            ],
          ),
        ),
      ),
    );
  }
}
