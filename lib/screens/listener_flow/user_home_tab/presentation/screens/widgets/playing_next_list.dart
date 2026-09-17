import 'package:flutter/material.dart';
import 'package:liste/core/utils/app_colors.dart';
import 'package:liste/core/utils/app_images.dart';
import 'package:liste/core/utils/app_texts.dart';
import 'package:liste/core/utils/network_image_url_optimizer.dart';
import 'package:liste/core/widgets/compact_cached_image.dart';
import '../../../data/models/popular_content_model.dart';
import '../home_page_utils.dart';
import 'player_theme.dart';

class PlayingNextList extends StatelessWidget {
  final List<EpisodeModel> episodes;
  final String activeUuid;
  final ValueChanged<EpisodeModel>? onEpisodeTap;
  final Map<String, GlobalKey> episodeKeys;
  const PlayingNextList({
    super.key,
    required this.episodes,
    required this.activeUuid,
    required this.episodeKeys,
    this.onEpisodeTap,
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
                color: AppColors.amber.withValues(alpha: 0.16),
                borderRadius: BorderRadius.circular(99),
              ),
              child: Text(
                '${episodes.length}',
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: AppColors.amberTwo,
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
            final key = episodeKeys.putIfAbsent(episode.uuid, GlobalKey.new);
            return RepaintBoundary(
              key: key,
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () {
                  if (isPlaying) return;
                  onEpisodeTap?.call(episode);
                },
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 180),
                  decoration: BoxDecoration(
                    color: isPlaying
                        ? AppColors.amber.withValues(alpha: 0.12)
                        : PlayerTheme.surface,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: isPlaying
                          ? AppColors.amber.withValues(alpha: 0.55)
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
                              ? AppColors.amberTwo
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
                                      : CompactCachedImage(
                                          imageUrl: episode.imageUrl.trim(),
                                          width: 44,
                                          height: 44,
                                          preset: NetworkImagePreset.mini,
                                          errorWidget: (_) => Image.asset(
                                            AppImages.noImage,
                                            width: 44,
                                            height: 44,
                                            fit: BoxFit.cover,
                                          ),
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
                                            ? AppColors.amberTwo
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
                                            ? AppColors.amberTwo.withValues(
                                                alpha: 0.8,
                                              )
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
                                  color: AppColors.amberTwo,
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
