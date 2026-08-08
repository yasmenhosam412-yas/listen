import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:liste/core/utils/app_colors.dart';
import 'package:liste/core/utils/app_texts.dart';
import 'package:liste/screens/listener_flow/user_home_tab/presentation/screens/widgets/home_page_theme.dart';

class QuranPlaylistBar extends StatelessWidget {
  const QuranPlaylistBar({
    super.key,
    required this.selectedCount,
    required this.allVisibleSelected,
    required this.onPlay,
    required this.onToggleSelectAll,
    required this.onCancel,
  });

  final int selectedCount;
  final bool allVisibleSelected;
  final VoidCallback onPlay;
  final VoidCallback onToggleSelectAll;
  final VoidCallback onCancel;

  @override
  Widget build(BuildContext context) {
    final canPlay = selectedCount > 0;

    return Material(
      elevation: 12,
      color: HomePageTheme.surface,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                Icon(
                  Icons.playlist_play_rounded,
                  color: AppColors.primary2,
                  size: 22,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    AppTexts.quranSelectedCount(selectedCount),
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: HomePageTheme.inkPrimary,
                    ),
                  ),
                ),
                TextButton(
                  onPressed: () {
                    HapticFeedback.selectionClick();
                    onToggleSelectAll();
                  },
                  child: Text(
                    allVisibleSelected
                        ? AppTexts.quranDeselectAll
                        : AppTexts.quranSelectAll,
                    style: TextStyle(
                      fontWeight: FontWeight.w600,
                      color: AppColors.primary2,
                    ),
                  ),
                ),
                TextButton(
                  onPressed: onCancel,
                  child: Text(
                    AppTexts.cancel,
                    style: TextStyle(
                      fontWeight: FontWeight.w600,
                      color: HomePageTheme.inkMuted,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            SizedBox(
              width: double.infinity,
              height: 48,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(14),
                  gradient: canPlay
                      ? const LinearGradient(
                          colors: [AppColors.primary, AppColors.primary2],
                        )
                      : null,
                  color: canPlay ? null : HomePageTheme.canvas,
                ),
                child: Material(
                  color: Colors.transparent,
                  child: InkWell(
                    onTap: canPlay
                        ? () {
                            HapticFeedback.mediumImpact();
                            onPlay();
                          }
                        : null,
                    borderRadius: BorderRadius.circular(14),
                    child: Center(
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.play_arrow_rounded,
                            color: canPlay
                                ? Colors.white
                                : HomePageTheme.inkMuted,
                            size: 26,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            canPlay
                                ? AppTexts.quranPlayPlaylist(selectedCount)
                                : AppTexts.selectAtLeastOne,
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                              color: canPlay
                                  ? Colors.white
                                  : HomePageTheme.inkMuted,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
