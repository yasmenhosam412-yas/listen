import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:liste/core/coach/coach_character.dart';
import 'package:liste/core/coach/coach_cubit.dart';
import 'package:liste/core/coach/coach_playlist.dart';
import 'package:liste/core/coach/coach_points_store.dart';
import 'package:liste/core/coach/widgets/cartoon_coach_avatar.dart';
import 'package:liste/core/services/service_locator.dart';
import 'package:liste/core/utils/app_texts.dart';
import 'package:liste/core/utils/enums.dart';
import 'package:liste/core/utils/toasts.dart';
import 'package:liste/core/widgets/compact_cached_image.dart';
import 'package:liste/screens/listener_flow/user_home_tab/data/models/popular_content_model.dart';
import 'package:liste/screens/listener_flow/user_home_tab/domain/usecases/get_podcast_by_genres.dart';
import 'package:liste/screens/listener_flow/user_home_tab/presentation/screens/home_page_utils.dart';
import 'package:liste/screens/listener_flow/user_home_tab/presentation/screens/widgets/home_page_theme.dart';

class CoachCompanionCard extends StatefulWidget {
  const CoachCompanionCard({
    super.key,
    required this.userInterests,
    required this.seriesList,
    required this.lang,
    required this.onPlay,
    this.publishedSeries = const [],
    this.onWriteReflection,
  });

  final List<String> userInterests;
  final List<PodcastSeriesModel> seriesList;
  /// In-app published / talker series to mix into coach playlists.
  final List<PodcastSeriesModel> publishedSeries;
  final String lang;
  final void Function(EpisodeModel episode, List<EpisodeModel> episodes) onPlay;
  final VoidCallback? onWriteReflection;

  @override
  State<CoachCompanionCard> createState() => _CoachCompanionCardState();
}

class _CoachCompanionCardState extends State<CoachCompanionCard> {
  static const int _targetLength = 4;

  bool _finding = false;
  CoachPlaylist? _playlist;
  int _requestId = 0;

