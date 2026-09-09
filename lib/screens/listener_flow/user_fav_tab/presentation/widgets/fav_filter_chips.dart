import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:liste/core/utils/app_texts.dart';
import 'package:liste/screens/listener_flow/user_home_tab/presentation/screens/widgets/home_page_theme.dart';

enum FavTypeFilter { all, podcasts, quran, video }

class FavFilterChips extends StatelessWidget {
  const FavFilterChips({
    super.key,
    required this.type,
    required this.showsView,
    required this.onTypeChanged,
    required this.onShowsViewChanged,
  });

  final FavTypeFilter type;
  final bool showsView;
  final ValueChanged<FavTypeFilter> onTypeChanged;
  final ValueChanged<bool> onShowsViewChanged;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
      child: Column(
        children: [
          SizedBox(
            height: 40,
            child: ListView(
              scrollDirection: Axis.horizontal,
              physics: const BouncingScrollPhysics(),
              children: [
                _Chip(
                  label: AppTexts.favoritesAll,
                  icon: Icons.apps_rounded,
                  selected: type == FavTypeFilter.all,
                  onTap: () => onTypeChanged(FavTypeFilter.all),
                ),
                const SizedBox(width: 8),
                _Chip(
                  label: AppTexts.favoritesPodcasts,
                  icon: Icons.podcasts_rounded,
                  selected: type == FavTypeFilter.podcasts,
                  onTap: () => onTypeChanged(FavTypeFilter.podcasts),
                ),
                const SizedBox(width: 8),
                _Chip(
                  label: AppTexts.quran,
                  icon: Icons.menu_book_rounded,
                  selected: type == FavTypeFilter.quran,
                  onTap: () => onTypeChanged(FavTypeFilter.quran),
                ),
                const SizedBox(width: 8),
                _Chip(
                  label: AppTexts.favoritesVideo,
                  icon: Icons.play_circle_outline_rounded,
                  selected: type == FavTypeFilter.video,
                  onTap: () => onTypeChanged(FavTypeFilter.video),
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: _Segment(
                  selected: !showsView,
                  icon: Icons.queue_music_rounded,
                  label: AppTexts.favoritesEpisodes,
                  onTap: () => onShowsViewChanged(false),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _Segment(
                  selected: showsView,
                  icon: Icons.album_rounded,
                  label: AppTexts.favoritesShows,
                  onTap: () => onShowsViewChanged(true),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _Segment extends StatelessWidget {
  const _Segment({
    required this.selected,
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final bool selected;
  final IconData icon;
  final String label;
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
        borderRadius: BorderRadius.circular(14),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          height: 40,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            color: selected ? HomePageTheme.inkPrimary : HomePageTheme.surface,
            border: Border.all(
              color: selected ? Colors.transparent : HomePageTheme.hairline,
            ),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                icon,
                size: 16,
                color: selected ? HomePageTheme.canvas : HomePageTheme.inkMuted,
              ),
              const SizedBox(width: 6),
              Text(
                label,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w800,
                  color: selected
                      ? HomePageTheme.canvas
                      : HomePageTheme.inkPrimary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Chip extends StatelessWidget {
  const _Chip({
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
        borderRadius: BorderRadius.circular(20),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOutCubic,
          alignment: Alignment.center,
          padding: const EdgeInsets.symmetric(horizontal: 14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            color: selected ? HomePageTheme.inkPrimary : HomePageTheme.surface,
            border: Border.all(
              color: selected ? Colors.transparent : HomePageTheme.hairline,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                icon,
                size: 15,
                color: selected ? HomePageTheme.canvas : HomePageTheme.inkMuted,
              ),
              const SizedBox(width: 6),
              Text(
                label,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: selected
                      ? HomePageTheme.canvas
                      : HomePageTheme.inkPrimary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
