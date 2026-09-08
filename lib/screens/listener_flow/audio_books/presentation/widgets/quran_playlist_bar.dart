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

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
      child: Material(
        color: HomePageTheme.surface,
        elevation: 10,
        shadowColor: Colors.black.withValues(alpha: 0.18),
        borderRadius: BorderRadius.circular(20),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      color: AppColors.amber.withValues(alpha: 0.18),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Icon(
                      Icons.playlist_play_rounded,
                      color: AppColors.amberTwo,
                      size: 22,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      AppTexts.quranSelectedCount(selectedCount),
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w800,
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
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        color: AppColors.amberTwo,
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
                child: FilledButton.icon(
                  onPressed: canPlay
                      ? () {
                          HapticFeedback.mediumImpact();
                          onPlay();
                        }
                      : null,
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.amberTwo,
                    foregroundColor: Colors.white,
                    disabledBackgroundColor: HomePageTheme.canvas,
                    disabledForegroundColor: HomePageTheme.inkMuted,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  icon: const Icon(Icons.play_arrow_rounded, size: 26),
                  label: Text(
                    canPlay
                        ? AppTexts.quranPlayPlaylist(selectedCount)
                        : AppTexts.selectAtLeastOne,
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
