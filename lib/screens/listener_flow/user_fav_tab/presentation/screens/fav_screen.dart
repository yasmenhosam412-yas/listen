import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:liste/core/monetization/premium_cubit.dart';
import 'package:liste/core/services/service_locator.dart';
import 'package:liste/core/utils/app_texts.dart';
import 'package:liste/core/utils/bloc_enum.dart';
import 'package:liste/core/utils/enums.dart';
import 'package:liste/screens/listener_flow/published_tab/presentation/widgets/video_overlay.dart';
import 'package:liste/screens/listener_flow/audio_books/quran_playback.dart';
import 'package:liste/screens/listener_flow/user_fav_tab/data/models/fav_model.dart';
import 'package:liste/screens/listener_flow/user_fav_tab/presentation/controller/fav_bloc.dart';
import 'package:liste/screens/listener_flow/user_fav_tab/presentation/controller/fav_event.dart';
import 'package:liste/screens/listener_flow/user_fav_tab/presentation/controller/fav_state.dart';
import 'package:liste/screens/listener_flow/user_fav_tab/presentation/widgets/fav_empty_state.dart';
import 'package:liste/screens/listener_flow/user_fav_tab/presentation/widgets/fav_filter_chips.dart';
import 'package:liste/screens/listener_flow/user_fav_tab/presentation/widgets/fav_grid_card.dart';
import 'package:liste/screens/listener_flow/user_fav_tab/presentation/widgets/fav_header.dart';
import 'package:liste/screens/listener_flow/user_fav_tab/presentation/widgets/fav_search_bar.dart';
import 'package:liste/screens/listener_flow/user_home_tab/data/models/popular_content_model.dart';
import 'package:liste/screens/listener_flow/user_home_tab/domain/usecases/get_podcast_episodes_usecase.dart';
import 'package:liste/screens/listener_flow/user_home_tab/presentation/controller/home_bloc.dart';
import 'package:liste/screens/listener_flow/user_home_tab/presentation/controller/home_event.dart';
import 'package:liste/screens/listener_flow/user_home_tab/presentation/screens/home_page_utils.dart';
import 'package:liste/screens/listener_flow/user_home_tab/presentation/screens/widgets/grid_shimmer.dart';
import 'package:liste/screens/listener_flow/user_home_tab/presentation/screens/widgets/home_page_theme.dart';
import 'package:liste/screens/listener_flow/user_home_tab/presentation/screens/widgets/home_section_header.dart';

class FavScreen extends StatefulWidget {
  final Function(
    EpisodeModel episode,
    Duration progress,
    List<EpisodeModel> episodes,
  )
  onSelectNew;

  const FavScreen({super.key, required this.onSelectNew});

  @override
  State<FavScreen> createState() => _FavScreenState();
}

class _FavScreenState extends State<FavScreen> {
  EpisodeModel? selectedPodcast;
  String _searchQuery = '';
  bool _quranOnly = false;
  bool _openingEpisode = false;

  @override
  void initState() {
    super.initState();
    context.read<FavBloc>().add(GetAllFav());
  }

  bool get _hasActiveFilters => _searchQuery.isNotEmpty || _quranOnly;

