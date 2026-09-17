import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:liste/core/services/service_locator.dart';
import 'package:liste/core/utils/app_colors.dart';
import 'package:liste/core/utils/app_texts.dart';
import 'package:liste/core/widgets/compact_cached_image.dart';
import 'package:liste/screens/listener_flow/published_tab/data/data_sources/channel_episode_hydrator.dart';
import 'package:liste/screens/listener_flow/published_tab/presentation/pages/channel_details_screen.dart';
import 'package:liste/screens/listener_flow/user_home_tab/data/models/popular_content_model.dart';
import 'package:liste/screens/listener_flow/user_home_tab/domain/usecases/get_podcast_episodes_usecase.dart';
import 'package:liste/screens/listener_flow/user_home_tab/presentation/screens/podcast_item.dart';
import 'package:liste/screens/listener_flow/user_home_tab/presentation/screens/widgets/home_page_theme.dart';
import 'package:liste/screens/listener_flow/wishlist/show_wishlist_store.dart';

Future<void> openShowWishlistScreen(
  BuildContext context, {
  required void Function(
    EpisodeModel episode,
    Duration progress,
    List<EpisodeModel> episodes,
  )
  onPlay,
}) async {
  await ShowWishlistStore.instance.ensureLoaded();
  if (!context.mounted) return;
  await Navigator.of(context).push(
    MaterialPageRoute<void>(
      builder: (_) => ShowWishlistScreen(onPlay: onPlay, hostContext: context),
    ),
  );
}

class ShowWishlistScreen extends StatefulWidget {
  const ShowWishlistScreen({
    super.key,
    required this.onPlay,
    required this.hostContext,
  });

  final void Function(
    EpisodeModel episode,
    Duration progress,
    List<EpisodeModel> episodes,
  )
  onPlay;

  /// Listener main / profile context used after this screen is popped.
  final BuildContext hostContext;

  @override
  State<ShowWishlistScreen> createState() => _ShowWishlistScreenState();
}

class _ShowWishlistScreenState extends State<ShowWishlistScreen> {
  String? _openingId;

