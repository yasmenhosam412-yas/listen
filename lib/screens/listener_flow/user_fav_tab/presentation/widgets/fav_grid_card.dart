import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:liste/core/utils/app_colors.dart';
import 'package:liste/core/utils/app_texts.dart';
import 'package:liste/core/utils/network_image_url_optimizer.dart';
import 'package:liste/core/widgets/compact_cached_image.dart';
import 'package:liste/screens/listener_flow/user_fav_tab/presentation/controller/fav_bloc.dart';
import 'package:liste/screens/listener_flow/user_fav_tab/presentation/controller/fav_event.dart';
import 'package:liste/screens/listener_flow/user_home_tab/data/models/popular_content_model.dart';
import 'package:liste/screens/listener_flow/user_home_tab/presentation/screens/widgets/home_page_theme.dart';

class FavGridCard extends StatelessWidget {
  const FavGridCard({
    super.key,
    required this.episode,
    required this.seriesEpisodes,
    required this.isQuran,
    required this.isYoutube,
    required this.onTap,
  });

  final EpisodeModel episode;
  final List<EpisodeModel> seriesEpisodes;
  final bool isQuran;
  final bool isYoutube;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final typeLabel = isQuran
        ? AppTexts.quran
        : isYoutube
            ? AppTexts.youtube
            : AppTexts.podcast;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: Ink(
          decoration: BoxDecoration(
            color: HomePageTheme.surface,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: HomePageTheme.hairline),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(
                  alpha: HomePageTheme.isDark ? 0.25 : 0.05,
                ),
                blurRadius: 14,
                offset: const Offset(0, 5),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: ClipRRect(
                  borderRadius: const BorderRadius.vertical(
                    top: Radius.circular(19),
                  ),
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      if (isQuran)
                        const _QuranCover()
                      else if (episode.imageUrl.trim().isEmpty)
                        const _CoverFallback()
                      else
                        CompactCachedImage(
                          imageUrl: episode.imageUrl,
                          width: double.infinity,
                          height: double.infinity,
                          preset: NetworkImagePreset.thumb,
                          fit: BoxFit.cover,
                          errorWidget: (_) => const _CoverFallback(),
                        ),
                      Positioned(
                        left: 0,
                        right: 0,
                        bottom: 0,
                        height: 64,
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              begin: Alignment.topCenter,
                              end: Alignment.bottomCenter,
                              colors: [
                                Colors.transparent,
                                Colors.black.withValues(alpha: 0.6),
                              ],
                            ),
                          ),
                        ),
                      ),
                      Positioned(
                        top: 8,
                        left: 8,
                        child: _TypeBadge(label: typeLabel),
                      ),
                      Positioned(
                        right: 8,
                        bottom: 8,
                        child: _PlayBadge(isYoutube: isYoutube),
                      ),
                    ],
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(10, 8, 4, 8),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Text(
                        episode.title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: HomePageTheme.inkPrimary,
                          height: 1.25,
                        ),
                      ),
                    ),
                    IconButton(
                      visualDensity: VisualDensity.compact,
                      padding: EdgeInsets.zero,
                      constraints: const BoxConstraints(
                        minWidth: 36,
                        minHeight: 36,
                      ),
                      onPressed: () {
                        context.read<FavBloc>().add(
                          ToggleFavEvent(
                            episode: episode,
                            podcastSerisec: seriesEpisodes,
                          ),
                        );
                      },
                      icon: const Icon(
                        Icons.favorite_rounded,
                        color: Color(0xFFE53935),
                        size: 20,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _QuranCover extends StatelessWidget {
  const _QuranCover();

  @override
  Widget build(BuildContext context) {
    return const DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [AppColors.primary, AppColors.primary2],
        ),
      ),
      child: Center(
        child: Icon(
          Icons.auto_stories_rounded,
          size: 48,
          color: Colors.white,
        ),
      ),
    );
  }
}

class _CoverFallback extends StatelessWidget {
  const _CoverFallback();

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: HomePageTheme.canvas,
      child: const Center(
        child: Icon(
          Icons.podcasts_rounded,
          size: 40,
          color: AppColors.primary2,
        ),
      ),
    );
  }
}

class _TypeBadge extends StatelessWidget {
  const _TypeBadge({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.45),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Colors.white.withValues(alpha: 0.2)),
      ),
      child: Text(
        label.toUpperCase(),
        style: const TextStyle(
          color: Colors.white,
          fontSize: 9,
          fontWeight: FontWeight.w800,
          letterSpacing: 0.3,
        ),
      ),
    );
  }
}

class _PlayBadge extends StatelessWidget {
  const _PlayBadge({required this.isYoutube});

  final bool isYoutube;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 34,
      height: 34,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: const LinearGradient(
          colors: [AppColors.primary, AppColors.primary2],
        ),
        boxShadow: [
          BoxShadow(
            color: AppColors.primary.withValues(alpha: 0.35),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Icon(
        isYoutube ? Icons.play_circle_fill_rounded : Icons.play_arrow_rounded,
        color: Colors.white,
        size: isYoutube ? 20 : 20,
      ),
    );
  }
}
