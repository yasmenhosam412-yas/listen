import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:liste/core/utils/app_colors.dart';
import 'package:liste/core/utils/app_texts.dart';
import 'package:liste/core/utils/network_image_debug_logger.dart';
import 'package:liste/core/utils/network_image_url_optimizer.dart';
import 'player_theme.dart';

class PlayerHeader extends StatelessWidget {
  final String imageUrl;
  final bool isQuran;

  const PlayerHeader({
    super.key,
    required this.imageUrl,
    this.isQuran = false,
  });

  Widget _artworkPlaceholder() {
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            PlayerTheme.surface,
            AppColors.amber.withValues(alpha: 0.22),
          ],
        ),
      ),
      child: const Center(
        child: Icon(
          Icons.podcasts_rounded,
          size: 64,
          color: AppColors.amberTwo,
        ),
      ),
    );
  }

  Widget _quranArtwork() {
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            AppColors.amber.withValues(alpha: 0.9),
            AppColors.amberTwo,
          ],
        ),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(
            Icons.auto_stories_rounded,
            size: 64,
            color: Colors.white,
          ),
          const SizedBox(height: 10),
          Text(
            AppTexts.holyQuran,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 14,
              fontWeight: FontWeight.w800,
              letterSpacing: 1.4,
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final optimizedImageUrl = isQuran
        ? ''
        : NetworkImageUrlOptimizer.optimize(
            imageUrl,
            NetworkImagePreset.player,
          );
    final artWidth = (MediaQuery.sizeOf(context).width * 0.68).clamp(220.0, 320.0);

    return Column(
      children: [
        Center(
          child: Container(
            width: 40,
            height: 5,
            decoration: BoxDecoration(
              color: PlayerTheme.ink.withValues(alpha: 0.18),
              borderRadius: BorderRadius.circular(99),
            ),
          ),
        ),
        const SizedBox(height: 22),
        Center(
          child: SizedBox(
            width: artWidth + 28,
            height: artWidth + 28,
            child: Stack(
              alignment: Alignment.center,
              children: [
                IgnorePointer(
                  child: Container(
                    width: artWidth + 28,
                    height: artWidth + 28,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: RadialGradient(
                        colors: [
                          AppColors.amber.withValues(alpha: 0.28),
                          Colors.transparent,
                        ],
                      ),
                    ),
                  ),
                ),
                Container(
                  width: artWidth,
                  height: artWidth,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(22),
                    boxShadow: PlayerTheme.artShadow,
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(22),
                    child: optimizedImageUrl.isEmpty
                        ? (isQuran ? _quranArtwork() : _artworkPlaceholder())
                        : CachedNetworkImage(
                            imageUrl: optimizedImageUrl,
                            fit: BoxFit.cover,
                            memCacheWidth: 480,
                            memCacheHeight: 480,
                            maxWidthDiskCache: 640,
                            maxHeightDiskCache: 640,
                            progressIndicatorBuilder: (context, url, progress) {
                              NetworkImageDebugLogger.onProgress(
                                url: url,
                                progress: progress,
                              );
                              return ColoredBox(
                                color: PlayerTheme.surface,
                                child: const Center(
                                  child: CircularProgressIndicator(
                                    color: AppColors.amberTwo,
                                    strokeWidth: 2.4,
                                  ),
                                ),
                              );
                            },
                            errorWidget: (context, url, error) =>
                                _artworkPlaceholder(),
                          ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
