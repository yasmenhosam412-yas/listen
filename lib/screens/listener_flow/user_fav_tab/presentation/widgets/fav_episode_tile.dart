import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:liste/core/utils/app_colors.dart';
import 'package:liste/core/utils/app_texts.dart';
import 'package:liste/core/utils/enums.dart';
import 'package:liste/core/utils/network_image_url_optimizer.dart';
import 'package:liste/core/widgets/compact_cached_image.dart';
import 'package:liste/screens/listener_flow/playlists/add_to_playlist_sheet.dart';
import 'package:liste/screens/listener_flow/user_fav_tab/presentation/controller/fav_bloc.dart';
import 'package:liste/screens/listener_flow/user_fav_tab/presentation/controller/fav_event.dart';
import 'package:liste/screens/listener_flow/user_home_tab/data/models/popular_content_model.dart';
import 'package:liste/screens/listener_flow/user_home_tab/presentation/screens/home_page_utils.dart';
import 'package:liste/screens/listener_flow/user_home_tab/presentation/screens/widgets/home_page_theme.dart';

class FavResumeBanner extends StatelessWidget {
  const FavResumeBanner({
    super.key,
    required this.episode,
    required this.onTap,
  });

  final EpisodeModel episode;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final title = plainEpisodeTitle(episode.title);
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
      child: Material(
        color: AppColors.primary.withValues(alpha: HomePageTheme.isDark ? 0.18 : 0.1),
        borderRadius: BorderRadius.circular(18),
        child: InkWell(
          borderRadius: BorderRadius.circular(18),
          onTap: () {
            HapticFeedback.lightImpact();
            onTap();
          },
          child: Padding(
            padding: const EdgeInsets.fromLTRB(14, 12, 10, 12),
            child: Row(
              children: [
                const Icon(Icons.headphones_rounded, color: AppColors.primary),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        AppTexts.favoritesResume,
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                          color: AppColors.primary2,
                        ),
                      ),
                      Text(
                        title.isEmpty ? episode.title : title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w800,
                          color: HomePageTheme.inkPrimary,
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton.filledTonal(
                  onPressed: onTap,
                  icon: const Icon(Icons.play_arrow_rounded),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class FavEpisodeTile extends StatelessWidget {
  const FavEpisodeTile({
    super.key,
    required this.episode,
    required this.seriesEpisodes,
    this.progress,
    required this.onTap,
  });

  final EpisodeModel episode;
  final List<EpisodeModel> seriesEpisodes;
  final Duration? progress;
  final VoidCallback onTap;

  bool get _isQuran => isQuranEpisode(episode);
  bool get _isVideo =>
      episode.contentType == ContentType.youtube ||
      episode.mediaUrl.contains('youtube') ||
      episode.mediaUrl.contains('youtu.be');

  String get _showName {
    if (_isQuran) return AppTexts.holyQuran;
    final name = episode.podcastName.trim();
    if (name.isNotEmpty && name != episode.title) return name;
    if (_isVideo) return AppTexts.youtube;
    return AppTexts.podcast;
  }

  @override
  Widget build(BuildContext context) {
    final title = plainEpisodeTitle(episode.title);
    final hasProgress = progress != null && progress!.inSeconds > 0;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 5),
      child: Material(
        color: HomePageTheme.surface,
        borderRadius: BorderRadius.circular(18),
        child: InkWell(
          borderRadius: BorderRadius.circular(18),
          onTap: () {
            HapticFeedback.lightImpact();
            onTap();
          },
          child: Ink(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: HomePageTheme.hairline),
            ),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(10, 10, 4, 10),
              child: Row(
                children: [
                  _Cover(
                    episode: episode,
                    isQuran: _isQuran,
                    isVideo: _isVideo,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          _showName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            color: AppColors.primary2,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          title.isEmpty ? episode.title : title,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w800,
                            height: 1.25,
                            letterSpacing: -0.2,
                            color: HomePageTheme.inkPrimary,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Row(
                          children: [
                            _MiniBadge(
                              label: _isQuran
                                  ? AppTexts.quran
                                  : _isVideo
                                      ? AppTexts.youtube
                                      : AppTexts.podcast,
                            ),
                            if (hasProgress) ...[
                              const SizedBox(width: 8),
                              Icon(
                                Icons.schedule_rounded,
                                size: 13,
                                color: HomePageTheme.inkMuted,
                              ),
                              const SizedBox(width: 3),
                              Text(
                                AppTexts.favoritesResume,
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                  color: HomePageTheme.inkMuted,
                                ),
                              ),
                            ],
                          ],
                        ),
                        if (hasProgress) ...[
                          const SizedBox(height: 8),
                          ClipRRect(
                            borderRadius: BorderRadius.circular(99),
                            child: LinearProgressIndicator(
                              value: (progress!.inSeconds / 3600).clamp(
                                0.08,
                                0.92,
                              ),
                              minHeight: 3,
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
                  IconButton(
                    tooltip: AppTexts.favoritesPlayAll,
                    onPressed: onTap,
                    icon: Icon(
                      _isVideo
                          ? Icons.play_circle_fill_rounded
                          : Icons.play_arrow_rounded,
                      color: AppColors.primary,
                    ),
                  ),
                  PopupMenuButton<String>(
                    tooltip: AppTexts.favourites,
                    onSelected: (value) {
                      if (value == 'playlist') {
                        openAddToPlaylistSheet(context, episode: episode);
                      } else if (value == 'unsave') {
                        context.read<FavBloc>().add(
                          ToggleFavEvent(
                            episode: episode,
                            podcastSerisec: seriesEpisodes,
                          ),
                        );
                      }
                    },
                    itemBuilder: (context) => [
                      PopupMenuItem(
                        value: 'playlist',
                        child: Text(AppTexts.favoritesAddToPlaylist),
                      ),
                      PopupMenuItem(
                        value: 'unsave',
                        child: Text(AppTexts.favoritesUnsave),
                      ),
                    ],
                    icon: Icon(
                      Icons.more_vert_rounded,
                      color: HomePageTheme.inkMuted,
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
}

class FavShowTile extends StatelessWidget {
  const FavShowTile({
    super.key,
    required this.name,
    required this.imageUrl,
    required this.episodeCount,
    required this.isQuran,
    required this.isVideo,
    required this.onPlay,
  });

  final String name;
  final String imageUrl;
  final int episodeCount;
  final bool isQuran;
  final bool isVideo;
  final VoidCallback onPlay;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 5),
      child: Material(
        color: HomePageTheme.surface,
        borderRadius: BorderRadius.circular(18),
        child: InkWell(
          borderRadius: BorderRadius.circular(18),
          onTap: () {
            HapticFeedback.lightImpact();
            onPlay();
          },
          child: Ink(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: HomePageTheme.hairline),
            ),
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Row(
                children: [
                  _Cover(
                    episode: EpisodeModel(
                      uuid: name,
                      title: name,
                      description: '',
                      mediaUrl: '',
                      imageUrl: imageUrl,
                    ),
                    isQuran: isQuran,
                    isVideo: isVideo,
                    size: 72,
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          name,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                            color: HomePageTheme.inkPrimary,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          AppTexts.favoritesSavedCount(episodeCount),
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: HomePageTheme.inkMuted,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton.filledTonal(
                    onPressed: onPlay,
                    icon: const Icon(Icons.play_arrow_rounded),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Cover extends StatelessWidget {
  const _Cover({
    required this.episode,
    required this.isQuran,
    required this.isVideo,
    this.size = 76,
  });

  final EpisodeModel episode;
  final bool isQuran;
  final bool isVideo;
  final double size;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(14),
      child: SizedBox(
        width: size,
        height: size,
        child: Stack(
          fit: StackFit.expand,
          children: [
            if (isQuran)
              const DecoratedBox(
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
                    color: Colors.white,
                    size: 32,
                  ),
                ),
              )
            else if (episode.imageUrl.trim().isEmpty)
              ColoredBox(
                color: HomePageTheme.surfaceMuted,
                child: const Center(
                  child: Icon(
                    Icons.podcasts_rounded,
                    color: AppColors.primary2,
                    size: 28,
                  ),
                ),
              )
            else
              CompactCachedImage(
                imageUrl: episode.imageUrl,
                width: size,
                height: size,
                preset: NetworkImagePreset.thumb,
                fit: BoxFit.cover,
                errorWidget: (_) => ColoredBox(
                  color: HomePageTheme.surfaceMuted,
                  child: const Center(
                    child: Icon(
                      Icons.podcasts_rounded,
                      color: AppColors.primary2,
                    ),
                  ),
                ),
              ),
            if (isVideo)
              ColoredBox(
                color: Colors.black.withValues(alpha: 0.18),
                child: const Center(
                  child: Icon(
                    Icons.play_circle_fill_rounded,
                    color: Colors.white,
                    size: 26,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _MiniBadge extends StatelessWidget {
  const _MiniBadge({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
      decoration: BoxDecoration(
        color: HomePageTheme.surfaceMuted,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 10,
          fontWeight: FontWeight.w800,
          color: HomePageTheme.inkMuted,
        ),
      ),
    );
  }
}
