import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:liste/core/utils/app_texts.dart';
import 'package:liste/core/utils/network_image_url_optimizer.dart';

import '../../../../../../core/utils/app_colors.dart';
import '../../../../../../core/utils/app_images.dart';
import '../../../../../../main.dart';
import '../../../data/models/popular_content_model.dart';

class PlayingNextList extends StatelessWidget {
  final List<EpisodeModel> episodes;
  final String activeUuid;

  const PlayingNextList({
    super.key,
    required this.episodes,
    required this.activeUuid,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          AppTexts.playingNext,
          style: TextStyle(
            fontSize: 22,
            fontWeight: FontWeight.w900,
            color: isDark ? Colors.white : const Color(0xFF111827),
            letterSpacing: -0.5,
          ),
        ),
        const SizedBox(height: 20),
        ListView.separated(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: episodes.length,
          separatorBuilder: (_, __) => const SizedBox(height: 14),
          itemBuilder: (context, index) {
            final episode = episodes[index];
            final isPlaying = episode.uuid == activeUuid;

            return RepaintBoundary( // تحسين الرسم
              child: GestureDetector(
                onTap: () async {
                  if (isPlaying) return;
                  audioHandler.skipToQueueItem(index);
                },
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 300),
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: isPlaying
                        ? AppColors.primary2.withValues(alpha: isDark ? 0.2 : 0.06)
                        : theme.colorScheme.surface,
                    borderRadius: BorderRadius.circular(24),
                    border: Border.all(
                      color: isPlaying
                          ? AppColors.primary2.withValues(alpha: isDark ? 0.6 : 0.3)
                          : (isDark ? theme.dividerColor : Colors.transparent),
                      width: 2,
                    ),
                  ),
                  child: Row(
                    children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(16),
                        child: episode.imageUrl.trim().isEmpty
                            ? Image.asset(AppImages.noImage, width: 56, height: 56)
                            : CachedNetworkImage(
                                imageUrl: NetworkImageUrlOptimizer.optimize(
                                  episode.imageUrl.trim(),
                                  NetworkImagePreset.thumb,
                                ),
                          width: 56,
                          height: 56,
                          fit: BoxFit.cover,
                          memCacheHeight: 150, // تحسين الذاكرة والطلبات
                          memCacheWidth: 150,
                          placeholder: (context, url) => Container(
                            color: isDark ? Colors.grey.shade900 : Colors.white,
                            child: Center(
                              child: SizedBox(
                                width: 20,
                                height: 20,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: AppColors.primary2,
                                ),
                              ),
                            ),
                          ),
                          errorWidget: (context, url, error) =>
                              Image.asset(AppImages.noImage),
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              episode.title.replaceAll(
                                RegExp(r'<[^>]*>|&[^;]+;'),
                                ' ',
                              ),
                              style: TextStyle(
                                fontWeight: FontWeight.w800,
                                fontSize: 15,
                                color: isPlaying
                                    ? AppColors.primary2
                                    : (isDark ? Colors.white : const Color(0xFF111827)),
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            const SizedBox(height: 4),
                            Text(
                              AppTexts.episodeFullLabel('${index + 1}'),
                              style: TextStyle(
                                color: isPlaying
                                    ? AppColors.primary2.withValues(alpha: isDark ? 0.8 : 0.6)
                                    : (isDark ? Colors.white54 : Colors.grey.shade500),
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
                      if (isPlaying)
                        Icon(
                          Icons.graphic_eq_rounded,
                          color: AppColors.primary2,
                          size: 24,
                        ),
                    ],
                  ),
                ),
              ),
            );
          },
        ),
      ],
    );
  }
}