  CoachCharacter _coachOf(CoachState state) =>
      state.hasCoach ? state.character : CoachCharacter.catalog.first;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _findPlaylist(auto: true);
    });
  }

  @override
  void didUpdateWidget(covariant CoachCompanionCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    final interestsChanged =
        oldWidget.userInterests.join('|') != widget.userInterests.join('|');
    final listBecameAvailable =
        oldWidget.seriesList.isEmpty && widget.seriesList.isNotEmpty;
    final publishedBecameAvailable =
        oldWidget.publishedSeries.isEmpty && widget.publishedSeries.isNotEmpty;
    if ((interestsChanged || listBecameAvailable || publishedBecameAvailable) &&
        (_playlist == null || _playlist!.isEmpty) &&
        !_finding) {
      _findPlaylist(auto: true);
    }
  }

  Future<void> _findPlaylist({bool auto = false}) async {
    if (_finding) return;
    final coach = _coachOf(context.read<CoachCubit>().state);
    final categories = coach.recommendCategories(widget.userInterests);
    final id = ++_requestId;

    setState(() {
      _finding = true;
      if (!auto) _playlist = null;
    });

    final rnd = Random();
    final items = <CoachPlaylistItem>[];
    final seenEpisodes = <String>{};
    final seenSeries = <String>{};

    // Round-robin interests; alternate RSS/API with published talkers.
    var guard = 0;
    while (items.length < _targetLength && guard < _targetLength * 5) {
      guard++;
      final category = categories[items.length % categories.length];
      final preferPublished = items.length.isOdd || widget.seriesList.isEmpty;

      CoachPlaylistItem? pick;
      if (preferPublished) {
        pick = _pickPublishedItem(category, rnd, seenEpisodes, seenSeries);
        pick ??= await _pickRemoteItem(category, rnd, seenEpisodes, seenSeries);
      } else {
        pick = await _pickRemoteItem(category, rnd, seenEpisodes, seenSeries);
        pick ??= _pickPublishedItem(category, rnd, seenEpisodes, seenSeries);
      }
      if (!mounted || id != _requestId) return;
      if (pick == null) continue;

      final epId = pick.episode.uuid.trim();
      if (epId.isEmpty || !seenEpisodes.add(epId)) continue;
      final seriesId = pick.series?.uuid.trim() ?? '';
      if (seriesId.isNotEmpty) seenSeries.add(seriesId);
      items.add(pick);
    }

    // Fill remaining from published, then home feed.
    if (items.length < _targetLength) {
      final published = [...widget.publishedSeries]..shuffle(rnd);
      for (final series in published) {
        if (items.length >= _targetLength) break;
        final item = _itemFromPublishedSeries(
          series,
          categories.isNotEmpty
              ? categories[items.length % categories.length]
              : coach.focusCategories.first,
          rnd,
          seenEpisodes,
          seenSeries,
        );
        if (item == null) continue;
        final epId = item.episode.uuid.trim();
        if (!seenEpisodes.add(epId)) continue;
        final seriesId = item.series?.uuid.trim() ?? '';
        if (seriesId.isNotEmpty) seenSeries.add(seriesId);
        items.add(item);
      }
    }

    if (items.length < _targetLength) {
      final shuffled = [...widget.seriesList]..shuffle(rnd);
      for (final series in shuffled) {
        if (items.length >= _targetLength) break;
        final seriesId = series.uuid.trim();
        if (seriesId.isEmpty || seenSeries.contains(seriesId)) continue;
        final episode = surpriseEpisodeFromSeries(series);
        final epId = episode.uuid.trim();
        if (epId.isEmpty || !episode.hasPlayableMedia) continue;
        if (!seenEpisodes.add(epId)) continue;
        seenSeries.add(seriesId);
        final category = categories.isNotEmpty
            ? categories[items.length % categories.length]
            : coach.focusCategories.first;
        items.add(
          CoachPlaylistItem(
            episode: episode,
            category: category,
            series: series,
          ),
        );
      }
    }

    if (!mounted || id != _requestId) return;

    if (items.isEmpty) {
      setState(() {
        _finding = false;
        _playlist = null;
      });
      if (!auto) Toasts.displayToast(AppTexts.coachRecommendEmpty);
      return;
    }

    final playlistId =
        'coach_${DateTime.now().millisecondsSinceEpoch}_${items.map((e) => e.episode.uuid).join('_')}';

    setState(() {
      _finding = false;
      _playlist = CoachPlaylist(id: playlistId, items: items);
    });
  }

  CoachPlaylistItem? _pickPublishedItem(
    ListeningCategory category,
    Random rnd,
    Set<String> seenEpisodes,
    Set<String> seenSeries,
  ) {
    final matched = widget.publishedSeries
        .where(
          (s) =>
              s.uuid.trim().isNotEmpty &&
              !seenSeries.contains(s.uuid.trim()) &&
              talkerSeriesMatchesCategory(s, category),
        )
        .toList();
    final pool = matched.isNotEmpty
        ? matched
        : widget.publishedSeries
            .where(
              (s) =>
                  s.uuid.trim().isNotEmpty &&
                  !seenSeries.contains(s.uuid.trim()),
            )
            .toList();
    if (pool.isEmpty) return null;
    pool.shuffle(rnd);
    for (final series in pool) {
      final item = _itemFromPublishedSeries(
        series,
        category,
        rnd,
        seenEpisodes,
        seenSeries,
      );
      if (item != null) return item;
    }
    return null;
  }

  CoachPlaylistItem? _itemFromPublishedSeries(
    PodcastSeriesModel series,
    ListeningCategory category,
    Random rnd,
    Set<String> seenEpisodes,
    Set<String> seenSeries,
  ) {
    final seriesId = series.uuid.trim();
    if (seriesId.isEmpty || seenSeries.contains(seriesId)) return null;

    final candidates = series.episodes
        .where(
          (e) =>
              e.isListableEpisode &&
              e.hasPlayableMedia &&
              e.uuid.trim().isNotEmpty &&
              !seenEpisodes.contains(e.uuid.trim()),
        )
        .toList();
    if (candidates.isEmpty) return null;

    final episode = candidates[rnd.nextInt(candidates.length)];
    final sourced = episode.copyWith(
      source: episode.contentType == ContentType.rss ? 'RSS' : 'Published',
    );
    return CoachPlaylistItem(
      episode: sourced,
      category: category,
      series: series,
    );
  }

  Future<CoachPlaylistItem?> _pickRemoteItem(
    ListeningCategory category,
    Random rnd,
    Set<String> seenEpisodes,
    Set<String> seenSeries,
  ) async {
    final series = await _resolveSeries(category, rnd, seenSeries);
    if (series == null) return null;
    final episode = surpriseEpisodeFromSeries(series);
    final epId = episode.uuid.trim();
    if (epId.isEmpty || !episode.hasPlayableMedia) return null;
    if (seenEpisodes.contains(epId)) return null;
    return CoachPlaylistItem(
      episode: episode,
      category: category,
      series: series,
    );
  }

  Future<PodcastSeriesModel?> _resolveSeries(
    ListeningCategory category,
    Random rnd,
    Set<String> seenSeries,
  ) async {
    final result = await sl<GetPodcastByGenres>().call(
      category.genres,
      widget.lang,
      page: 1 + rnd.nextInt(3),
      limitPerPage: 20,
    );

    PodcastSeriesModel? pickFrom(List<PodcastSeriesModel> pool) {
      final fresh = pool
          .where(
            (s) =>
                s.uuid.trim().isNotEmpty &&
                !seenSeries.contains(s.uuid.trim()) &&
                s.episodes.any((e) => e.hasPlayableMedia),
          )
          .toList();
      if (fresh.isEmpty) return null;
      return fresh[rnd.nextInt(fresh.length)];
    }

    return result.fold(
      (_) => pickFrom(
        widget.seriesList
            .where((s) => seriesMatchesCategory(s, category))
            .toList(),
      ),
      (content) {
        final fromApi = pickFrom(content.podcastSeries);
        if (fromApi != null) return fromApi;
        return pickFrom(
          widget.seriesList
              .where((s) => seriesMatchesCategory(s, category))
              .toList(),
        );
      },
    );
  }

  void _listenPlaylist({EpisodeModel? startFrom}) {
    final playlist = _playlist;
    if (playlist == null || playlist.isEmpty) {
      _findPlaylist();
      return;
    }
    final playable = [
      for (final item in playlist.items)
        if (item.episode.hasPlayableMedia)
          _withPlaybackSource(item.episode),
    ];
    if (playable.isEmpty) {
      Toasts.displayToast(AppTexts.coachRecommendEmpty);
      _findPlaylist();
      return;
    }

    var startIndex = 0;
    if (startFrom != null) {
      final wanted = startFrom.uuid.trim();
      final i = playable.indexWhere((e) => e.uuid.trim() == wanted);
      if (i < 0) {
        Toasts.displayToast(AppTexts.selectSomethingToOpenFirst);
        return;
      }
      startIndex = i;
    }

    // Play from the tapped stop through the end so the coach playlist bonus
    // still applies to the remaining episodes.
    final queue = playable.sublist(startIndex);
    final start = queue.first;

    HapticFeedback.mediumImpact();
    context.read<CoachCubit>().beginPlaylist(
          playlistId: playlist.id,
          episodeIds: queue.map((e) => e.uuid).toList(),
        );
    widget.onPlay(start, queue);
  }

  EpisodeModel _withPlaybackSource(EpisodeModel episode) {
    final existing = (episode.source ?? '').trim();
    if (existing.isNotEmpty) return episode;
    if (episode.contentType == ContentType.rss) {
      return episode.copyWith(source: 'RSS');
    }
    if (episode.contentType == ContentType.youtube ||
        episode.contentType == ContentType.video) {
      return episode.copyWith(source: 'Published');
    }
    return episode;
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<CoachCubit, CoachState>(
      builder: (context, state) {
        if (!state.loaded) return const SizedBox.shrink();
        final coach = _coachOf(state);
        final playlist = _playlist;
        final categories = playlist?.categories.toList() ??
            coach.recommendCategories(widget.userInterests);
        final categoryLabel = categories.isEmpty
            ? ''
            : categories.map((c) => c.displayName).take(3).join(' · ');

        return Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
          child: Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(22),
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  coach.secondary.withValues(
                    alpha: HomePageTheme.isDark ? 0.35 : 0.95,
                  ),
                  coach.primary.withValues(
                    alpha: HomePageTheme.isDark ? 0.28 : 0.2,
                  ),
                ],
              ),
              border: Border.all(color: coach.primary.withValues(alpha: 0.35)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    CartoonCoachAvatar(character: coach, size: 78),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  state.hasCoach
                                      ? AppTexts.coachCompanionHello(coach.name)
                                      : AppTexts.coachPickTitle,
                                  style: TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.w800,
                                    color: HomePageTheme.inkPrimary,
                                  ),
                                ),
                              ),
                              AnimatedSwitcher(
                                duration: const Duration(milliseconds: 420),
                                transitionBuilder: (child, anim) {
                                  return ScaleTransition(
                                    scale: anim,
                                    child: FadeTransition(
                                      opacity: anim,
                                      child: child,
                                    ),
                                  );
                                },
                                child: Container(
                                  key: ValueKey('pts_${state.points}'),
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 4,
                                  ),
                                  decoration: BoxDecoration(
                                    color: coach.primary,
                                    borderRadius: BorderRadius.circular(999),
                                    boxShadow: [
                                      BoxShadow(
                                        color: coach.primary
                                            .withValues(alpha: 0.35),
                                        blurRadius: 8,
                                      ),
                                    ],
                                  ),
                                  child: Text(
                                    AppTexts.coachPointsShort(state.points),
                                    style: const TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w800,
                                      color: Colors.white,
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 4),
                          Text(
                            state.hasCoach
                                ? AppTexts.coachCompanionSuggestPlaylist(
                                    categoryLabel.isNotEmpty
                                        ? categoryLabel
                                        : (categories.isNotEmpty
                                            ? categories.first.displayName
                                            : ''),
                                    playlist?.length ?? _targetLength,
                                    CoachPointsStore.playlistPoints,
                                  )
                                : AppTexts.coachPickHint,
                            style: TextStyle(
                              fontSize: 13,
                              height: 1.35,
                              color: HomePageTheme.inkMuted,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                if (_finding)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    child: Row(
                      children: [
                        SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2.2,
                            color: coach.primary,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            AppTexts.coachFindingPlaylist,
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: HomePageTheme.inkMuted,
                            ),
                          ),
                        ),
                      ],
                    ),
                  )
                else if (playlist != null && playlist.items.isNotEmpty)
                  _PlaylistPreview(
                    playlist: playlist,
                    coach: coach,
                    onSelectEpisode: _finding
                        ? null
                        : (episode) => _listenPlaylist(startFrom: episode),
                  ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    _CoachActionChip(
                      label: AppTexts.coachStartPlaylist,
                      color: coach.primary,
                      onTap: _finding ? null : _listenPlaylist,
                    ),
                    _CoachActionChip(
                      label: AppTexts.coachAnotherPick,
                      color: coach.accent,
                      foreground: Colors.black87,
                      onTap: _finding ? null : () => _findPlaylist(),
                    ),
                    if (widget.onWriteReflection != null)
                      _CoachActionChip(
                        label: AppTexts.coachWriteUnderstanding,
                        color: HomePageTheme.surfaceMuted,
                        foreground: HomePageTheme.inkPrimary,
                        onTap: widget.onWriteReflection,
                      ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _PlaylistPreview extends StatelessWidget {
  const _PlaylistPreview({
    required this.playlist,
    required this.coach,
    this.onSelectEpisode,
  });

  final CoachPlaylist playlist;
  final CoachCharacter coach;
  final void Function(EpisodeModel episode)? onSelectEpisode;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: HomePageTheme.surface.withValues(alpha: 0.72),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: HomePageTheme.hairline),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                AppTexts.coachPlaylistForYou,
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  color: coach.primary,
                ),
              ),
              const Spacer(),
              Text(
                AppTexts.coachPlaylistCount(playlist.length),
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  color: HomePageTheme.inkMuted,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          SizedBox(
            height: 72,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: playlist.items.length,
              separatorBuilder: (_, __) => const SizedBox(width: 8),
              itemBuilder: (context, index) {
                final item = playlist.items[index];
                final cover = item.coverUrl;
                final title = plainEpisodeTitle(item.episode.title);
                final canPlay = onSelectEpisode != null &&
                    item.episode.hasPlayableMedia;

                return Material(
                  color: HomePageTheme.canvas.withValues(alpha: 0.65),
                  borderRadius: BorderRadius.circular(12),
                  child: InkWell(
                    onTap: canPlay
                        ? () => onSelectEpisode!(item.episode)
                        : null,
                    borderRadius: BorderRadius.circular(12),
                    child: Opacity(
                      opacity: canPlay || onSelectEpisode == null ? 1 : 0.5,
                      child: SizedBox(
                        width: 158,
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 8,
                          ),
                          child: Row(
                            children: [
                              ClipRRect(
                                borderRadius: BorderRadius.circular(10),
                                child: cover.isNotEmpty
                                    ? CompactCachedImage(
                                        imageUrl: cover,
                                        width: 52,
                                        height: 52,
                                        fit: BoxFit.cover,
                                      )
                                    : Container(
                                        width: 52,
                                        height: 52,
                                        color: coach.primary
                                            .withValues(alpha: 0.2),
                                        child: Icon(
                                          Icons.headphones_rounded,
                                          color: coach.primary,
                                        ),
                                      ),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Text(
                                      '${index + 1}. $title',
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w800,
                                        color: HomePageTheme.inkPrimary,
                                      ),
                                    ),
                                    Text(
                                      item.category.displayName,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        fontSize: 10,
                                        color: HomePageTheme.inkMuted,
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
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _CoachActionChip extends StatelessWidget {
  const _CoachActionChip({
    required this.label,
    required this.color,
    required this.onTap,
    this.foreground = Colors.white,
  });

  final String label;
  final Color color;
  final Color foreground;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: color,
      borderRadius: BorderRadius.circular(999),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(999),
        child: Opacity(
          opacity: onTap == null ? 0.55 : 1,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            child: Text(
              label,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w800,
                color: foreground,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
