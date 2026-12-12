import 'dart:async';

import 'package:easy_localization/easy_localization.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:liste/core/services/service_locator.dart';
import 'package:liste/core/utils/app_texts.dart';
import 'package:liste/core/utils/enums.dart';
import 'package:liste/core/utils/network_image_url_optimizer.dart';
import 'package:liste/core/widgets/compact_cached_image.dart';
import 'package:liste/main.dart';
import 'package:liste/screens/listener_flow/offline_library/offline_playback.dart';
import 'package:liste/screens/listener_flow/offline_library/presentation/offline_library_cubit.dart';
import 'package:liste/screens/listener_flow/playlists/playlist_store.dart';
import 'package:liste/screens/listener_flow/user_fav_tab/data/models/fav_model.dart';
import 'package:liste/screens/listener_flow/user_fav_tab/presentation/controller/fav_bloc.dart';
import 'package:liste/screens/listener_flow/user_fav_tab/presentation/controller/fav_event.dart';
import 'package:liste/screens/listener_flow/user_home_tab/data/models/popular_content_model.dart';
import 'package:liste/screens/listener_flow/user_home_tab/domain/usecases/get_podcast_episodes_usecase.dart';
import 'package:liste/screens/listener_flow/user_home_tab/domain/usecases/get_podcast_search.dart';
import 'package:liste/screens/listener_flow/user_home_tab/presentation/controller/home_bloc.dart';
import 'package:liste/screens/listener_flow/user_home_tab/presentation/screens/home_page_utils.dart';
import 'package:liste/screens/listener_flow/user_home_tab/presentation/screens/widgets/home_page_theme.dart';
import 'package:liste/screens/listener_flow/user_profile_tab/presentation/controllers/profile_bloc.dart';
import 'package:liste/screens/listener_flow/user_profile_tab/presentation/controllers/profile_event.dart';

enum ClubPickSource {
  all,
  saved,
  discover,
  recent,
  playlists,
  plan,
  downloads,
}

class ClubPickSuggestionSheet extends StatefulWidget {
  const ClubPickSuggestionSheet({super.key, this.takenUuids = const {}});

  final Set<String> takenUuids;

  @override
  State<ClubPickSuggestionSheet> createState() =>
      _ClubPickSuggestionSheetState();
}

class _ClubPickSuggestionSheetState extends State<ClubPickSuggestionSheet> {
  final _query = TextEditingController();
  final _searchFocus = FocusNode();
  final _playlistStore = PlaylistStore();
  Timer? _searchDebounce;
  int _searchGen = 0;
  ClubPickSource _source = ClubPickSource.all;
  List<EpisodeModel> _playlistEpisodes = const [];
  List<EpisodeModel> _catalog = const [];
  bool _searching = false;

