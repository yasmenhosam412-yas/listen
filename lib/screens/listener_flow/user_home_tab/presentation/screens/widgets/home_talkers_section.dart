import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:liste/core/global/rss_cache_manager.dart';
import 'package:liste/core/helpers/rss_parser.dart';
import 'package:liste/core/utils/app_texts.dart';
import 'package:liste/core/utils/bloc_enum.dart';
import 'package:liste/screens/listener_flow/published_tab/presentation/manager/publish_bloc.dart';
import 'package:liste/screens/listener_flow/published_tab/presentation/manager/publish_event.dart';
import 'package:liste/screens/listener_flow/published_tab/presentation/manager/publish_state.dart';
import 'package:liste/screens/listener_flow/published_tab/presentation/widgets/published_cover_card.dart';
import 'package:liste/screens/listener_flow/user_home_tab/data/models/popular_content_model.dart';
import 'package:liste/screens/listener_flow/user_home_tab/presentation/screens/home_page_utils.dart';
import 'package:liste/screens/listener_flow/user_home_tab/presentation/screens/widgets/home_section_header.dart';

class HomeTalkersSection extends StatefulWidget {
  const HomeTalkersSection({
    super.key,
    required this.onPlaySeries,
    required this.onOpenEpisodes,
  });

  final ValueChanged<PodcastSeriesModel> onPlaySeries;
  final ValueChanged<PodcastSeriesModel> onOpenEpisodes;

  @override
  State<HomeTalkersSection> createState() => _HomeTalkersSectionState();
}

class _HomeTalkersSectionState extends State<HomeTalkersSection> {
  final Map<String, List<EpisodeModel>> _rssEpisodes = {};
  final Set<String> _rssLoading = {};

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final bloc = context.read<PublishBloc>();
      if (bloc.state.publishedPodcasts.isEmpty &&
          bloc.state.requestState != RequestState.loading) {
        bloc.add(GetAllPublishedEvent());
      }
      _prefetchRss(bloc.state.publishedPodcasts);
    });
  }

  void _prefetchRss(List<PodcastSeriesModel> published) {
    var queued = 0;
    for (final series in published) {
      EpisodeModel? placeholder;
      for (final episode in series.episodes) {
        if (episode.isRssPlaceholder && episode.mediaUrl.trim().isNotEmpty) {
          placeholder = episode;
          break;
        }
      }
      if (placeholder == null) continue;
      _fetchRss(
        series: series,
        feedUrl: placeholder.mediaUrl,
      );
      queued++;
      if (queued >= 2) break;
    }
  }

  Future<void> _fetchRss({
    required PodcastSeriesModel series,
    required String feedUrl,
  }) async {
    final uuid = series.uuid;
    if (uuid.isEmpty || _rssLoading.contains(uuid)) return;

    final cached = await RssCacheManager().getCachedEpisodeModels(feedUrl);
    if (cached != null && cached.isNotEmpty && mounted) {
      setState(() => _rssEpisodes[uuid] = cached);
    }
    if (await RssCacheManager().isFresh(feedUrl)) return;

    if (_rssLoading.contains(uuid)) return;
    _rssLoading.add(uuid);

    try {
      final ownerId = (series.userId ?? '').trim().isNotEmpty
          ? series.userId!.trim()
          : uuid;
      final parsed = await RssParser.parseRss(feedUrl, userId: ownerId);
      if (parsed.isEmpty) return;
      await RssCacheManager().cacheEpisodeModels(feedUrl, parsed);
      if (!mounted) return;
      setState(() => _rssEpisodes[uuid] = parsed);
    } catch (_) {
    } finally {
      _rssLoading.remove(uuid);
    }
  }

  List<EpisodeModel> _displayEpisodes(PodcastSeriesModel series) {
    final enriched = _rssEpisodes[series.uuid];
    final display = <EpisodeModel>[];
    final seen = <String>{};

    if (enriched != null) {
      final publishedById = {
        for (final episode in series.episodes)
          if (!episode.isRssPlaceholder) episode.uuid: episode,
      };
      for (final episode in enriched) {
        if (!episode.isListableEpisode) continue;
        if (!seen.add(episode.uuid)) continue;
        final existing = publishedById[episode.uuid];
        display.add(
          episode.copyWith(
            stats: existing?.stats,
            interactions: existing?.interactions,
            reviews: existing?.reviews,
            isLiked: existing?.isLiked,
            isCommented: existing?.isCommented,
            isReviewed: existing?.isReviewed,
            isViewed: existing?.isViewed,
            categoryName: existing?.categoryName,
            source: 'RSS',
          ),
        );
      }
    }

    for (final episode in series.episodes) {
      if (!episode.isListableEpisode) continue;
      if (!seen.add(episode.uuid)) continue;
      display.add(episode);
    }
    return display;
  }

  PodcastSeriesModel _seriesForOpen(PodcastSeriesModel series) {
    final display = _displayEpisodes(series);
    final episodes = [...display];
    for (final episode in series.episodes) {
      if (!episode.isRssPlaceholder) continue;
      if (episodes.any((e) => e.uuid == episode.uuid)) continue;
      episodes.add(episode);
    }
    return series.copyWith(episodes: episodes);
  }

  @override
  Widget build(BuildContext context) {
    return BlocListener<PublishBloc, PublishState>(
      listenWhen: (prev, curr) =>
          prev.publishedPodcasts != curr.publishedPodcasts,
      listener: (context, state) => _prefetchRss(state.publishedPodcasts),
      child: BlocBuilder<PublishBloc, PublishState>(
        buildWhen: (prev, curr) =>
            prev.publishedPodcasts != curr.publishedPodcasts ||
            prev.requestState != curr.requestState,
        builder: (context, state) {
          final series = talkerSeriesForHome(
            published: state.publishedPodcasts,
          );
          if (series.isEmpty) return const SizedBox.shrink();

          return Padding(
            padding: const EdgeInsets.only(top: 8, bottom: 4),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
                  child: HomeSectionHeader(title: AppTexts.homePublishedSection),
                ),
                SizedBox(
                  height: 196,
                  child: ListView.separated(
                    key: const PageStorageKey<String>('home_published_talkers'),
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    scrollDirection: Axis.horizontal,
                    physics: const BouncingScrollPhysics(),
                    cacheExtent: 120,
                    addAutomaticKeepAlives: false,
                    itemCount: series.length,
                    separatorBuilder: (_, __) => const SizedBox(width: 12),
                    itemBuilder: (context, index) {
                      final item = series[index];
                      final opened = _seriesForOpen(item);
                      return PublishedCoverCard(
                        title: item.name.trim().isEmpty
                            ? AppTexts.navCommunity
                            : item.name.trim(),
                        imageUrl: coverUrlForSeries(opened),
                        itemKey: item.uuid,
                        episodeCount: _displayEpisodes(item).length,
                        avgRating: item.avgRating,
                        width: 128,
                        series: opened,
                        onTap: () => widget.onPlaySeries(opened),
                        onAllEpisodes: () => widget.onOpenEpisodes(opened),
                      );
                    },
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}
