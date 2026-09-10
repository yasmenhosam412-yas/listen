import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:liste/core/utils/app_colors.dart';
import 'package:liste/core/utils/app_texts.dart';
import 'package:liste/core/utils/enums.dart';
import 'package:liste/core/utils/network_image_url_optimizer.dart';
import 'package:liste/core/widgets/compact_cached_image.dart';
import 'package:liste/screens/listener_flow/user_fav_tab/presentation/controller/fav_bloc.dart';
import 'package:liste/screens/listener_flow/user_fav_tab/presentation/controller/fav_event.dart';
import 'package:liste/screens/listener_flow/user_home_tab/data/models/popular_content_model.dart';
import 'package:liste/screens/listener_flow/user_home_tab/presentation/screens/home_page_utils.dart';
import 'package:liste/screens/listener_flow/user_home_tab/presentation/screens/widgets/home_page_theme.dart';
import 'package:liste/screens/listener_flow/wishlist/show_wishlist_button.dart';

class TalkerEpisodesSheet {
  static Future<void> show(
    BuildContext context, {
    required PodcastSeriesModel series,
    required List<EpisodeModel> episodes,
    required void Function(EpisodeModel episode, List<EpisodeModel> queue)
        onSelected,
    VoidCallback? onOpenChannel,
  }) {
    final listable = [
      for (final episode in episodes)
        if (episode.isListableEpisode) episode,
    ];

    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) {
        return _TalkerEpisodesSheetBody(
          series: series,
          episodes: listable,
          onSelected: (episode, queue) {
            Navigator.pop(sheetContext);
            onSelected(episode, queue);
          },
          onOpenChannel: onOpenChannel == null
              ? null
              : () {
                  Navigator.pop(sheetContext);
                  onOpenChannel();
                },
        );
      },
    );
  }
}

class _TalkerEpisodesSheetBody extends StatelessWidget {
  const _TalkerEpisodesSheetBody({
    required this.series,
    required this.episodes,
    required this.onSelected,
    this.onOpenChannel,
  });

  final PodcastSeriesModel series;
  final List<EpisodeModel> episodes;
  final void Function(EpisodeModel episode, List<EpisodeModel> queue) onSelected;
  final VoidCallback? onOpenChannel;

  String get _title {
    final name = series.name.trim();
    return name.isEmpty ? AppTexts.allEpisodes2 : name;
  }

  String _artFor(EpisodeModel episode) {
    for (final candidate in [
      episode.imageUrl,
      series.imageUrl,
      for (final item in episodes) item.imageUrl,
    ]) {
      final raw = candidate.trim();
      final url = raw.startsWith('//') ? 'https:$raw' : raw;
      if (_TalkerEpisodeTile.isValidCoverUrl(url)) return url;
    }
    return '';
  }

