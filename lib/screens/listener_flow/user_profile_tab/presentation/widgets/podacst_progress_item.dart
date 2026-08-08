import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:liste/core/utils/app_colors.dart';
import 'package:liste/core/utils/app_texts.dart';
import 'package:liste/core/utils/network_image_url_optimizer.dart';
import 'package:liste/core/widgets/compact_cached_image.dart';
import 'package:liste/screens/listener_flow/user_home_tab/data/models/popular_content_model.dart';
import 'package:liste/screens/listener_flow/user_home_tab/presentation/screens/home_page_utils.dart';
import 'package:liste/screens/listener_flow/user_home_tab/presentation/screens/widgets/home_page_theme.dart';

class PodcastProgressItem extends StatelessWidget {
  final EpisodeModel podcast;
  final Function(EpisodeModel, int) onSelected;
  final bool isPlaying;
  final int progress;
  final bool completed;

  const PodcastProgressItem({
    super.key,
    required this.podcast,
    required this.onSelected,
    this.isPlaying = false,
    required this.progress,
    this.completed = false,
  });

  @override
  Widget build(BuildContext context) {
    final title = plainEpisodeTitle(podcast.title);
    final position = !completed && progress > 0
        ? _formatDuration(Duration(seconds: progress))
        : null;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      child: Material(
        color: HomePageTheme.surface,
        borderRadius: BorderRadius.circular(18),
        child: InkWell(
          borderRadius: BorderRadius.circular(18),
          onTap: () {
            HapticFeedback.lightImpact();
            onSelected(podcast, progress);
            Navigator.pop(context);
          },
          child: Ink(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: HomePageTheme.hairline),
              boxShadow: HomePageTheme.cardShadow,
            ),
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Row(
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(14),
                    child: SizedBox(
                      width: 72,
                      height: 72,
                      child: Stack(
                        fit: StackFit.expand,
                        children: [
                          podcast.imageUrl.trim().isNotEmpty
                              ? CompactCachedImage(
                                  imageUrl: podcast.imageUrl,
                                  width: 72,
                                  height: 72,
                                  preset: NetworkImagePreset.thumb,
                                  fit: BoxFit.cover,
                                  errorWidget: (_) => const _CoverFallback(),
                                )
                              : const _CoverFallback(),
                          if (isPlaying)
                            ColoredBox(
                              color: Colors.black.withValues(alpha: 0.35),
                              child: const Center(
                                child: Icon(
                                  Icons.equalizer_rounded,
                                  color: Colors.white,
                                  size: 28,
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          completed
                              ? AppTexts.completed
                              : AppTexts.continueListening,
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            color: AppColors.primary2.withValues(alpha: 0.95),
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          title.isEmpty ? podcast.title : title,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                            height: 1.25,
                            letterSpacing: -0.2,
                            color: HomePageTheme.inkPrimary,
                          ),
                        ),
                        if (position != null) ...[
                          const SizedBox(height: 8),
                          Row(
                            children: [
                              Icon(
                                Icons.schedule_rounded,
                                size: 14,
                                color: HomePageTheme.inkMuted,
                              ),
                              const SizedBox(width: 4),
                              Text(
                                position,
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                  color: HomePageTheme.inkMuted,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          ClipRRect(
                            borderRadius: BorderRadius.circular(999),
                            child: LinearProgressIndicator(
                              value: (progress / 3600).clamp(0.08, 0.92),
                              minHeight: 4,
                              backgroundColor: HomePageTheme.hairline,
                              valueColor: const AlwaysStoppedAnimation(
                                AppColors.primary,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(width: 10),
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: LinearGradient(
                        colors: isPlaying
                            ? [
                                AppColors.primary.withValues(alpha: 0.75),
                                AppColors.primary2.withValues(alpha: 0.75),
                              ]
                            : const [AppColors.primary, AppColors.primary2],
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: AppColors.primary2.withValues(alpha: 0.28),
                          blurRadius: 12,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    child: Icon(
                      isPlaying
                          ? Icons.pause_rounded
                          : Icons.play_arrow_rounded,
                      color: Colors.white,
                      size: 26,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  String _formatDuration(Duration duration) {
    final hours = duration.inHours;
    final minutes = duration.inMinutes.remainder(60).toString().padLeft(2, '0');
    final seconds = duration.inSeconds.remainder(60).toString().padLeft(2, '0');
    if (hours > 0) {
      return '${hours.toString().padLeft(2, '0')}:$minutes:$seconds';
    }
    return '$minutes:$seconds';
  }
}

class _CoverFallback extends StatelessWidget {
  const _CoverFallback();

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: AppColors.primary.withValues(alpha: 0.12),
      child: const Icon(
        Icons.podcasts_rounded,
        color: AppColors.primary2,
        size: 28,
      ),
    );
  }
}
