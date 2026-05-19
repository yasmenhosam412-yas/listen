import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:liste/core/utils/network_image_debug_logger.dart';
import 'package:liste/core/utils/network_image_url_optimizer.dart';

import '../../../../../../core/utils/app_colors.dart';

class PlayerHeader extends StatelessWidget {
  final String imageUrl;

  const PlayerHeader({super.key, required this.imageUrl});

  Widget _artworkPlaceholder(bool isDark) {
    return ColoredBox(
      color: isDark ? const Color(0xFF1A1A1A) : const Color(0xFFE8E8E8),
      child: Center(
        child: Icon(
          Icons.podcasts_rounded,
          size: 88,
          color: AppColors.primary2.withValues(alpha: isDark ? 0.9 : 1),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final optimizedImageUrl = NetworkImageUrlOptimizer.optimize(
      imageUrl,
      NetworkImagePreset.player,
    );
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final artSize = MediaQuery.sizeOf(context).width * 0.82;

    return Column(
      children: [
        Center(
          child: Container(
            width: 40,
            height: 5,
            decoration: BoxDecoration(
              color: isDark ? Colors.grey.shade800 : Colors.grey.shade300,
              borderRadius: BorderRadius.circular(10),
            ),
          ),
        ),
        const SizedBox(height: 32),
        Center(
          child: Container(
            width: artSize,
            height: artSize,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(48),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: isDark ? 0.3 : 0.12),
                  blurRadius: 40,
                  offset: const Offset(0, 24),
                ),
              ],
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(48),
              child: optimizedImageUrl.isEmpty
                  ? _artworkPlaceholder(isDark)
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
                        return ColoredBox(
                          color: isDark
                              ? const Color(0xFF1A1A1A)
                              : const Color(0xFFE8E8E8),
                          child: const Center(
                            child: CircularProgressIndicator(
                              color: AppColors.primary2,
                            ),
                          ),
                        );
                      },
                      errorWidget: (context, url, error) =>
                          _artworkPlaceholder(isDark),
                    ),
            ),
          ),
        ),
      ],
    );
  }
}
