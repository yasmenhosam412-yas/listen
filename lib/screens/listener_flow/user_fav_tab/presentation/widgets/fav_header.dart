import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:liste/core/monetization/premium_access.dart';
import 'package:liste/core/utils/app_colors.dart';
import 'package:liste/core/utils/app_texts.dart';
import 'package:liste/screens/listener_flow/user_home_tab/presentation/screens/widgets/home_page_theme.dart';

class FavHeader extends StatelessWidget {
  const FavHeader({
    super.key,
    required this.episodeCount,
    required this.showCount,
    this.canPlay = false,
    this.onPlayAll,
    this.onShuffle,
    this.onSmartMix,
  });

  final int episodeCount;
  final int showCount;
  final bool canPlay;
  final VoidCallback? onPlayAll;
  final VoidCallback? onShuffle;
  final VoidCallback? onSmartMix;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 4),
      child: Container(
        padding: const EdgeInsets.fromLTRB(18, 18, 18, 16),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(22),
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: HomePageTheme.isDark
                ? const [Color(0xFF2A1C16), Color(0xFF1A1714)]
                : const [Color(0xFFFFE7D2), Color(0xFFFFFBF6)],
          ),
          border: Border.all(color: HomePageTheme.hairline),
          boxShadow: HomePageTheme.cardShadow,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 52,
                  height: 52,
                  decoration: BoxDecoration(
                    color: const Color(0xFFE53935).withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: const Icon(
                    Icons.library_music_rounded,
                    color: Color(0xFFE53935),
                    size: 26,
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        AppTexts.favourites,
                        style: TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.w800,
                          color: HomePageTheme.inkPrimary,
                          letterSpacing: -0.5,
                          height: 1.15,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        episodeCount == 0
                            ? AppTexts.noFavYet
                            : AppTexts.favoritesLibrarySubtitle(
                                episodeCount,
                                showCount,
                              ),
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: HomePageTheme.inkMuted,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            if (canPlay) ...[
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: _ActionButton(
                      icon: Icons.play_arrow_rounded,
                      label: AppTexts.favoritesPlayAll,
                      filled: true,
                      onTap: onPlayAll,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _ActionButton(
                      icon: Icons.shuffle_rounded,
                      label: AppTexts.favoritesShuffle,
                      onTap: onShuffle,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _ActionButton(
                      icon: Icons.auto_awesome_rounded,
                      label: AppTexts.premiumSmartMix,
                      locked: !PremiumAccess.unlocksNonCore(context),
                      onTap: onSmartMix,
                    ),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _ActionButton extends StatelessWidget {
  const _ActionButton({
    required this.icon,
    required this.label,
    required this.onTap,
    this.filled = false,
    this.locked = false,
  });

  final IconData icon;
  final String label;
  final VoidCallback? onTap;
  final bool filled;
  final bool locked;

  @override
  Widget build(BuildContext context) {
    final fg = filled ? Colors.white : HomePageTheme.inkPrimary;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap == null
            ? null
            : () {
                HapticFeedback.selectionClick();
                onTap!();
              },
        borderRadius: BorderRadius.circular(14),
        child: Ink(
          height: 42,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            color: filled ? AppColors.primary : HomePageTheme.surface,
            border: filled ? null : Border.all(color: HomePageTheme.hairline),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 18, color: fg),
              const SizedBox(width: 4),
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                    color: fg,
                  ),
                ),
              ),
              if (locked) ...[
                const SizedBox(width: 2),
                Icon(Icons.lock_rounded, size: 12, color: fg.withValues(alpha: 0.8)),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
