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

  Future<void> _renameCoach() async {
    final cubit = context.read<CoachCubit>();
    final current = cubit.state;
    if (!current.hasCoach || current.saving) return;

    final controller = TextEditingController(text: current.displayName);
    final saved = await showDialog<String>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          backgroundColor: HomePageTheme.surface,
          title: Text(AppTexts.coachRenameTitle),
          content: TextField(
            controller: controller,
            autofocus: true,
            maxLength: 24,
            textCapitalization: TextCapitalization.words,
            decoration: InputDecoration(
              hintText: AppTexts.coachRenameHint,
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: Text(AppTexts.cancel),
            ),
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, controller.text),
              child: Text(AppTexts.saveChanges),
            ),
          ],
        );
      },
    );
    controller.dispose();
    if (saved == null || !mounted) return;
    final changed = await cubit.renameCoach(saved);
    if (!mounted || !changed) return;
    Toasts.displayToast(AppTexts.coachNameUpdated);
  }

  Future<void> _editInterests() async {
    final cubit = context.read<CoachCubit>();
    final current = cubit.state;
    if (!current.hasCoach || current.saving) return;

    final selected = current.focusCategories.map((c) => c.name).toSet();
    final saved = await showDialog<Set<String>>(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (dialogContext, setLocal) {
            return AlertDialog(
              backgroundColor: HomePageTheme.surface,
              title: Text(AppTexts.coachInterestsTitle),
              content: SizedBox(
                width: double.maxFinite,
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        AppTexts.coachInterestsHint,
                        style: TextStyle(
                          fontSize: 13,
                          height: 1.35,
                          color: HomePageTheme.inkMuted,
                        ),
                      ),
                      const SizedBox(height: 12),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          for (final category in ListeningCategory.values)
                            FilterChip(
                              label: Text(category.displayName),
                              selected: selected.contains(category.name),
                              showCheckmark: false,
                              selectedColor: current.character.primary
                                  .withValues(alpha: 0.18),
                              labelStyle: TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w600,
                                color: selected.contains(category.name)
                                    ? current.character.primary
                                    : HomePageTheme.inkPrimary,
                              ),
                              onSelected: (on) {
                                setLocal(() {
                                  if (on) {
                                    selected.add(category.name);
                                  } else {
                                    selected.remove(category.name);
                                  }
                                });
                              },
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () {
                    setLocal(() {
                      selected
                        ..clear()
                        ..addAll(
                          current.character.focusCategories.map((c) => c.name),
                        );
                    });
                  },
                  child: Text(AppTexts.coachInterestsDefaults),
                ),
                TextButton(
                  onPressed: () => Navigator.pop(dialogContext),
                  child: Text(AppTexts.cancel),
                ),
                TextButton(
                  onPressed: () => Navigator.pop(dialogContext, {...selected}),
                  child: Text(AppTexts.saveChanges),
                ),
              ],
            );
          },
        );
      },
    );
    if (saved == null || !mounted) return;
    final changed = await cubit.setCoachInterests(saved.toList());
    if (!mounted || !changed) return;
    Toasts.displayToast(AppTexts.coachInterestsUpdated);
    _findPlaylist(restart: true);
  }

  Future<void> _selectCoach(CoachCharacter coach) async {
    final cubit = context.read<CoachCubit>();
    if (cubit.state.saving || cubit.state.coachId == coach.storageId) return;
    HapticFeedback.selectionClick();
    await cubit.selectCoach(coach.storageId);
    if (!mounted) return;
    Toasts.displayToast(AppTexts.coachUpdated);
    if (!mounted) return;
    _findPlaylist(restart: true);
  }

  Future<void> _findPlaylist({bool auto = false, bool restart = false}) async {
    if (_finding && !restart) return;
    final coachState = context.read<CoachCubit>().state;
    final coach = _coachOf(coachState);
    final categories = coachState.hasCustomInterests
        ? coachState.focusCategories
        : coach.recommendCategories(widget.userInterests);
    final fallbackCategory = categories.isNotEmpty
        ? categories.first
        : coach.focusCategories.first;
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
              : fallbackCategory,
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
            : fallbackCategory;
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
        if (item.episode.hasPlayableMedia) _withPlaybackSource(item.episode),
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
        final focus = state.focusCategories;
        final categories =
            playlist?.categories.toList() ??
            (state.hasCustomInterests
                ? focus
                : coach.recommendCategories(widget.userInterests));
        final categoryLabel = categories.isEmpty
            ? ''
            : categories.map((c) => c.displayName).take(3).join(' · ');

        return Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
          child: Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: HomePageTheme.surface,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: HomePageTheme.hairline),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Header: avatar, title + hint, points.
                Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    CartoonCoachAvatar(character: coach, size: 52),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Flexible(
                                child: GestureDetector(
                                  onTap: state.hasCoach && !state.saving
                                      ? _renameCoach
                                      : null,
                                  child: Text(
                                    state.hasCoach
                                        ? AppTexts.coachCompanionHello(
                                            state.displayName,
                                          )
                                        : AppTexts.coachPickTitle,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 15,
                                      fontWeight: FontWeight.w700,
                                      color: HomePageTheme.inkPrimary,
                                    ),
                                  ),
                                ),
                              ),
                              if (state.hasCoach)
                                IconButton(
                                  tooltip: AppTexts.coachRenameTitle,
                                  visualDensity: VisualDensity.compact,
                                  padding: EdgeInsets.zero,
                                  constraints: const BoxConstraints(
                                    minWidth: 32,
                                    minHeight: 32,
                                  ),
                                  onPressed: state.saving ? null : _renameCoach,
                                  icon: Icon(
                                    Icons.edit_rounded,
                                    size: 16,
                                    color: HomePageTheme.inkMuted,
                                  ),
                                ),
                            ],
                          ),
                          const SizedBox(height: 2),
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
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 12.5,
                              height: 1.3,
                              color: HomePageTheme.inkMuted,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    AnimatedSwitcher(
                      duration: const Duration(milliseconds: 320),
                      transitionBuilder: (child, anim) => ScaleTransition(
                        scale: anim,
                        child: FadeTransition(opacity: anim, child: child),
                      ),
                      child: Container(
                        key: ValueKey('pts_${state.points}'),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: coach.primary.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text(
                          AppTexts.coachPointsShort(state.points),
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            color: coach.primary,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Text(
                  state.hasCoach ? AppTexts.coachChange : AppTexts.coachPickTitle,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: HomePageTheme.inkMuted,
                  ),
                ),
                const SizedBox(height: 8),
                SizedBox(
                  height: 100,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    itemCount: CoachCharacter.catalog.length,
                    separatorBuilder: (_, _) => const SizedBox(width: 10),
                    itemBuilder: (context, index) {
                      final item = CoachCharacter.catalog[index];
                      final selected = state.coachId == item.storageId;
                      return _CoachIconChoice(
                        coach: item,
                        label: selected ? state.displayName : item.name,
                        selected: selected,
                        enabled: !state.saving,
                        onTap: () => _selectCoach(item),
                      );
                    },
                  ),
                ),
                if (state.hasCoach) ...[
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          AppTexts.coachInterestsTitle,
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: HomePageTheme.inkMuted,
                          ),
                        ),
                      ),
                      IconButton(
                        tooltip: AppTexts.coachInterestsTitle,
                        visualDensity: VisualDensity.compact,
                        padding: EdgeInsets.zero,
                        constraints: const BoxConstraints(
                          minWidth: 32,
                          minHeight: 32,
                        ),
                        onPressed: state.saving ? null : _editInterests,
                        icon: Icon(
                          Icons.tune_rounded,
                          size: 16,
                          color: HomePageTheme.inkMuted,
                        ),
                      ),
                    ],
                  ),
                  SizedBox(
                    height: 32,
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      itemCount: focus.length,
                      separatorBuilder: (_, _) => const SizedBox(width: 8),
                      itemBuilder: (context, index) {
                        return ActionChip(
                          label: Text(focus[index].displayName),
                          labelStyle: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: coach.primary,
                          ),
                          backgroundColor: coach.primary.withValues(
                            alpha: 0.12,
                          ),
                          side: BorderSide.none,
                          visualDensity: VisualDensity.compact,
                          onPressed: state.saving ? null : _editInterests,
                        );
                      },
                    ),
                  ),
                ],
                // Playlist / loading.
                if (_finding) ...[
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: coach.primary,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          AppTexts.coachFindingPlaylist,
                          style: TextStyle(
                            fontSize: 12.5,
                            color: HomePageTheme.inkMuted,
                          ),
                        ),
                      ),
                    ],
                  ),
                ] else if (playlist != null && playlist.items.isNotEmpty) ...[
                  const SizedBox(height: 14),
                  _PlaylistPreview(
                    playlist: playlist,
                    coach: coach,
                    onSelectEpisode: (episode) =>
                        _listenPlaylist(startFrom: episode),
                  ),
                ],
                const SizedBox(height: 14),
                // Actions: one primary button, two quiet text actions.
                Row(
                  children: [
                    Expanded(
                      child: FilledButton(
                        onPressed: _finding ? null : _listenPlaylist,
                        style: FilledButton.styleFrom(
                          backgroundColor: coach.primary,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 11),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                        child: Text(
                          AppTexts.coachStartPlaylist,
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 6),
                    IconButton(
                      tooltip: AppTexts.coachAnotherPick,
                      onPressed: _finding ? null : () => _findPlaylist(),
                      icon: Icon(
                        Icons.refresh_rounded,
                        color: HomePageTheme.inkMuted,
                      ),
                    ),
                    if (widget.onWriteReflection != null)
                      IconButton(
                        tooltip: AppTexts.coachWriteUnderstanding,
                        onPressed: widget.onWriteReflection,
                        icon: Icon(
                          Icons.edit_note_rounded,
                          color: HomePageTheme.inkMuted,
                        ),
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
    return SizedBox(
      height: 64,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: playlist.items.length,
        separatorBuilder: (_, __) => const SizedBox(width: 10),
        itemBuilder: (context, index) {
          final item = playlist.items[index];
          final cover = item.coverUrl;
          final title = plainEpisodeTitle(item.episode.title);
          final canPlay =
              onSelectEpisode != null && item.episode.hasPlayableMedia;

          return InkWell(
            onTap: canPlay ? () => onSelectEpisode!(item.episode) : null,
            borderRadius: BorderRadius.circular(12),
            child: Opacity(
              opacity: canPlay ? 1 : 0.5,
              child: SizedBox(
                width: 170,
                child: Row(
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(12),
                      child: cover.isNotEmpty
                          ? CompactCachedImage(
                              imageUrl: cover,
                              width: 56,
                              height: 56,
                              fit: BoxFit.cover,
                            )
                          : Container(
                              width: 56,
                              height: 56,
                              color: coach.primary.withValues(alpha: 0.14),
                              child: Icon(
                                Icons.headphones_rounded,
                                color: coach.primary,
                              ),
                            ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            title,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w600,
                              height: 1.25,
                              color: HomePageTheme.inkPrimary,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            item.category.displayName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 10.5,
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
          );
        },
      ),
    );
  }
}

class _CoachIconChoice extends StatelessWidget {
  const _CoachIconChoice({
    required this.coach,
    required this.label,
    required this.selected,
    required this.enabled,
    required this.onTap,
  });

  final CoachCharacter coach;
  final String label;
  final bool selected;
  final bool enabled;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 68,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: enabled ? onTap : null,
          borderRadius: BorderRadius.circular(16),
          child: Column(
            children: [
              AnimatedContainer(
                duration: const Duration(milliseconds: 180),
                padding: const EdgeInsets.all(2),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: selected ? coach.primary : HomePageTheme.hairline,
                    width: selected ? 2.5 : 1,
                  ),
                ),
                child: CartoonCoachAvatar(
                  character: coach,
                  size: 48,
                  animate: selected,
                  selected: selected,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
                  color: selected ? coach.primary : HomePageTheme.inkMuted,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
