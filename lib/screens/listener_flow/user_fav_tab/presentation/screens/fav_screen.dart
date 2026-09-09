import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:liste/core/global/podcast_cache_manager.dart';
import 'package:liste/core/monetization/premium_cubit.dart';
import 'package:liste/core/services/service_locator.dart';
import 'package:liste/core/utils/app_texts.dart';
import 'package:liste/core/utils/bloc_enum.dart';
import 'package:liste/core/utils/enums.dart';
import 'package:liste/screens/listener_flow/published_tab/presentation/widgets/video_overlay.dart';
import 'package:liste/screens/listener_flow/audio_books/quran_playback.dart';
import 'package:liste/screens/listener_flow/smart_mix/smart_mix.dart';
import 'package:liste/screens/listener_flow/user_fav_tab/data/models/fav_model.dart';
import 'package:liste/screens/listener_flow/user_fav_tab/presentation/controller/fav_bloc.dart';
import 'package:liste/screens/listener_flow/user_fav_tab/presentation/controller/fav_event.dart';
import 'package:liste/screens/listener_flow/user_fav_tab/presentation/controller/fav_state.dart';
import 'package:liste/screens/listener_flow/user_fav_tab/presentation/widgets/fav_empty_state.dart';
import 'package:liste/screens/listener_flow/user_fav_tab/presentation/widgets/fav_episode_tile.dart';
import 'package:liste/screens/listener_flow/user_fav_tab/presentation/widgets/fav_filter_chips.dart';
import 'package:liste/screens/listener_flow/user_fav_tab/presentation/widgets/fav_header.dart';
import 'package:liste/screens/listener_flow/user_fav_tab/presentation/widgets/fav_search_bar.dart';
import 'package:liste/screens/listener_flow/user_home_tab/data/models/popular_content_model.dart';
import 'package:liste/screens/listener_flow/user_home_tab/domain/usecases/get_podcast_episodes_usecase.dart';
import 'package:liste/screens/listener_flow/user_home_tab/presentation/controller/home_bloc.dart';
import 'package:liste/screens/listener_flow/user_home_tab/presentation/controller/home_event.dart';
import 'package:liste/screens/listener_flow/user_home_tab/presentation/screens/home_page_utils.dart';
import 'package:liste/screens/listener_flow/user_home_tab/presentation/screens/widgets/home_page_theme.dart';

class FavScreen extends StatefulWidget {
  final Function(
    EpisodeModel episode,
    Duration progress,
    List<EpisodeModel> episodes,
  ) onSelectNew;

  const FavScreen({super.key, required this.onSelectNew});

  @override
  State<FavScreen> createState() => _FavScreenState();
}

class _FavScreenState extends State<FavScreen> {
  final _progressStore = PodcastProgressStore();
  final _searchController = TextEditingController();
  String _searchQuery = '';
  FavTypeFilter _type = FavTypeFilter.all;
  bool _showsView = false;
  bool _openingEpisode = false;
  Map<String, Duration> _progress = {};
  String _progressSignature = '';

