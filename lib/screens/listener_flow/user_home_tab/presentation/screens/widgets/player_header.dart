import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:liste/core/utils/network_image_debug_logger.dart';
import 'package:liste/core/utils/network_image_url_optimizer.dart';

import '../../../../../../core/utils/app_colors.dart';
import '../../../../../../core/utils/app_images.dart';

class PlayerHeader extends StatelessWidget {
  final String imageUrl;

  const PlayerHeader({super.key, required this.imageUrl});

  @override
  Widget build(BuildContext context) {
    final optimizedImageUrl = NetworkImageUrlOptimizer.optimize(
      imageUrl,
      NetworkImagePreset.player,
    );
    final isDark = Theme.of(context).brightness == Brightness.dark;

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
            width: MediaQuery.sizeOf(context).width * 0.82,
            height: MediaQuery.sizeOf(context).width * 0.82,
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
              child: CachedNetworkImage(
                imageUrl: optimizedImageUrl,
                fit: BoxFit.cover,
                // Expanded artwork can be higher quality than grid, but still
                // should be capped to avoid downloading very large originals.
                memCacheWidth: 700,
                memCacheHeight: 700,
                maxWidthDiskCache: 900,
                maxHeightDiskCache: 900,
                progressIndicatorBuilder: (context, url, progress) {
                  NetworkImageDebugLogger.onProgress(
                    url: url,
                    progress: progress,
                  );
                  return Container(
                    color: isDark ? Colors.grey.shade900 : Colors.white,
                    child: const Center(
                      child: CircularProgressIndicator(
                        color: AppColors.primary2,
                      ),
                    ),
                  );
                },
                errorWidget: (context, url, error) =>
                    Image.asset(AppImages.noImage),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