  Future<void> _open(ShowWishlistItem item) async {
    if (_openingId != null) return;

    setState(() => _openingId = item.id);

    try {
      var series = item.toSeries();

      // ------------------------------------------------------------
      // 1. Try to get ONLY published episodes
      // ------------------------------------------------------------
      final published = await ChannelEpisodeHydrator().fetchPublishedEpisodes(
        publisherId: item.publisherId,
      );

      // IMPORTANT:
      // Do not consider "non-empty response" alone as proof that
      // the podcast is published.
      final publishedEpisodes = <EpisodeModel>[
        if (published != null)
          for (final episode in published)
            if (episode.isListableEpisode) episode,
      ];

      final bool isPublished = publishedEpisodes.isNotEmpty;

      // ------------------------------------------------------------
      // 2. Published podcast -> Channel Details
      // ------------------------------------------------------------
      if (isPublished) {
        series = series.copyWith(
          episodes: publishedEpisodes,
          userId: item.publisherId,
        );

        if (!mounted) return;

        HapticFeedback.lightImpact();

        final host = widget.hostContext;
        final onPlay = widget.onPlay;
        final publisherId = item.publisherId;

        Navigator.of(context).pop();

        if (!host.mounted) return;

        await Navigator.of(host).push(
          MaterialPageRoute<void>(
            builder: (_) => ChannelDetailsScreen(
              series: series,
              onSelectNew: onPlay,
              userId: publisherId,
            ),
          ),
        );

        return;
      }

      // ------------------------------------------------------------
      // 3. Unpublished podcast -> Episodes Sheet
      // ------------------------------------------------------------
      List<EpisodeModel> best = [
        for (final episode in series.episodes)
          if (episode.isListableEpisode) episode,
      ];

      final catalogIds = <String>{
        if (item.uuid.trim().isNotEmpty) item.uuid.trim(),
        if (item.userId.trim().isNotEmpty) item.userId.trim(),
        if (item.id.trim().isNotEmpty) item.id.trim(),
      };

      for (final id in catalogIds) {
        final result = await sl<GetPodcastEpisodesUseCase>().call(id);

        final fetched = result.fold((_) => <EpisodeModel>[], (eps) => eps);

        final listable = [
          for (final episode in fetched)
            if (episode.isListableEpisode) episode,
        ];

        if (listable.length > best.length) {
          best = listable;

          series = series.copyWith(
            uuid: item.uuid.isNotEmpty ? item.uuid : id,
            episodes: fetched,
            userId: item.userId.isNotEmpty ? item.userId : id,
          );
        }

        if (best.length > 1) {
          break;
        }
      }

      if (!mounted) return;

      HapticFeedback.lightImpact();

      final host = widget.hostContext;
      final onPlay = widget.onPlay;

      final episodes = series.episodes.isNotEmpty ? series.episodes : best;

      final seriesUuid = series.uuid.isNotEmpty ? series.uuid : item.id;

      Navigator.of(context).pop();

      if (!host.mounted) return;

      await PodcastEpisodesSheet.show(
        host,
        seriesUuid: seriesUuid,
        initialEpisodes: episodes,
        series: series,
        seriesCoverUrl: series.imageUrl,
        onSelected: (episode, queue) {
          onPlay(episode, Duration.zero, queue);
        },
      );
    } finally {
      if (mounted) {
        setState(() => _openingId = null);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Theme(
      data: HomePageTheme.pageTheme(context),
      child: Scaffold(
        backgroundColor: HomePageTheme.canvas,
        appBar: AppBar(
          backgroundColor: HomePageTheme.canvas,
          surfaceTintColor: Colors.transparent,
          elevation: 0,
          foregroundColor: HomePageTheme.inkPrimary,
          title: Text(
            AppTexts.wishlistTitle,
            style: TextStyle(
              fontWeight: FontWeight.w800,
              letterSpacing: -0.3,
              color: HomePageTheme.inkPrimary,
            ),
          ),
        ),
        body: ValueListenableBuilder<List<ShowWishlistItem>>(
          valueListenable: ShowWishlistStore.instance.items,
          builder: (context, items, _) {
            if (items.isEmpty) {
              return Center(
                child: Padding(
                  padding: const EdgeInsets.all(32),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.bookmark_border_rounded,
                        size: 48,
                        color: HomePageTheme.inkMuted,
                      ),
                      const SizedBox(height: 12),
                      Text(
                        AppTexts.wishlistEmpty,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 15,
                          height: 1.4,
                          fontWeight: FontWeight.w600,
                          color: HomePageTheme.inkMuted,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            }
            return ListView.separated(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
              itemCount: items.length,
              separatorBuilder: (_, __) => const SizedBox(height: 10),
              itemBuilder: (context, index) {
                final item = items[index];
                return _WishlistCard(
                  item: item,
                  opening: _openingId == item.id,
                  onOpen: () => _open(item),
                  onRemove: () => ShowWishlistStore.instance.remove(item.id),
                );
              },
            );
          },
        ),
      ),
    );
  }
}

class _WishlistCard extends StatelessWidget {
  const _WishlistCard({
    required this.item,
    required this.opening,
    required this.onOpen,
    required this.onRemove,
  });

  final ShowWishlistItem item;
  final bool opening;
  final VoidCallback onOpen;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: HomePageTheme.surface,
      borderRadius: BorderRadius.circular(HomePageTheme.radiusLg),
      child: InkWell(
        onTap: opening ? null : onOpen,
        borderRadius: BorderRadius.circular(HomePageTheme.radiusLg),
        child: Ink(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(HomePageTheme.radiusLg),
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
                    child: item.imageUrl.isEmpty
                        ? ColoredBox(
                            color: HomePageTheme.surfaceMuted,
                            child: Icon(
                              Icons.podcasts_rounded,
                              color: HomePageTheme.inkMuted,
                            ),
                          )
                        : CompactCachedImage(
                            imageUrl: item.imageUrl,
                            width: 72,
                            height: 72,
                          ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        item.name,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                          letterSpacing: -0.2,
                          color: HomePageTheme.inkPrimary,
                        ),
                      ),
                      if (item.episodeCount > 0) ...[
                        const SizedBox(height: 4),
                        Text(
                          AppTexts.allEpisodes,
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: HomePageTheme.inkMuted,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                if (opening)
                  const SizedBox(
                    width: 22,
                    height: 22,
                    child: CircularProgressIndicator(
                      strokeWidth: 2.2,
                      color: AppColors.primary2,
                    ),
                  )
                else
                  IconButton(
                    tooltip: AppTexts.wishlistRemoved,
                    onPressed: onRemove,
                    icon: Icon(
                      Icons.bookmark_remove_outlined,
                      color: HomePageTheme.inkMuted,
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