  List<FavModel> _filterFavs(List<FavModel> allFavs) {
    return allFavs.where((favItem) {
      final series = _mapToSeries(favItem);
      final episode = _mapToEpisode(favItem, series);
      if (_quranOnly && !isQuranEpisode(episode)) return false;
      if (_searchQuery.isEmpty) return true;
      final query = _searchQuery.toLowerCase().trim();
      final title = episode.title.toLowerCase();
      final description = episode.description.toLowerCase();
      return title.contains(query) || description.contains(query);
    }).toList();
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
              child: BlocBuilder<FavBloc, FavState>(
                builder: (context, state) {
                  if (state.requestState == RequestState.loading &&
                      state.favListEoisodes.isEmpty) {
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        FavHeader(itemCount: 0, quranOnly: false),
                        const Expanded(
                          child: Padding(
                            padding: EdgeInsets.all(16),
                            child: GridShimmer(),
                          ),
                        ),
                      ],
                    );
                  }

                  if (state.error != null && state.favListEoisodes.isEmpty) {
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        FavHeader(itemCount: 0, quranOnly: false),
                        Expanded(child: _ErrorBody(message: state.error!)),
                      ],
                    );
                  }

                  final allFavs = state.favListEoisodes;
                  final visibleItems = _filterFavs(allFavs);
                  final isEmptyLibrary =
                      allFavs.isEmpty &&
                      state.requestState == RequestState.loaded;

                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      FavHeader(
                        itemCount: visibleItems.length,
                        quranOnly: _quranOnly,
                      ),
                      if (!isEmptyLibrary) ...[
                        FavSearchBar(
                          query: _searchQuery,
                          onChanged: (value) =>
                              setState(() => _searchQuery = value),
                          onClear: () => setState(() => _searchQuery = ''),
                        ),
                        FavFilterChips(
                          quranOnly: _quranOnly,
                          hasActiveFilters: _hasActiveFilters,
                          onQuranOnlyChanged: (value) =>
                              setState(() => _quranOnly = value),
                          onClearFilters: () => setState(() {
                            _searchQuery = '';
                            _quranOnly = false;
                          }),
                        ),
                        Padding(
                          padding: const EdgeInsets.fromLTRB(16, 10, 16, 0),
                          child: HomeSectionHeader(
                            title: _quranOnly
                                ? AppTexts.quranOnly
                                : AppTexts.favourites,
                          ),
                        ),
                      ],
                      Expanded(
                        child: isEmptyLibrary
                            ? const FavEmptyState()
                            : visibleItems.isEmpty
                            ? FavEmptyState(filtered: _hasActiveFilters)
                            : _FavoritesGrid(
                                items: visibleItems,
                                onPodcastSelected: _onPodcastSelected,
                                mapToSeries: _mapToSeries,
                                mapToEpisode: _mapToEpisode,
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

  PodcastSeriesModel _mapToSeries(dynamic favItem) {
    return PodcastSeriesModel(
      uuid: favItem.uuid,
      name: favItem.subtitle,
      description: favItem.description,
      imageUrl: favItem.imageUrl,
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

    return (foundEpisode ??
            EpisodeModel(
              uuid: favItem.uuid ?? '',
              title: favItem.subtitle ?? '',
              description: favItem.description ?? '',
              mediaUrl: favItem.audioUrl ?? '',
              imageUrl: favItem.imageUrl ?? '',
              rating: 0,
              source: favItem.source,
              contentType:
                  (favItem.audioUrl?.contains('youtube') == true ||
                      favItem.audioUrl?.contains('youtu.be') == true)
                  ? ContentType.youtube
                  : ContentType.audio,
            ))
        .copyWith(
          userId: seriesId.isNotEmpty ? seriesId : foundEpisode?.userId,
          source: (foundEpisode?.source ?? favItem.source),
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
    List<EpisodeModel> episodes,
  ) async {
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
      queue = allQuranSurahEpisodes(reciter: reciterForEpisode(podcast));
    } else {
      final cached = _queueFromHomeBloc(podcast);
      if (cached.length > queue.length) queue = cached;
    }

    if (!isQuranEpisode(podcast) && queue.where((e) => e.hasPlayableMedia).length <= 1) {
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

    setState(() => selectedPodcast = podcast);
    final selected = queue.firstWhere(
      (e) => e.uuid == podcast.uuid,
      orElse: () => podcast,
    );
    widget.onSelectNew(
      selected.copyWith(
        userId: seriesId.isNotEmpty ? seriesId : selected.userId,
        source: selected.source ?? podcast.source,
      ),
      Duration.zero,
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
        forceRefresh: true,
      );
      final fetched = result.fold((_) => <EpisodeModel>[], (eps) => eps);
      if (fetched.length > best.length) best = fetched;
      if (best.length > 1) break;
    }
    return best;
  }
}

class _FavoritesGrid extends StatelessWidget {
  const _FavoritesGrid({
    required this.items,
    required this.onPodcastSelected,
    required this.mapToSeries,
    required this.mapToEpisode,
  });

  final List<FavModel> items;
  final void Function(EpisodeModel, List<EpisodeModel>) onPodcastSelected;
  final PodcastSeriesModel Function(dynamic) mapToSeries;
  final EpisodeModel Function(FavModel, PodcastSeriesModel) mapToEpisode;

  @override
  Widget build(BuildContext context) {
    return GridView.builder(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 110),
      physics: const BouncingScrollPhysics(),
      itemCount: items.length,
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        crossAxisSpacing: 12,
        mainAxisSpacing: 12,
        childAspectRatio: 0.74,
      ),
      itemBuilder: (context, index) {
        final favItem = items[index];
        final series = mapToSeries(favItem);
        final episode = mapToEpisode(favItem, series);
        final seriesEpisodes = favItem.podcastSeries.cast<EpisodeModel>();

        return FavGridCard(
          episode: episode,
          seriesEpisodes: seriesEpisodes,
          isQuran: isQuranEpisode(episode),
          isYoutube: episode.contentType == ContentType.youtube,
          onTap: () => onPodcastSelected(episode, seriesEpisodes),
        );
      },
    );
  }
}

class _ErrorBody extends StatelessWidget {
  const _ErrorBody({required this.message});

  final String message;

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
          ],
        ),
      ),
    );
  }
}