  @override
  void initState() {
    super.initState();
    final fav = context.read<FavBloc>();
    if (fav.state.favListEoisodes.isEmpty) {
      fav.add(GetAllFav());
    }
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid != null && uid.isNotEmpty) {
      context.read<ProfileBloc>().add(GetUserPlanEvent(uid: uid));
    }
    _loadPlaylists();
  }

  @override
  void dispose() {
    _searchDebounce?.cancel();
    _query.dispose();
    _searchFocus.dispose();
    super.dispose();
  }

  Future<void> _loadPlaylists() async {
    final playlists = await _playlistStore.getAll();
    if (!mounted) return;
    setState(() {
      _playlistEpisodes = [
        for (final playlist in playlists) ...playlist.episodes,
      ];
    });
  }

  void _onQueryChanged(String value) {
    setState(() {});
    _searchDebounce?.cancel();
    final q = value.trim();
    if (q.isEmpty) {
      _searchGen++;
      setState(() {
        _catalog = const [];
        _searching = false;
      });
      return;
    }
    _searchDebounce = Timer(const Duration(milliseconds: 400), () {
      _searchCatalog(q);
    });
  }

  void _selectSource(ClubPickSource source) {
    setState(() => _source = source);
    if (source != ClubPickSource.discover) return;
    _searchFocus.requestFocus();
    final q = _query.text.trim();
    if (q.isEmpty || _searching) return;
    if (_catalog.isEmpty) _searchCatalog(q);
  }

  Future<void> _searchCatalog(String query) async {
    final gen = ++_searchGen;
    setState(() => _searching = true);
    final lang = context.locale.languageCode;
    final search = sl<GetPodcastSearch>();
    final episodeFuture = search.episodes(query, '');
    final seriesFuture = search.call(query, lang);
    final episodeResult = await episodeFuture;
    final seriesResult = await seriesFuture;
    if (!mounted || gen != _searchGen) return;
    final episodeHits = episodeResult.fold(
      (_) => <EpisodeModel>[],
      (items) => items,
    );
    final series = seriesResult.fold(
      (_) => <PodcastSeriesModel>[],
      (items) => items,
    );
    final found = <EpisodeModel>[];
    final seen = <String>{};
    final needle = query.trim().toLowerCase();
    bool textHit(EpisodeModel episode) {
      return episode.title.toLowerCase().contains(needle) ||
          episode.description.toLowerCase().contains(needle) ||
          episode.podcastName.toLowerCase().contains(needle);
    }

    void add(EpisodeModel episode, {String? showName}) {
      if (!episode.hasPlayableMedia || !seen.add(episode.uuid)) return;
      if (widget.takenUuids.contains(episode.uuid)) return;
      final name = (showName ?? episode.podcastName).trim();
      found.add(
        name.isEmpty || name == episode.podcastName
            ? episode
            : episode.copyWith(podcastName: name),
      );
    }

    for (final episode in episodeHits) {
      add(episode);
    }
    for (final show in series) {
      final showHit = show.name.toLowerCase().contains(needle);
      for (final episode in show.episodes) {
        if (!showHit && !textHit(episode)) continue;
        add(episode, showName: show.name);
      }
    }
    setState(() {
      _catalog = found;
      _searching = false;
    });

    for (final show in series.take(8)) {
      final extra = await sl<GetPodcastEpisodesUseCase>().call(
        show.uuid,
        page: 1,
        limitPerPage: 15,
      );
      if (!mounted || gen != _searchGen) return;
      extra.fold((_) {}, (episodes) {
        final showHit = show.name.toLowerCase().contains(needle);
        final ranked = [...episodes]..sort((a, b) {
          final ah = textHit(a) ? 0 : 1;
          final bh = textHit(b) ? 0 : 1;
          return ah.compareTo(bh);
        });
        var kept = 0;
        for (final episode in ranked) {
          final matches = textHit(episode);
          if (!showHit && !matches) continue;
          if (showHit && !matches && kept >= 6) continue;
          add(episode, showName: show.name);
          kept++;
          if (kept >= 12) break;
        }
        setState(() => _catalog = List<EpisodeModel>.from(found));
      });
    }
  }

  EpisodeModel? _nowPlaying() {
    final item = audioHandler.mediaItem.value;
    if (item == null) return null;
    final uuid = (item.extras?['uuid'] as String? ?? '').trim();
    final mediaUrl = OfflinePlayback.remoteUrlOf(item).trim();
    if (uuid.isEmpty || mediaUrl.isEmpty) return null;
    if (widget.takenUuids.contains(uuid)) return null;
    final contentTypeName = item.extras?['contentType'] as String?;
    var contentType = ContentType.podcast;
    if (contentTypeName != null) {
      for (final t in ContentType.values) {
        if (t.name == contentTypeName) {
          contentType = t;
          break;
        }
      }
    }
    return EpisodeModel(
      uuid: uuid,
      title: item.title,
      description: item.displayDescription ?? '',
      mediaUrl: mediaUrl,
      imageUrl: item.artUri?.toString() ?? '',
      source: item.extras?['source'] as String?,
      userId: item.extras?['userId'] as String?,
      contentType: contentType,
      podcastName: (item.extras?['podcastName'] as String? ?? item.album ?? '')
          .trim(),
    );
  }

  List<EpisodeModel> _fromFavs(List<FavModel> favs) {
    final episodes = <EpisodeModel>[];
    final seen = <String>{};
    void add(EpisodeModel episode) {
      if (!episode.hasPlayableMedia || !seen.add(episode.uuid)) return;
      if (widget.takenUuids.contains(episode.uuid)) return;
      episodes.add(episode);
    }

    for (final fav in favs) {
      for (final episode in fav.podcastSeries) {
        add(episode);
      }
      add(
        EpisodeModel(
          uuid: fav.uuid ?? '',
          title: fav.subtitle ?? '',
          description: fav.description ?? '',
          mediaUrl: fav.audioUrl ?? '',
          imageUrl: fav.imageUrl ?? '',
          source: fav.source,
          userId: fav.seriesId,
          podcastName: fav.podcastName ?? '',
          contentType:
              (fav.audioUrl?.contains('youtube') == true ||
                  fav.audioUrl?.contains('youtu.be') == true)
              ? ContentType.youtube
              : ContentType.audio,
        ),
      );
    }
    return episodes;
  }

  List<EpisodeModel> _collect({
    required List<EpisodeModel> saved,
    required List<EpisodeModel> discover,
    required List<EpisodeModel> recent,
    required List<EpisodeModel> plan,
    required List<EpisodeModel> downloads,
    required EpisodeModel? nowPlaying,
  }) {
    final q = _query.text.trim().toLowerCase();
    bool matches(EpisodeModel episode) {
      if (q.isEmpty) return true;
      return episode.title.toLowerCase().contains(q) ||
          episode.podcastName.toLowerCase().contains(q) ||
          episode.description.toLowerCase().contains(q) ||
          (episode.source ?? '').toLowerCase().contains(q);
    }

    Iterable<EpisodeModel> sourceList() {
      switch (_source) {
        case ClubPickSource.saved:
          return saved;
        case ClubPickSource.discover:
          return _catalog;
        case ClubPickSource.recent:
          return [
            if (nowPlaying != null) nowPlaying,
            ...recent,
          ];
        case ClubPickSource.playlists:
          return _playlistEpisodes;
        case ClubPickSource.plan:
          return plan;
        case ClubPickSource.downloads:
          return downloads;
        case ClubPickSource.all:
          return [
            if (nowPlaying != null) nowPlaying,
            ...saved,
            ..._playlistEpisodes,
            ...plan,
            ...recent,
            ...downloads,
            ...discover,
            ..._catalog,
          ];
      }
    }

    final catalogIds = {for (final episode in _catalog) episode.uuid};
    final seen = <String>{};
    final out = <EpisodeModel>[];
    for (final episode in sourceList()) {
      if (!episode.hasPlayableMedia) continue;
      if (widget.takenUuids.contains(episode.uuid)) continue;
      if (!seen.add(episode.uuid)) continue;
      final fromSearch = catalogIds.contains(episode.uuid);
      if (!fromSearch && !matches(episode)) continue;
      out.add(episode);
    }
    return out;
  }

  String get _emptyMessage {
    if (_source == ClubPickSource.discover) {
      if (_searching) return AppTexts.pleaseWait;
      if (_query.text.trim().isEmpty) {
        return AppTexts.premiumClubDiscoverSearchHint;
      }
      return AppTexts.premiumClubNoEpisodes;
    }
    if (_source == ClubPickSource.saved && _query.text.trim().isEmpty) {
      return AppTexts.premiumClubNoFavorites;
    }
    return AppTexts.premiumClubNoEpisodes;
  }

  @override
  Widget build(BuildContext context) {
    context.watch<FavBloc>();
    context.watch<HomeBloc>();
    context.watch<ProfileBloc>();
    context.watch<OfflineLibraryCubit>();

    final nowPlaying = _nowPlaying();
    final saved = _fromFavs(context.read<FavBloc>().state.favListEoisodes);
    final home = context.read<HomeBloc>().state;
    final discover = <EpisodeModel>[
      ...?home.popularContentModel?.allEpisodes,
      for (final list in home.podcastEpisodes.values) ...list,
    ];
    final recent = [
      for (final item in home.lastListens)
        if (item.isPlayable) item.episodeModel,
    ];
    final plan = context.read<ProfileBloc>().state.userPlan ?? const [];
    final downloads = [
      for (final item in context.read<OfflineLibraryCubit>().state.items)
        item.toEpisode(),
    ];
    final episodes = _collect(
      saved: saved,
      discover: discover,
      recent: recent,
      plan: plan,
      downloads: downloads,
      nowPlaying: nowPlaying,
    );
    final inset = MediaQuery.viewInsetsOf(context).bottom;

    return Padding(
      padding: EdgeInsets.only(bottom: inset),
      child: SizedBox(
        height: MediaQuery.sizeOf(context).height * 0.86,
        child: SafeArea(
          top: false,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const SizedBox(height: 10),
              Center(
                child: Container(
                  width: 36,
                  height: 4,
                  decoration: BoxDecoration(
                    color: HomePageTheme.hairline,
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 14, 12, 8),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        AppTexts.premiumClubPickEpisode,
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                          color: HomePageTheme.inkPrimary,
                        ),
                      ),
                    ),
                    IconButton(
                      onPressed: () => Navigator.pop(context),
                      icon: const Icon(Icons.close_rounded),
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
                child: TextField(
                  controller: _query,
                  focusNode: _searchFocus,
                  textInputAction: TextInputAction.search,
                  onChanged: _onQueryChanged,
                  onSubmitted: (value) {
                    _searchDebounce?.cancel();
                    final q = value.trim();
                    if (q.isEmpty) return;
                    _searchCatalog(q);
                  },
                  decoration: InputDecoration(
                    hintText: _source == ClubPickSource.discover
                        ? AppTexts.premiumClubDiscoverSearchHint
                        : AppTexts.premiumClubSearchEpisodes,
                    prefixIcon: const Icon(Icons.search_rounded),
                    suffixIcon: _query.text.isEmpty
                        ? null
                        : IconButton(
                            onPressed: () {
                              _query.clear();
                              _onQueryChanged('');
                            },
                            icon: const Icon(Icons.close_rounded),
                          ),
                  ),
                ),
              ),
              SizedBox(
                height: 40,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  children: [
                    _sourceChip(
                      ClubPickSource.all,
                      AppTexts.all,
                      Icons.apps_rounded,
                    ),
                    _sourceChip(
                      ClubPickSource.saved,
                      AppTexts.favourites,
                      Icons.favorite_rounded,
                    ),
                    _sourceChip(
                      ClubPickSource.discover,
                      AppTexts.discover,
                      Icons.explore_rounded,
                    ),
                    _sourceChip(
                      ClubPickSource.recent,
                      AppTexts.continueListening,
                      Icons.history_rounded,
                    ),
                    _sourceChip(
                      ClubPickSource.playlists,
                      AppTexts.premiumPlaylists,
                      Icons.queue_music_rounded,
                    ),
                    _sourceChip(
                      ClubPickSource.plan,
                      AppTexts.listeningPlan,
                      Icons.checklist_rounded,
                    ),
                    _sourceChip(
                      ClubPickSource.downloads,
                      AppTexts.offlineLibrary,
                      Icons.download_done_rounded,
                    ),
                  ],
                ),
              ),
              if (_searching)
                const Padding(
                  padding: EdgeInsets.fromLTRB(20, 10, 20, 0),
                  child: LinearProgressIndicator(minHeight: 2),
                ),
              if (nowPlaying != null &&
                  (_source == ClubPickSource.all ||
                      _source == ClubPickSource.recent) &&
                  _query.text.trim().isEmpty)
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 10, 16, 0),
                  child: ListTile(
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                    tileColor: HomePageTheme.surfaceMuted,
                    leading: const Icon(Icons.play_circle_fill_rounded),
                    title: Text(AppTexts.premiumClubFromNowPlaying),
                    subtitle: Text(
                      plainEpisodeTitle(nowPlaying.title),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    onTap: () => Navigator.pop(context, nowPlaying),
                  ),
                ),
              Expanded(
                child: episodes.isEmpty
                    ? Center(
                        child: Padding(
                          padding: const EdgeInsets.all(24),
                          child: Text(
                            _emptyMessage,
                            textAlign: TextAlign.center,
                            style: TextStyle(color: HomePageTheme.inkMuted),
                          ),
                        ),
                      )
                    : ListView.separated(
                        padding: const EdgeInsets.fromLTRB(12, 10, 12, 20),
                        itemCount: episodes.length,
                        separatorBuilder: (_, __) => const SizedBox(height: 4),
                        itemBuilder: (context, index) {
                          final episode = episodes[index];
                          final title = plainEpisodeTitle(episode.title);
                          final subtitle = episode.podcastName.trim().isNotEmpty
                              ? episode.podcastName
                              : (episode.source ?? '');
                          return ListTile(
                            leading: ClipRRect(
                              borderRadius: BorderRadius.circular(10),
                              child: SizedBox(
                                width: 44,
                                height: 44,
                                child: episode.imageUrl.trim().isEmpty
                                    ? const CoverPlaceholder(iconSize: 18)
                                    : CompactCachedImage(
                                        imageUrl: episode.imageUrl,
                                        width: 44,
                                        height: 44,
                                        preset: NetworkImagePreset.mini,
                                        errorWidget: (_) =>
                                            const CoverPlaceholder(
                                          iconSize: 18,
                                        ),
                                      ),
                              ),
                            ),
                            title: Text(
                              title.isEmpty ? episode.title : title,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                            ),
                            subtitle: subtitle.trim().isEmpty
                                ? null
                                : Text(
                                    subtitle,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                            onTap: () => Navigator.pop(context, episode),
                          );
                        },
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _sourceChip(ClubPickSource source, String label, IconData icon) {
    final selected = _source == source;
    return Padding(
      padding: const EdgeInsetsDirectional.only(end: 8),
      child: FilterChip(
        selected: selected,
        showCheckmark: false,
        avatar: Icon(icon, size: 16),
        label: Text(label),
        onSelected: (_) => _selectSource(source),
      ),
    );
  }
}
