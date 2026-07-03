import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:liste/core/utils/app_colors.dart';
import 'package:liste/core/utils/app_images.dart';
import 'package:liste/core/utils/app_texts.dart';
import 'package:liste/core/utils/network_image_url_optimizer.dart';

import '../../../../../../main.dart';
import '../../../data/models/popular_content_model.dart';
import '../home_page_utils.dart';
import 'player_theme.dart';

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
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                AppTexts.playingNext,
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                  color: PlayerTheme.ink,
                  letterSpacing: -0.3,
                ),
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: AppColors.primary2.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                '${episodes.length}',
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: AppColors.primary2,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 14),
        ListView.separated(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: episodes.length,
          separatorBuilder: (_, __) => const SizedBox(height: 8),
          itemBuilder: (context, index) {
            final episode = episodes[index];
            final isPlaying = episode.uuid == activeUuid;
            final isQuran = isQuranEpisode(episode);

            return RepaintBoundary(
              child: GestureDetector(
                onTap: () async {
                  if (isPlaying) return;
                  audioHandler.skipToQueueItem(index);
                },
                child: Container(
                  decoration: BoxDecoration(
                    color: isPlaying
                        ? AppColors.primary2.withValues(alpha: 0.06)
                        : PlayerTheme.surface,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: isPlaying
                          ? AppColors.primary2.withValues(alpha: 0.35)
                          : PlayerTheme.hairline,
                    ),
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 4,
                        height: 56,
                        decoration: BoxDecoration(
                          color: isPlaying
                              ? AppColors.primary2
                              : Colors.transparent,
                          borderRadius: const BorderRadius.horizontal(
                            left: Radius.circular(16),
                          ),
                        ),
                      ),
                      Expanded(
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(10, 10, 12, 10),
                          child: Row(
                            children: [
                              if (!isQuran) ...[
                                ClipRRect(
                                  borderRadius: BorderRadius.circular(10),
                                  child: episode.imageUrl.trim().isEmpty
                                      ? Image.asset(
                                          AppImages.noImage,
                                          width: 44,
                                          height: 44,
                                          fit: BoxFit.cover,
                                        )
                                      : CachedNetworkImage(
                                          imageUrl:
                                              NetworkImageUrlOptimizer.optimize(
                                            episode.imageUrl.trim(),
                                            NetworkImagePreset.thumb,
                                          ),
                                          width: 44,
                                          height: 44,
                                          fit: BoxFit.cover,
                                          memCacheHeight: 120,
                                          memCacheWidth: 120,
                                          placeholder: (context, url) =>
                                              const ColoredBox(
                                            color: Color(0xFFE8F0F8),
                                            child: SizedBox(
                                              width: 44,
                                              height: 44,
                                            ),
                                          ),
                                          errorWidget: (context, url, error) =>
                                              Image.asset(AppImages.noImage),
                                        ),
                                ),
                                const SizedBox(width: 12),
                              ],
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
                                        fontWeight: FontWeight.w700,
                                        fontSize: 14,
                                        color: isPlaying
                                            ? AppColors.primary2
                                            : PlayerTheme.ink,
                                      ),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                    const SizedBox(height: 3),
                                    Text(
                                      AppTexts.episodeFullLabel('${index + 1}'),
                                      style: TextStyle(
                                        color: isPlaying
                                            ? AppColors.primary2
                                                .withValues(alpha: 0.7)
                                            : PlayerTheme.inkMuted,
                                        fontSize: 11,
                                        fontWeight: FontWeight.w500,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              if (isPlaying)
                                const Icon(
                                  Icons.equalizer_rounded,
                                  color: AppColors.primary2,
                                  size: 22,
                                ),
                            ],
                          ),
                        ),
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
