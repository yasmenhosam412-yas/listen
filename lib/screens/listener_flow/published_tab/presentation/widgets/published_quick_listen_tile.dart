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
import 'package:liste/screens/listener_flow/user_home_tab/presentation/screens/widgets/home_page_theme.dart';
import 'package:liste/screens/listener_flow/published_tab/presentation/widgets/video_overlay.dart';

class PublishedQuickListenTile extends StatelessWidget {
  const PublishedQuickListenTile({
    super.key,
    required this.episode,
    required this.isFaved,
    required this.seriesEpisodes,
    required this.seriesName,
    required this.onSelectNew,
  });

  final EpisodeModel episode;
  final bool isFaved;
  final List<EpisodeModel> seriesEpisodes;
  final String seriesName;
  final void Function(EpisodeModel, Duration, List<EpisodeModel>) onSelectNew;

  @override
  Widget build(BuildContext context) {
    final isYoutube = episode.contentType == ContentType.youtube;

    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Material(
        color: HomePageTheme.canvas,
        borderRadius: BorderRadius.circular(14),
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: () => _handlePlay(context),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
            child: Row(
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(10),
                  child: SizedBox(
                    width: 44,
                    height: 44,
                    child: episode.imageUrl.isNotEmpty
                        ? CompactCachedImage(
                            imageUrl: episode.imageUrl,
                            width: 44,
                            height: 44,
                            preset: NetworkImagePreset.mini,
                            errorWidget: (_) => const _ThumbFallback(),
                          )
                        : const _ThumbFallback(),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        episode.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: HomePageTheme.inkPrimary,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        isYoutube
                            ? AppTexts.watchOnYoutube(seriesName)
                            : AppTexts.newRelease(seriesName),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w500,
                          color: isYoutube
                              ? Colors.red.shade700
                              : HomePageTheme.inkPrimary.withValues(
                                  alpha: 0.55,
                                ),
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  visualDensity: VisualDensity.compact,
                  icon: Icon(
                    isFaved
                        ? Icons.favorite_rounded
                        : Icons.favorite_border_rounded,
                    color: isFaved ? AppColors.redBlood : Colors.grey.shade400,
                    size: 20,
                  ),
                  onPressed: () {
                    context.read<FavBloc>().add(
                      ToggleFavEvent(
                        episode: episode,
                        podcastSerisec: seriesEpisodes,
                      ),
                    );
                  },
                ),
                Container(
                  width: 34,
                  height: 34,
                  decoration: const BoxDecoration(
                    gradient: LinearGradient(
                      colors: [AppColors.primary, AppColors.primary2],
                    ),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    isYoutube
                        ? Icons.play_circle_outline_rounded
                        : Icons.play_arrow_rounded,
                    color: Colors.white,
                    size: isYoutube ? 20 : 22,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _handlePlay(BuildContext context) {
    final selected = episode.copyWith(
      source: episode.contentType == ContentType.rss ? 'RSS' : 'Published',
    );
    if (VideoOverlay.opensFor(selected)) {
      VideoOverlay.show(
        context,
        selected,
        useTelevisionChrome: VideoOverlay.useTelevisionChromeFor(selected),
      );
      return;
    }
    onSelectNew(selected, Duration.zero, [
      for (final ep in seriesEpisodes)
        ep.copyWith(
          source: ep.contentType == ContentType.rss ? 'RSS' : 'Published',
        ),
    ]);
  }
}

class _ThumbFallback extends StatelessWidget {
  const _ThumbFallback();

  @override
  Widget build(BuildContext context) {
    return const ColoredBox(
      color: Color(0xFFE8EEF5),
      child: Icon(Icons.podcasts_rounded, color: AppColors.primary2, size: 20),
    );
  }
}
