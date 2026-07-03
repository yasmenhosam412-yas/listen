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
    return const DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFFDCEAF7), Color(0xFFC5DBF0)],
        ),
      ),
      child: Center(
        child: Icon(
          Icons.podcasts_rounded,
          size: 72,
          color: AppColors.primary2,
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
            AppColors.primary.withValues(alpha: 0.85),
            AppColors.primary2,
          ],
        ),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(
            Icons.auto_stories_rounded,
            size: 72,
            color: Colors.white,
          ),
          const SizedBox(height: 12),
          Text(
            AppTexts.holyQuran,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 15,
              fontWeight: FontWeight.w700,
              letterSpacing: 1.2,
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
    final artWidth = MediaQuery.sizeOf(context).width * 0.72;

    return Column(
      children: [
        Center(
          child: Container(
            width: 36,
            height: 4,
            decoration: BoxDecoration(
              color: AppColors.primary2.withValues(alpha: 0.25),
              borderRadius: BorderRadius.circular(4),
            ),
          ),
        ),
        const SizedBox(height: 28),
        Center(
          child: Container(
            width: artWidth,
            height: artWidth,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(28),
              boxShadow: PlayerTheme.artShadow,
              border: Border.all(
                color: Colors.white.withValues(alpha: 0.8),
                width: 3,
              ),
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(25),
              child: optimizedImageUrl.isEmpty
                  ? (isQuran ? _quranArtwork() : _artworkPlaceholder())
                  : CachedNetworkImage(
                      imageUrl: optimizedImageUrl,
                      fit: BoxFit.cover,
                      memCacheWidth: 700,
                      memCacheHeight: 700,
                      maxWidthDiskCache: 900,
                      maxHeightDiskCache: 900,
                      progressIndicatorBuilder: (context, url, progress) {
                        NetworkImageDebugLogger.onProgress(
                          url: url,
                          progress: progress,
                        );
                        return const ColoredBox(
                          color: Color(0xFFE8F0F8),
                          child: Center(
                            child: CircularProgressIndicator(
                              color: AppColors.primary2,
                              strokeWidth: 2.5,
                            ),
                          ),
                        );
                      },
                      errorWidget: (context, url, error) =>
                          _artworkPlaceholder(),
                    ),
            ),
          ),
        ),
      ],
    );
  }
}
