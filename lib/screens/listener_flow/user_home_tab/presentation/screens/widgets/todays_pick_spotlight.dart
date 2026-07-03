import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:liste/core/utils/app_colors.dart';
import 'package:liste/core/utils/app_texts.dart';
import 'package:liste/core/utils/network_image_url_optimizer.dart';
import 'package:liste/core/widgets/compact_cached_image.dart';
import 'package:liste/screens/listener_flow/user_home_tab/data/models/popular_content_model.dart';

import '../home_page_utils.dart';
import 'home_page_theme.dart';

class TodaysPickSpotlight extends StatelessWidget {
  const TodaysPickSpotlight({
    super.key,
    required this.series,
    required this.onPlay,
  });

  final PodcastSeriesModel series;
  final void Function(EpisodeModel episode, List<EpisodeModel> episodes) onPlay;

  @override
  Widget build(BuildContext context) {
    final firstPlayable =
        series.episodes.firstWhere((e) => e.hasPlayableMedia);
    final raw = series.imageUrl.trim();
    final sub = plainEpisodeTitle(series.description);
    final desc = sub.length > 100 ? '${sub.substring(0, 97)}…' : sub;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(22),
        onTap: () {
          HapticFeedback.mediumImpact();
          onPlay(firstPlayable, series.episodes);
        },
        child: Ink(
          height: 196,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(22),
            boxShadow: HomePageTheme.heroShadow,
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(22),
            child: Stack(
              fit: StackFit.expand,
              children: [
                _SpotlightCover(imageUrl: raw),
                DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        Colors.black.withValues(alpha: 0.08),
                        Colors.black.withValues(alpha: 0.55),
                        Colors.black.withValues(alpha: 0.82),
                      ],
                      stops: const [0.0, 0.45, 1.0],
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsetsDirectional.fromSTEB(18, 16, 18, 18),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.18),
                          borderRadius: BorderRadius.circular(999),
                          border: Border.all(
                            color: Colors.white.withValues(alpha: 0.35),
                          ),
                        ),
                        child: Text(
                          AppTexts.homeTodaysPick.toUpperCase(),
                          style: const TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 1.1,
                            color: Colors.white,
                          ),
                        ),
                      ),
                      const Spacer(),
                      Text(
                        series.name,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w800,
                          height: 1.2,
                          letterSpacing: -0.3,
                          color: Colors.white,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        desc.isNotEmpty ? desc : AppTexts.homeTodaysPickHint,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 13,
                          height: 1.3,
                          color: Colors.white.withValues(alpha: 0.88),
                        ),
                      ),
                      const SizedBox(height: 14),
                      Align(
                        alignment: AlignmentDirectional.centerStart,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 10,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(999),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withValues(alpha: 0.2),
                                blurRadius: 12,
                                offset: const Offset(0, 4),
                              ),
                            ],
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(
                                Icons.play_arrow_rounded,
                                color: AppColors.primary2,
                                size: 22,
                              ),
                              const SizedBox(width: 4),
                              Text(
                                AppTexts.homePlayNow,
                                style: const TextStyle(
                                  color: AppColors.primary2,
                                  fontWeight: FontWeight.w700,
                                  fontSize: 13,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _SpotlightCover extends StatelessWidget {
  const _SpotlightCover({required this.imageUrl});

  final String imageUrl;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        if (imageUrl.isEmpty) {
          return const ColoredBox(
            color: Color(0xFF1A2B3D),
            child: Center(
              child: Icon(
                Icons.podcasts_rounded,
                color: Colors.white54,
                size: 48,
              ),
            ),
          );
        }
        return CompactCachedImage(
          imageUrl: imageUrl,
          width: constraints.maxWidth,
          height: constraints.maxHeight,
          preset: NetworkImagePreset.thumb,
          fit: BoxFit.cover,
          errorWidget: (_) => const ColoredBox(
            color: Color(0xFF1A2B3D),
            child: Icon(
              Icons.podcasts_rounded,
              color: Colors.white54,
              size: 48,
            ),
          ),
        );
      },
    );
  }
}
