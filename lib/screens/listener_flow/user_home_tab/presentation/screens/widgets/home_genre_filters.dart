import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:liste/core/utils/app_colors.dart';
import 'package:liste/core/utils/app_texts.dart';
import 'package:liste/core/utils/enums.dart';

import 'home_page_theme.dart';
import 'home_section_header.dart';

/// Horizontal genre filters that drive the home popular feed.
class HomeGenreFilters extends StatelessWidget {
  const HomeGenreFilters({
    super.key,
    required this.selected,
    required this.onSelected,
  });

  /// `null` = personalized / all favourites mix.
  final ListeningCategory? selected;
  final ValueChanged<ListeningCategory?> onSelected;

  @override
  Widget build(BuildContext context) {
    final categories = ListeningCategory.values;

    return Padding(
      padding: const EdgeInsetsDirectional.fromSTEB(16, 12, 0, 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsetsDirectional.only(end: 16, bottom: 12),
            child: HomeSectionHeader(title: AppTexts.browseByCategory),
          ),
          SizedBox(
            height: 42,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsetsDirectional.only(end: 16),
              physics: const BouncingScrollPhysics(),
              itemCount: categories.length + 1,
              separatorBuilder: (_, __) => const SizedBox(width: 8),
              itemBuilder: (context, index) {
                if (index == 0) {
                  return _GenreChip(
                    label: AppTexts.all,
                    icon: Icons.apps_rounded,
                    selected: selected == null,
                    onTap: () => onSelected(null),
                  );
                }
                final category = categories[index - 1];
                return _GenreChip(
                  label: category.displayName,
                  icon: _iconFor(category),
                  selected: selected == category,
                  onTap: () => onSelected(category),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  static IconData _iconFor(ListeningCategory category) {
    switch (category) {
      case ListeningCategory.science:
        return Icons.science_outlined;
      case ListeningCategory.education:
        return Icons.school_outlined;
      case ListeningCategory.news:
        return Icons.newspaper_outlined;
      case ListeningCategory.health:
        return Icons.favorite_outline_rounded;
      case ListeningCategory.business:
        return Icons.work_outline_rounded;
      case ListeningCategory.arts:
        return Icons.palette_outlined;
      case ListeningCategory.music:
        return Icons.music_note_outlined;
      case ListeningCategory.podcasts:
        return Icons.podcasts_outlined;
      case ListeningCategory.spirituality:
        return Icons.self_improvement_outlined;
      case ListeningCategory.languageLearning:
        return Icons.translate_rounded;
      case ListeningCategory.selfImprovement:
        return Icons.trending_up_rounded;
      case ListeningCategory.sports:
        return Icons.sports_soccer_outlined;
      case ListeningCategory.comedy:
        return Icons.sentiment_satisfied_alt_outlined;
      case ListeningCategory.fiction:
        return Icons.auto_stories_outlined;
      case ListeningCategory.government:
        return Icons.account_balance_outlined;
      case ListeningCategory.history:
        return Icons.history_edu_outlined;
      case ListeningCategory.societyAndCulture:
        return Icons.public_outlined;
      case ListeningCategory.technology:
        return Icons.memory_outlined;
      case ListeningCategory.trueCrime:
        return Icons.gavel_outlined;
      case ListeningCategory.tvAndFilm:
        return Icons.movie_outlined;
    }
  }
}

class _GenreChip extends StatelessWidget {
  const _GenreChip({
    required this.label,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () {
          HapticFeedback.selectionClick();
          onTap();
        },
        borderRadius: BorderRadius.circular(22),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOutCubic,
          alignment: Alignment.center,
          padding: const EdgeInsets.symmetric(horizontal: 14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(22),
            gradient: selected
                ? const LinearGradient(
                    colors: [AppColors.primary, AppColors.primary2],
                  )
                : null,
            color: selected
                ? null
                : (HomePageTheme.isDark
                      ? Colors.white10
                      : HomePageTheme.surface),
            border: Border.all(
              color: selected
                  ? Colors.transparent
                  : AppColors.primary2.withValues(alpha: 0.22),
            ),
            boxShadow: selected
                ? [
                    BoxShadow(
                      color: AppColors.primary.withValues(alpha: 0.28),
                      blurRadius: 12,
                      offset: const Offset(0, 4),
                    ),
                  ]
                : null,
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                icon,
                size: 16,
                color: selected
                    ? Colors.white
                    : AppColors.primary2.withValues(alpha: 0.9),
              ),
              const SizedBox(width: 6),
              Text(
                label,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: selected ? Colors.white : HomePageTheme.inkPrimary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