  @override
  void initState() {
    super.initState();
    context.read<FavBloc>().add(GetAllFav());
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  bool get _hasActiveFilters =>
      _searchQuery.isNotEmpty || _type != FavTypeFilter.all;

  EpisodeModel _episodeOf(FavModel favItem) {
    return _mapToEpisode(favItem, _mapToSeries(favItem));
  }

  bool _isVideo(EpisodeModel episode) {
    return episode.contentType == ContentType.youtube ||
        episode.mediaUrl.contains('youtube') ||
        episode.mediaUrl.contains('youtu.be');
  }

  FavTypeFilter _kindOf(EpisodeModel episode) {
    if (isQuranEpisode(episode)) return FavTypeFilter.quran;
    if (_isVideo(episode)) return FavTypeFilter.video;
    return FavTypeFilter.podcasts;
  }

  List<FavModel> _filterFavs(List<FavModel> allFavs) {
    return allFavs.where((favItem) {
      final episode = _episodeOf(favItem);
      if (_type != FavTypeFilter.all && _kindOf(episode) != _type) {
        return false;
      }
      if (_searchQuery.isEmpty) return true;
      final query = _searchQuery.toLowerCase().trim();
      return episode.title.toLowerCase().contains(query) ||
          episode.description.toLowerCase().contains(query) ||
          episode.podcastName.toLowerCase().contains(query);
    }).toList();
  }

  List<_ShowGroup> _groupShows(List<FavModel> items) {
    final groups = <String, _ShowGroup>{};
    for (final fav in items) {
      final episode = _episodeOf(fav);
      final kind = _kindOf(episode);
      final seriesId = (episode.userId ?? fav.seriesId ?? '').trim();
      final key = kind == FavTypeFilter.quran
          ? 'quran'
          : seriesId.isNotEmpty
              ? seriesId
              : (episode.podcastName.trim().isNotEmpty
                  ? 'name:${episode.podcastName.trim().toLowerCase()}'
                  : episode.uuid);
      final existing = groups[key];
      final name = kind == FavTypeFilter.quran
          ? AppTexts.holyQuran
          : (episode.podcastName.trim().isNotEmpty
              ? episode.podcastName.trim()
              : episode.title);
      if (existing == null) {
        groups[key] = _ShowGroup(
          key: key,
          name: name,
          imageUrl: episode.imageUrl,
          kind: kind,
          items: [fav],
        );
      } else {
        existing.items.add(fav);
        if (existing.imageUrl.trim().isEmpty && episode.imageUrl.trim().isNotEmpty) {
          groups[key] = existing.copyWith(imageUrl: episode.imageUrl);
        }
      }
    }
    return groups.values.toList();
  }

  Future<void> _loadProgress(List<FavModel> items) async {
    final sig = items.map((e) => e.uuid).join(',');
    if (sig == _progressSignature) return;
    _progressSignature = sig;
    final map = <String, Duration>{};
    for (final item in items) {
      final uuid = item.uuid;
      if (uuid == null || uuid.isEmpty) continue;
      final progress = await _progressStore.getProgress(uuid);
      if (progress != null && progress.inSeconds > 0) {
        map[uuid] = progress;
      }
    }
    if (!mounted) return;
    setState(() => _progress = map);
  }

  FavModel? _resumeItem(List<FavModel> items) {
    for (final item in items) {
      final uuid = item.uuid;
      if (uuid != null && (_progress[uuid]?.inSeconds ?? 0) > 0) return item;
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    context.locale;

    return Theme(
      data: HomePageTheme.pageTheme(context),
      child: Scaffold(
        backgroundColor: HomePageTheme.canvas,
        body: Stack(
          children: [
            Positioned(
              top: -90,
              right: -40,
              child: IgnorePointer(
                child: Container(
                  width: 220,
                  height: 220,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: RadialGradient(
                      colors: [
                        const Color(0xFFC45C26).withValues(
                          alpha: HomePageTheme.isDark ? 0.16 : 0.12,
                        ),
                        Colors.transparent,
                      ],
                    ),
                  ),
                ),
              ),
            ),
            SafeArea(
              bottom: false,
              child: BlocConsumer<FavBloc, FavState>(
                listener: (context, state) {
                  if (state.requestState == RequestState.loaded) {
                    _loadProgress(state.favListEoisodes);
                  }
                },
                builder: (context, state) {
                  if (state.requestState == RequestState.loading &&
                      state.favListEoisodes.isEmpty) {
                    return CustomScrollView(
                      physics: const BouncingScrollPhysics(
                        parent: AlwaysScrollableScrollPhysics(),
                      ),
                      slivers: const [
                        SliverToBoxAdapter(
                          child: FavHeader(episodeCount: 0, showCount: 0),
                        ),
                        SliverToBoxAdapter(child: _LibraryShimmer()),
                      ],
                    );
                  }

                  if (state.error != null && state.favListEoisodes.isEmpty) {
                    return CustomScrollView(
                      physics: const BouncingScrollPhysics(
                        parent: AlwaysScrollableScrollPhysics(),
                      ),
                      slivers: [
                        const SliverToBoxAdapter(
                          child: FavHeader(episodeCount: 0, showCount: 0),
                        ),
                        SliverFillRemaining(
                          hasScrollBody: false,
                          child: _ErrorBody(
                            message: state.error!,
                            onRetry: () =>
                                context.read<FavBloc>().add(GetAllFav()),
                          ),
                        ),
                      ],
                    );
                  }

                  final allFavs = state.favListEoisodes;
                  final visibleItems = _filterFavs(allFavs);
                  final shows = _groupShows(visibleItems);
                  final isEmptyLibrary =
                      allFavs.isEmpty &&
                      state.requestState == RequestState.loaded;
                  final resume = _resumeItem(visibleItems);

                  return CustomScrollView(
                    physics: const BouncingScrollPhysics(
                      parent: AlwaysScrollableScrollPhysics(),
                    ),
                    slivers: [
                      SliverToBoxAdapter(
                        child: FavHeader(
                          episodeCount: visibleItems.length,
                          showCount: shows.length,
                          canPlay: visibleItems.isNotEmpty,
                          onPlayAll: () => _playVisible(visibleItems),
                          onShuffle: () =>
                              _playVisible(visibleItems, shuffle: true),
                          onSmartMix: () => openSmartMix(
                            context,
                            onPlay: widget.onSelectNew,
                          ),
                        ),
                      ),
                      if (!isEmptyLibrary) ...[
                        SliverToBoxAdapter(
                          child: FavSearchBar(
                            controller: _searchController,
                            query: _searchQuery,
                            onChanged: (value) =>
                                setState(() => _searchQuery = value),
                            onClear: () {
                              _searchController.clear();
                              setState(() => _searchQuery = '');
                            },
                          ),
                        ),
                        SliverToBoxAdapter(
                          child: FavFilterChips(
                            type: _type,
                            showsView: _showsView,
                            onTypeChanged: (value) =>
                                setState(() => _type = value),
                            onShowsViewChanged: (value) =>
                                setState(() => _showsView = value),
                          ),
                        ),
                      ],
                      if (isEmptyLibrary)
                        const SliverFillRemaining(
                          hasScrollBody: false,
                          child: FavEmptyState(),
                        )
                      else if (visibleItems.isEmpty)
                        SliverFillRemaining(
                          hasScrollBody: false,
                          child: FavEmptyState(filtered: _hasActiveFilters),
                        )
                      else
                        _LibrarySliver(
                          items: visibleItems,
                          shows: shows,
                          showsView: _showsView,
                          progress: _progress,
                          resume: resume,
                          episodeOf: _episodeOf,
                          onResume: (fav) => _playFav(
                            fav,
                            queue: visibleItems,
                            expandSeries: true,
                          ),
                          onEpisodeTap: (fav) => _playFav(
                            fav,
                            queue: visibleItems,
                            expandSeries: true,
                          ),
                          onShowTap: (group) => _playFav(
                            group.items.first,
                            queue: group.items,
                            expandSeries: group.items.length <= 1,
                          ),
                        ),
                    ],
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _playVisible(
    List<FavModel> items, {
    bool shuffle = false,
  }) async {
    final queue = [
      for (final item in items) _episodeOf(item),
    ].where((e) => e.hasPlayableMedia || isQuranEpisode(e)).toList();
    if (queue.isEmpty) return;
    if (shuffle) queue.shuffle();
    await _onPodcastSelected(
      queue.first,
      queue,
      expandSeries: false,
    );
  }

  Future<void> _playFav(
    FavModel fav, {
    required List<FavModel> queue,
    required bool expandSeries,
  }) async {
    final episode = _episodeOf(fav);
    final episodes = [
      for (final item in queue) _episodeOf(item),
    ];
    await _onPodcastSelected(
      episode,
      episodes,
      expandSeries: expandSeries,
      progress: _progress[fav.uuid ?? ''],
    );
  }

  PodcastSeriesModel _mapToSeries(FavModel favItem) {
    final name = (favItem.podcastName ?? '').trim();
    return PodcastSeriesModel(
      uuid: favItem.uuid ?? '',
      name: name.isNotEmpty ? name : (favItem.subtitle ?? ''),
      description: favItem.description ?? '',
      imageUrl: favItem.imageUrl ?? '',
      episodes: favItem.podcastSeries,
      genres: const [],
      popularityRank: '0',
    );
  }

  EpisodeModel _mapToEpisode(FavModel favItem, PodcastSeriesModel series) {
    final foundEpisode = favItem.podcastSeries.cast<EpisodeModel?>().firstWhere(
      (e) => e?.uuid == favItem.uuid,
      orElse: () => null,
    );

    final seriesId = (foundEpisode?.userId ?? favItem.seriesId ?? '').trim();
    final fromFound = (foundEpisode?.podcastName ?? '').trim();
    final fromFav = (favItem.podcastName ?? '').trim();
    final podcastName = fromFound.isNotEmpty
        ? fromFound
        : fromFav.isNotEmpty
            ? fromFav
            : series.name;

    return (foundEpisode ??
            EpisodeModel(
              uuid: favItem.uuid ?? '',
              title: favItem.subtitle ?? '',
              description: favItem.description ?? '',
              mediaUrl: favItem.audioUrl ?? '',
              imageUrl: favItem.imageUrl ?? '',
              rating: 0,
              source: favItem.source,
              podcastName: podcastName,
              categoryName: favItem.categoryName ?? '',
              contentType:
                  (favItem.audioUrl?.contains('youtube') == true ||
                      favItem.audioUrl?.contains('youtu.be') == true)
                  ? ContentType.youtube
                  : ContentType.audio,
            ))
        .copyWith(
          userId: seriesId.isNotEmpty ? seriesId : foundEpisode?.userId,
          source: foundEpisode?.source ?? favItem.source,
          podcastName: podcastName,
          categoryName: (foundEpisode?.categoryName.trim().isNotEmpty ?? false)
              ? foundEpisode!.categoryName
              : (favItem.categoryName ?? ''),
        );
  }

  void _showVideoOverlay(EpisodeModel episode) {
    VideoOverlay.show(
      context,
      episode,
      useTelevisionChrome: VideoOverlay.useTelevisionChromeFor(episode),
    );
  }

  Future<void> _onPodcastSelected(
    EpisodeModel podcast,
    List<EpisodeModel> episodes, {
    bool expandSeries = true,
    Duration? progress,
  }) async {
    if (VideoOverlay.opensFor(podcast)) {
      _showVideoOverlay(podcast);
      return;
    }

    if (_openingEpisode) return;

    var seriesId = (podcast.userId ?? '').trim().isNotEmpty
        ? podcast.userId!.trim()
        : podcast.uuid.trim();

    var queue = _longestQueue(podcast, episodes);

    if (isQuranEpisode(podcast)) {
      final premium = context.read<PremiumCubit>().state.isPremium;
      podcast = accessibleQuranEpisode(podcast, isPremium: premium);
      queue = expandSeries
          ? allQuranSurahEpisodes(reciter: reciterForEpisode(podcast))
          : queue;
    } else if (expandSeries) {
      final cached = _queueFromHomeBloc(podcast);
      if (cached.length > queue.length) queue = cached;
    }

    if (expandSeries &&
        !isQuranEpisode(podcast) &&
        queue.where((e) => e.hasPlayableMedia).length <= 1) {
      _openingEpisode = true;
      try {
        final fetched = await _fetchSeriesQueue(podcast, seriesId);
        if (fetched.length > queue.length) queue = fetched;
        final resolvedSeries = queue
            .map((e) => (e.userId ?? '').trim())
            .firstWhere((id) => id.isNotEmpty, orElse: () => seriesId);
        if (resolvedSeries.isNotEmpty) seriesId = resolvedSeries;
      } finally {
        _openingEpisode = false;
      }
      if (!mounted) return;
    }

    queue = [
      for (final episode in queue)
        episode.copyWith(
          userId: (episode.userId ?? '').trim().isNotEmpty
              ? episode.userId
              : seriesId,
        ),
    ];
    if (!queue.any((e) => e.uuid == podcast.uuid)) {
      queue = [
        podcast.copyWith(
          userId: seriesId.isNotEmpty ? seriesId : podcast.userId,
        ),
        ...queue,
      ];
    }

    if (queue.length > 1 && mounted) {
      context.read<HomeBloc>().add(
        SeedPodcastEpisodesEvent(
          keys: [
            if (seriesId.isNotEmpty) seriesId,
            podcast.uuid,
          ],
          episodes: queue,
          page: 1,
          reachedMax: queue.length < 25,
        ),
      );
    }

    final selected = queue.firstWhere(
      (e) => e.uuid == podcast.uuid,
      orElse: () => podcast,
    );
    widget.onSelectNew(
      selected.copyWith(
        userId: seriesId.isNotEmpty ? seriesId : selected.userId,
        source: selected.source ?? podcast.source,
      ),
      progress ?? Duration.zero,
      queue,
    );
  }

  List<EpisodeModel> _longestQueue(
    EpisodeModel podcast,
    List<EpisodeModel> episodes,
  ) {
    final queue = episodes.any((e) => e.uuid == podcast.uuid)
        ? List<EpisodeModel>.from(episodes)
        : <EpisodeModel>[podcast, ...episodes];
    return queue;
  }

  List<EpisodeModel> _queueFromHomeBloc(EpisodeModel podcast) {
    final state = context.read<HomeBloc>().state;
    List<EpisodeModel> best = [];
    final keys = <String>{
      (podcast.userId ?? '').trim(),
      podcast.uuid.trim(),
    };
    for (final key in keys) {
      if (key.isEmpty) continue;
      final list = state.podcastEpisodes[key] ?? const <EpisodeModel>[];
      if (list.length > best.length) best = list;
    }
    for (final list in state.podcastEpisodes.values) {
      if (list.any((e) => e.uuid == podcast.uuid) && list.length > best.length) {
        best = list;
      }
    }
    return best;
  }

  Future<List<EpisodeModel>> _fetchSeriesQueue(
    EpisodeModel podcast,
    String seriesId,
  ) async {
    List<EpisodeModel> best = [];
    final ids = <String>{
      if (seriesId.trim().isNotEmpty) seriesId.trim(),
      if (podcast.uuid.trim().isNotEmpty) podcast.uuid.trim(),
    };
    for (final id in ids) {
      final result = await sl<GetPodcastEpisodesUseCase>().call(
        id,
        page: 1,
        limitPerPage: 25,
      );
      final fetched = result.fold((_) => <EpisodeModel>[], (eps) => eps);
      if (fetched.length > best.length) best = fetched;
      if (best.length > 1) break;
    }
    return best;
  }
}

class _ShowGroup {
  _ShowGroup({
    required this.key,
    required this.name,
    required this.imageUrl,
    required this.kind,
    required this.items,
  });

  final String key;
  final String name;
  final String imageUrl;
  final FavTypeFilter kind;
  final List<FavModel> items;

  _ShowGroup copyWith({String? imageUrl}) {
    return _ShowGroup(
      key: key,
      name: name,
      imageUrl: imageUrl ?? this.imageUrl,
      kind: kind,
      items: items,
    );
  }
}

class _LibrarySliver extends StatelessWidget {
  const _LibrarySliver({
    required this.items,
    required this.shows,
    required this.showsView,
    required this.progress,
    required this.resume,
    required this.episodeOf,
    required this.onResume,
    required this.onEpisodeTap,
    required this.onShowTap,
  });

  final List<FavModel> items;
  final List<_ShowGroup> shows;
  final bool showsView;
  final Map<String, Duration> progress;
  final FavModel? resume;
  final EpisodeModel Function(FavModel) episodeOf;
  final ValueChanged<FavModel> onResume;
  final ValueChanged<FavModel> onEpisodeTap;
  final ValueChanged<_ShowGroup> onShowTap;

  @override
  Widget build(BuildContext context) {
    final resumeEpisode = resume == null ? null : episodeOf(resume!);
    final extra = resumeEpisode == null || showsView ? 0 : 1;
    final count = extra + (showsView ? shows.length : items.length);

    return SliverPadding(
      padding: const EdgeInsets.fromLTRB(0, 8, 0, 110),
      sliver: SliverList(
        delegate: SliverChildBuilderDelegate(
          (context, index) {
            if (extra == 1 &&
                index == 0 &&
                resume != null &&
                resumeEpisode != null) {
              return FavResumeBanner(
                episode: resumeEpisode,
                onTap: () => onResume(resume!),
              );
            }
            final i = index - extra;
            if (showsView) {
              final group = shows[i];
              return FavShowTile(
                name: group.name,
                imageUrl: group.imageUrl,
                episodeCount: group.items.length,
                isQuran: group.kind == FavTypeFilter.quran,
                isVideo: group.kind == FavTypeFilter.video,
                onPlay: () => onShowTap(group),
              );
            }
            final favItem = items[i];
            final episode = episodeOf(favItem);
            return FavEpisodeTile(
              episode: episode,
              seriesEpisodes: favItem.podcastSeries.cast<EpisodeModel>(),
              progress: progress[favItem.uuid],
              onTap: () => onEpisodeTap(favItem),
            );
          },
          childCount: count,
        ),
      ),
    );
  }
}

class _LibraryShimmer extends StatelessWidget {
  const _LibraryShimmer();

  @override
  Widget build(BuildContext context) {
    return ListView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 110),
      itemCount: 6,
      itemBuilder: (context, index) {
        return Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: Container(
            height: 96,
            decoration: BoxDecoration(
              color: HomePageTheme.surface,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: HomePageTheme.hairline),
            ),
          ),
        );
      },
    );
  }
}

class _ErrorBody extends StatelessWidget {
  const _ErrorBody({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 72,
              height: 72,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: const Color(0xFFE53935).withValues(alpha: 0.12),
              ),
              child: const Icon(
                Icons.error_outline_rounded,
                size: 34,
                color: Color(0xFFE53935),
              ),
            ),
            const SizedBox(height: 16),
            Text(
              message,
              textAlign: TextAlign.center,
              style: TextStyle(
                color: HomePageTheme.inkPrimary,
                fontWeight: FontWeight.w600,
                fontSize: 14,
              ),
            ),
            const SizedBox(height: 16),
            FilledButton.tonal(
              onPressed: onRetry,
              child: Text(AppTexts.tryAgain),
            ),
          ],
        ),
      ),
    );
  }
}