  @override
  Widget build(BuildContext context) {
    return DraggableScrollableSheet(
      initialChildSize: 0.72,
      minChildSize: 0.45,
      maxChildSize: 0.92,
      builder: (_, scrollController) {
        return DecoratedBox(
          decoration: BoxDecoration(
            color: HomePageTheme.canvas,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
          ),
          child: Column(
            children: [
              const SizedBox(height: 10),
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
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 14, 8, 8),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            _title,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.w800,
                              color: HomePageTheme.inkPrimary,
                              letterSpacing: -0.4,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            AppTexts.episodesCount(episodes.length),
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w500,
                              color: HomePageTheme.inkPrimary.withValues(
                                alpha: 0.55,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    ShowWishlistIconButton(series: series),
                    if (onOpenChannel != null)
                      IconButton(
                        tooltip: AppTexts.podcast,
                        onPressed: onOpenChannel,
                        icon: Icon(
                          Icons.open_in_new_rounded,
                          color: HomePageTheme.inkPrimary.withValues(alpha: 0.5),
                        ),
                      ),
                    IconButton(
                      onPressed: () => Navigator.pop(context),
                      icon: Icon(
                        Icons.close_rounded,
                        color: HomePageTheme.inkPrimary.withValues(alpha: 0.5),
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: episodes.isEmpty
                    ? Center(
                        child: Padding(
                          padding: const EdgeInsets.all(24),
                          child: Text(
                            AppTexts.noEpsiodesYet,
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: HomePageTheme.inkPrimary.withValues(
                                alpha: 0.55,
                              ),
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      )
                    : ListView.separated(
                        controller: scrollController,
                        padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                        itemCount: episodes.length,
                        separatorBuilder: (_, __) => const SizedBox(height: 8),
                        itemBuilder: (context, index) {
                          final episode = episodes[index];
                          return _TalkerEpisodeTile(
                            episode: episode,
                            series: episodes,
                            title: plainEpisodeTitle(episode.title),
                            index: index,
                            imageUrl: _artFor(episode),
                            onTap: () => onSelected(episode, episodes),
                          );
                        },
                      ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _TalkerEpisodeTile extends StatelessWidget {
  const _TalkerEpisodeTile({
    required this.episode,
    required this.series,
    required this.title,
    required this.index,
    required this.imageUrl,
    required this.onTap,
  });

  final EpisodeModel episode;
  final List<EpisodeModel> series;
  final String title;
  final int index;
  final String imageUrl;
  final VoidCallback onTap;

  bool get _isYoutube => episode.contentType == ContentType.youtube;

  static bool isValidCoverUrl(String? imageUrl) {
    if (imageUrl == null) return false;
    var trimmed = imageUrl.trim();
    if (trimmed.isEmpty) return false;
    if (trimmed.startsWith('//')) trimmed = 'https:$trimmed';
    final uri = Uri.tryParse(trimmed);
    if (uri == null || !uri.hasScheme || !uri.isAbsolute || uri.host.isEmpty) {
      return false;
    }
    final scheme = uri.scheme.toLowerCase();
    if (scheme != 'http' && scheme != 'https') return false;
    final path = uri.path.toLowerCase();
    const notImages = [
      '.mp3',
      '.m4a',
      '.wav',
      '.aac',
      '.ogg',
      '.opus',
      '.mp4',
      '.mov',
      '.webm',
      '.xml',
      '.rss',
    ];
    for (final ext in notImages) {
      if (path.endsWith(ext)) return false;
    }
    return true;
  }

  bool get _hasImage => isValidCoverUrl(imageUrl);

  @override
  Widget build(BuildContext context) {
    final isFav = context.select<FavBloc, bool>(
      (bloc) => bloc.state.favListUUIDS.contains(episode.uuid),
    );

    return Material(
      color: HomePageTheme.surface,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Ink(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: HomePageTheme.hairline),
            boxShadow: HomePageTheme.cardShadow,
          ),
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: SizedBox(
                    width: 52,
                    height: 52,
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        const _ThumbFallback(),
                        if (_hasImage)
                          CompactCachedImage(
                            imageUrl: imageUrl,
                            width: 52,
                            height: 52,
                            preset: NetworkImagePreset.mini,
                            errorWidget: (_) => const SizedBox.shrink(),
                          ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          height: 1.25,
                          color: HomePageTheme.inkPrimary,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        AppTexts.episodeFullLabel('${index + 1}'),
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: HomePageTheme.inkPrimary.withValues(
                            alpha: 0.5,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  visualDensity: VisualDensity.compact,
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(
                    minWidth: 36,
                    minHeight: 36,
                  ),
                  tooltip: isFav ? AppTexts.removeFromFav : AppTexts.addToFav,
                  onPressed: () {
                    context.read<FavBloc>().add(
                      ToggleFavEvent(
                        episode: episode,
                        podcastSerisec: series,
                      ),
                    );
                  },
                  icon: Icon(
                    isFav
                        ? Icons.favorite_rounded
                        : Icons.favorite_border_rounded,
                    color: isFav
                        ? AppColors.redBlood
                        : HomePageTheme.inkPrimary.withValues(alpha: 0.45),
                    size: 20,
                  ),
                ),
                const SizedBox(width: 4),
                Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: _isYoutube
                          ? const [Color(0xFFFF5252), Color(0xFFD32F2F)]
                          : const [AppColors.primary, AppColors.primary2],
                    ),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    _isYoutube
                        ? Icons.play_circle_fill_rounded
                        : Icons.play_arrow_rounded,
                    color: Colors.white,
                    size: _isYoutube ? 20 : 22,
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

class _ThumbFallback extends StatelessWidget {
  const _ThumbFallback();

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: HomePageTheme.surfaceMuted,
      child: Center(
        child: Container(
          width: 36,
          height: 36,
          decoration: const BoxDecoration(
            color: AppColors.primary2,
            shape: BoxShape.circle,
          ),
          child: const Icon(Icons.headphones, color: Colors.white, size: 20),
        ),
      ),
    );
  }
}
