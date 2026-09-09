import 'dart:async';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:liste/screens/listener_flow/user_home_tab/domain/usecases/get_podcast_by_genres.dart';
import 'package:liste/screens/listener_flow/user_home_tab/domain/usecases/get_podcast_episodes_usecase.dart';
import 'package:liste/screens/listener_flow/user_home_tab/domain/usecases/get_search_history_usecase.dart';
import 'package:liste/screens/listener_flow/user_home_tab/domain/usecases/get_podcast_episode_usecase.dart';
import 'package:liste/screens/listener_flow/user_home_tab/domain/usecases/get_podcast_deep_usecase.dart';
import 'package:liste/screens/listener_flow/user_home_tab/domain/usecases/save_search_history_usecase.dart';

import 'package:liste/screens/listener_flow/user_home_tab/presentation/controller/home_event.dart';
import 'package:liste/screens/listener_flow/user_home_tab/presentation/controller/home_state.dart';

import 'package:liste/core/global/podcast_cache_manager.dart';
import '../../../../../core/utils/bloc_enum.dart';
import '../../data/models/popular_content_model.dart';
import '../../domain/entity/last_listen.dart';
import '../../domain/usecases/clear_search_history_usecase.dart';
import '../../domain/usecases/get_lastlisten_usecase.dart';
import '../../domain/usecases/get_podcast_search.dart';
import '../../domain/usecases/get_user_profile_usecase.dart';
import '../../domain/usecases/remove_search_query_usecase.dart';
import '../../domain/usecases/save_lastlisten_usecase.dart';

class HomeBloc extends Bloc<HomeEvent, HomeState> {
  final GetUserProfileCategoriesUseCase getUserProfileUseCase;
  final GetPodcastByGenres getPodcastByGenres;
  final GetLastListenUseCase getLastListenUseCase;
  final SaveLastListenUseCase saveLastListenUseCase;
  final GetPodcastSearch getPodcastSearch;
  final GetPodcastEpisodesUseCase getPodcastEpisodesUseCase;
  final GetPodcastEpisodeUseCase getPodcastEpisodeUseCase;
  final GetPodcastDeepUsecase getPodcastDeepUsecase;
  final SaveSearchHistoryUseCase saveSearchHistoryUseCase;
  final GetSearchHistoryUseCase getSearchHistoryUseCase;
  final ClearSearchHistoryUseCase clearSearchHistoryUseCase;
  final RemoveSearchQueryUseCase removeSearchQueryUseCase;

  bool _isLoadingPopular = false;
  int _popularRequestId = 0;
  int _lastListenEpoch = 0;

  HomeBloc({
    required this.getPodcastByGenres,
    required this.getUserProfileUseCase,
    required this.getLastListenUseCase,
    required this.saveLastListenUseCase,
    required this.getPodcastSearch,
    required this.getPodcastEpisodesUseCase,
    required this.getPodcastEpisodeUseCase,
    required this.getPodcastDeepUsecase,
    required this.saveSearchHistoryUseCase,
    required this.getSearchHistoryUseCase,
    required this.clearSearchHistoryUseCase,
    required this.removeSearchQueryUseCase,
  }) : super(const HomeState()) {
    on<GetProfileCategoriesEvent>(_onGetProfileCategories);
    on<GetPodcastPopular>(_onGetPodcastPopular);
    on<GetPodcastSearchEvent>(_onGetPodcastSearch);

    on<SaveLastListenEvent>(_onSaveLastListen);
    on<GetLastListenEvent>(_onGetLastListen);
    on<RemoveLastListenEvent>(_onRemoveLastListen);
    on<ClearLastListenEvent>(_onClearLastListen);
    on<ClearSearchEvent>(_onClearSearch);

    on<GetPodcastEpisodesEvent>(_onGetPodcastEpisodes);
    on<SeedPodcastEpisodesEvent>(_onSeedPodcastEpisodes);
    on<GetPodcastEpisodeEvent>(_onGetPodcastEpisode);
    on<GetPodcastDeepEvent>(_onGetDeepEpisode);

    on<GetSearchHistoryEvent>(_onGetSearchHistory);
    on<ClearSearchHistoryEvent>(_onClearSearchHistory);
    on<RemoveSearchQueryEvent>(_onRemoveSearchQuery);
    on<ResetHomeEvent>(_onResetHome);
  }

  Future<void> _onGetProfileCategories(
    GetProfileCategoriesEvent event,
    Emitter<HomeState> emit,
  ) async {
    if (event.seed.isNotEmpty && state.favedCategories.isEmpty) {
      emit(
        state.copyWith(
          favedCategories: event.seed,
          categoriesRequestState: RequestState.loading,
        ),
      );
    } else {
      emit(state.copyWith(categoriesRequestState: RequestState.loading));
    }

    final response = await getUserProfileUseCase.call(event.uid);
    response.fold(
      (failure) {
        emit(
          state.copyWith(
            categoriesRequestState: RequestState.error,
            error: failure.message,
            favedCategories: state.favedCategories.isNotEmpty
                ? state.favedCategories
                : event.seed,
          ),
        );
      },
      (entity) {
        final cats = entity.categories;
        emit(
          state.copyWith(
            categoriesRequestState: RequestState.loaded,
            favedCategories: cats.isNotEmpty ? cats : event.seed,
          ),
        );
      },
    );
  }

  void _onResetHome(ResetHomeEvent event, Emitter<HomeState> emit) {
    _isLoadingPopular = false;
    _popularRequestId++;
    _lastListenEpoch++;
    emit(const HomeState());
  }

  void _onClearSearch(ClearSearchEvent event, Emitter<HomeState> emit) {
    emit(
      state.copyWith(
        searchResult: [],
        searchRequestState: RequestState.idle,
        hasReachedMax: true,
        currentPage: 1,
      ),
    );
  }

  Future<void> _onGetPodcastPopular(
    GetPodcastPopular event,
    Emitter<HomeState> emit,
  ) async {
    final page = event.page ?? 1;
    final isFirstPage = page == 1;

    if (!isFirstPage) {
      if (_isLoadingPopular) return;
      if (page <= state.currentPage && state.popularContentModel != null) {
        return;
      }
      if (state.hasReachedMax) return;
    }

    final requestId = ++_popularRequestId;
    _isLoadingPopular = true;

    try {
      emit(
        state.copyWith(
          popularRequestState: RequestState.loading,
          hasReachedMax: isFirstPage ? false : state.hasReachedMax,
          currentPage: isFirstPage ? 1 : state.currentPage,
          popularContentModel: isFirstPage
              ? const PopularContentModel(
                  popularityRankId: '',
                  podcastSeries: [],
                )
              : state.popularContentModel,
        ),
      );

      final response = await getPodcastByGenres.call(
        event.category,
        event.lang,
        limitPerPage: event.limit ?? 20,
        page: page,
      );

      // A newer genre/page request superseded this one.
      if (requestId != _popularRequestId) return;

      response.fold(
        (failure) {
          emit(
            state.copyWith(
              popularRequestState: RequestState.error,
              error: failure.message,
            ),
          );
        },
        (data) {
          final oldList = state.popularContentModel?.podcastSeries ?? [];
          final List<PodcastSeriesModel> merged = [];

          if (isFirstPage) {
            merged.addAll(data.podcastSeries);
          } else {
            final ids = oldList.map((e) => e.uuid).toSet();
            merged.addAll(oldList);
            for (final item in data.podcastSeries) {
              if (ids.add(item.uuid)) {
                merged.add(item);
              }
            }
          }

          final updated = data.copyWith(podcastSeries: merged);
          final limit = event.limit ?? 20;
          final pageChunk = data.podcastSeries;
          final shortPage = pageChunk.isEmpty || pageChunk.length < limit;
          final noNewUnique = !isFirstPage &&
              merged.length == oldList.length &&
              pageChunk.isNotEmpty;

          emit(
            state.copyWith(
              popularContentModel: updated,
              popularRequestState: RequestState.loaded,
              currentPage: page,
              hasReachedMax: shortPage || noNewUnique,
            ),
          );
        },
      );
    } finally {
      if (requestId == _popularRequestId) {
        _isLoadingPopular = false;
      }
    }
  }

  Future<void> _onGetPodcastSearch(
    GetPodcastSearchEvent event,
    Emitter<HomeState> emit,
  ) async {
    final isFirst = event.page == 1;

    if (event.query.isEmpty) {
      emit(
        state.copyWith(
          searchRequestState: RequestState.idle,
          searchResult: [],
          currentPage: 1,
          hasReachedMax: true,
        ),
      );
      return;
    }

    if (isFirst) {
      emit(state.copyWith(searchRequestState: RequestState.loading));
    }

    final response = await getPodcastSearch.call(
      event.query,
      event.lang,
      page: event.page,
      limitPerPage: event.limit,
    );

    response.fold(
      (f) => emit(state.copyWith(searchRequestState: RequestState.error)),
      (res) {
        final old = state.searchResult ?? [];
        final merged = isFirst ? res : [...old, ...res];

        emit(
          state.copyWith(
            searchRequestState: RequestState.loaded,
            searchResult: merged,
            currentPage: event.page,
            hasReachedMax: res.isEmpty || res.length < event.limit,
          ),
        );
      },
    );
  }

  Future<void> _onSaveLastListen(
    SaveLastListenEvent event,
    Emitter<HomeState> emit,
  ) async {
    if (!event.episodeModel.hasPlayableMedia ||
        event.episodeModel.title.trim().isEmpty) {
      return;
    }

    final item = LastListenEntity(
      episodeModel: event.episodeModel,
      uid: event.uid,
      position: event.progress,
      duration: event.duration,
    );

    final response = await saveLastListenUseCase.call(
      event.uid,
      event.progress,
      event.episodeModel,
      duration: event.duration,
    );
    if (response.isLeft()) return;

    final next = _mergeLastListens(item, state.lastListens);
    if (_lastListenUnchanged(item, next)) return;

    emit(
      state.copyWith(
        lastListenEntity: next.isEmpty ? item : next.first,
        lastListens: next,
        lastListenState: RequestState.loaded,
      ),
    );
  }

  Future<void> _onGetLastListen(
    GetLastListenEvent event,
    Emitter<HomeState> emit,
  ) async {
    if (state.lastListenEntity == null && state.lastListens.isEmpty) {
      emit(state.copyWith(lastListenState: RequestState.loading));
    }

    final epoch = _lastListenEpoch;
    final response = await getLastListenUseCase.call(event.uid);
    final history = await getLastListenUseCase.history(event.uid);
    if (epoch != _lastListenEpoch) return;

    final historyItems = history.fold(
      (_) => state.lastListens,
      (items) => items.where((e) => e.isPlayable).toList(),
    );

    LastListenEntity? latest = response.fold((_) => null, (res) {
      if (res != null && res.isPlayable) return res;
      return null;
    });
    latest = await _withStoredProgress(latest);
    final hydratedHistory = await _hydrateHistoryProgress(historyItems);

    emit(
      state.copyWith(
        lastListenState: latest == null && response.isLeft()
            ? RequestState.error
            : RequestState.loaded,
        lastListenEntity: latest ?? state.lastListenEntity,
        lastListens: latest == null
            ? hydratedHistory
            : _mergeLastListens(latest, hydratedHistory),
      ),
    );
  }

  Future<LastListenEntity?> _withStoredProgress(LastListenEntity? item) async {
    if (item == null || !item.isPlayable) return item;
    final saved = await PodcastProgressStore().getProgress(
      item.episodeModel.uuid,
    );
    if (saved != null && saved > item.position) {
      return item.copyWith(position: saved);
    }
    return item;
  }

  Future<List<LastListenEntity>> _hydrateHistoryProgress(
    List<LastListenEntity> items,
  ) async {
    if (items.isEmpty) return items;
    final store = PodcastProgressStore();
    final out = <LastListenEntity>[];
    for (final item in items) {
      final saved = await store.getProgress(item.episodeModel.uuid);
      if (saved != null && saved > item.position) {
        out.add(item.copyWith(position: saved));
      } else {
        out.add(item);
      }
    }
    return out;
  }

  Future<void> _onRemoveLastListen(
    RemoveLastListenEvent event,
    Emitter<HomeState> emit,
  ) async {
    final previousLatest = state.lastListenEntity;
    final previousList = [
      if (previousLatest != null) previousLatest,
      ...state.lastListens.where(
        (e) => e.episodeModel.uuid != previousLatest?.episodeModel.uuid,
      ),
    ];
    final next = previousList
        .where((e) => e.episodeModel.uuid != event.episodeUuid)
        .toList();
    final nextLatest = next.isEmpty ? null : next.first;
    final epoch = ++_lastListenEpoch;

    emit(
      state.copyWith(
        resetLastListenEntity: nextLatest == null,
        lastListenEntity: nextLatest,
        lastListens: next,
        lastListenState: RequestState.loaded,
      ),
    );

    final response = await getLastListenUseCase.remove(
      event.uid,
      event.episodeUuid,
    );
    if (epoch != _lastListenEpoch) return;
    response.fold(
      (_) => emit(
        state.copyWith(
          resetLastListenEntity: previousLatest == null,
          lastListenEntity: previousLatest,
          lastListens: previousList,
        ),
      ),
      (stored) => emit(
        state.copyWith(
          resetLastListenEntity: stored.isEmpty,
          lastListenEntity: stored.isEmpty ? null : stored.first,
          lastListens: stored,
          lastListenState: RequestState.loaded,
        ),
      ),
    );
  }

  Future<void> _onClearLastListen(
    ClearLastListenEvent event,
    Emitter<HomeState> emit,
  ) async {
    final previousLatest = state.lastListenEntity;
    final previousList = state.lastListens;
    final epoch = ++_lastListenEpoch;

    emit(
      state.copyWith(
        resetLastListenEntity: true,
        lastListens: const [],
        lastListenState: RequestState.loaded,
      ),
    );

    final response = await getLastListenUseCase.clear(event.uid);
    if (epoch != _lastListenEpoch) return;
    response.fold(
      (_) => emit(
        state.copyWith(
          resetLastListenEntity: previousLatest == null,
          lastListenEntity: previousLatest,
          lastListens: previousList,
        ),
      ),
      (_) {},
    );
  }

  List<LastListenEntity> _mergeLastListens(
    LastListenEntity latest,
    List<LastListenEntity> existing,
  ) {
    if (!latest.isPlayable) return existing;
    var item = latest;
    for (final previous in existing) {
      if (previous.episodeModel.uuid != latest.episodeModel.uuid) continue;
      if (latest.duration == null && previous.duration != null) {
        item = latest.copyWith(duration: previous.duration);
      }
      break;
    }
    final rest = existing
        .where((e) => e.episodeModel.uuid != item.episodeModel.uuid)
        .toList();
    return [item, ...rest].take(8).toList();
  }

  bool _lastListenUnchanged(
    LastListenEntity item,
    List<LastListenEntity> next,
  ) {
    final merged = next.isNotEmpty &&
            next.first.episodeModel.uuid == item.episodeModel.uuid
        ? next.first
        : item;
    final current = state.lastListenEntity;
    if (current?.episodeModel.uuid != merged.episodeModel.uuid ||
        current?.position.inSeconds != merged.position.inSeconds ||
        current?.duration?.inSeconds != merged.duration?.inSeconds) {
      return false;
    }
    if (state.lastListens.length != next.length) return false;
    for (var i = 0; i < next.length; i++) {
      final a = state.lastListens[i];
      final b = next[i];
      if (a.episodeModel.uuid != b.episodeModel.uuid) return false;
      if (a.position.inSeconds != b.position.inSeconds) return false;
      if (a.duration?.inSeconds != b.duration?.inSeconds) return false;
    }
    return true;
  }

  Future<void> _onGetPodcastEpisodes(
    GetPodcastEpisodesEvent event,
    Emitter<HomeState> emit,
  ) async {
    final isFirstPage = event.page == 1;

    // تحسين: لا تقم بالتحميل إذا كانت الصفحة موجودة مسبقاً في الـ Cache
    if (!isFirstPage && (state.podcastEpisodesPage[event.uuid] ?? 0) >= event.page) {
       return;
    }

    if (isFirstPage && !event.forceRefresh) {
      final cached = _cachedSeriesEpisodes(event.uuid);
      if (cached != null && cached.length > 1) {
        emit(
          _withEpisodesForKeys(
            keys: _episodeCacheKeys(event.uuid, cached),
            episodes: cached,
            page: state.podcastEpisodesPage[event.uuid] ?? 1,
            reachedMax: state.podcastEpisodesHasReachedMax[event.uuid] ?? false,
            requestState: RequestState.loaded,
          ),
        );
        return;
      }
    }

    emit(state.copyWith(podcastEpisodesRequestState: RequestState.loading));

    final response = await getPodcastEpisodesUseCase.call(
      event.uuid,
      page: event.page,
      limitPerPage: event.limit,
      forceRefresh: event.forceRefresh,
    );

    response.fold(
      (failure) {
        emit(
          state.copyWith(
            podcastEpisodesRequestState: RequestState.error,
            error: failure.message,
          ),
        );
      },
      (episodes) {
        final currentEpisodes = state.podcastEpisodes[event.uuid] ?? [];
        emit(
          _withEpisodesForKeys(
            keys: _episodeCacheKeys(event.uuid, episodes),
            episodes: isFirstPage
                ? episodes
                : [...currentEpisodes, ...episodes],
            page: event.page,
            reachedMax: episodes.isEmpty || episodes.length < event.limit,
            requestState: RequestState.loaded,
          ),
        );
      },
    );
  }

  List<EpisodeModel>? _cachedSeriesEpisodes(String requestedId) {
    final direct = state.podcastEpisodes[requestedId.trim()];
    if (direct != null && direct.length > 1) return direct;
    List<EpisodeModel>? best = (direct != null && direct.isNotEmpty) ? direct : null;
    for (final list in state.podcastEpisodes.values) {
      if (list.any((e) => e.uuid == requestedId) &&
          list.length > (best?.length ?? 0)) {
        best = list;
      }
    }
    return best;
  }

  List<String> _episodeCacheKeys(String requestedId, List<EpisodeModel> episodes) {
    final keys = <String>{};
    if (requestedId.trim().isNotEmpty) keys.add(requestedId.trim());
    for (final episode in episodes) {
      final seriesId = (episode.userId ?? '').trim();
      if (seriesId.isNotEmpty) keys.add(seriesId);
    }
    return keys.toList();
  }

  HomeState _withEpisodesForKeys({
    required List<String> keys,
    required List<EpisodeModel> episodes,
    required int page,
    required bool reachedMax,
    required RequestState requestState,
  }) {
    final updatedEpisodes = Map<String, List<EpisodeModel>>.from(
      state.podcastEpisodes,
    );
    final updatedPages = Map<String, int>.from(state.podcastEpisodesPage);
    final updatedReachedMax = Map<String, bool>.from(
      state.podcastEpisodesHasReachedMax,
    );
    for (final key in keys) {
      if (key.isEmpty) continue;
      updatedEpisodes[key] = episodes;
      updatedPages[key] = page;
      updatedReachedMax[key] = reachedMax;
    }
    return state.copyWith(
      podcastEpisodes: updatedEpisodes,
      podcastEpisodesPage: updatedPages,
      podcastEpisodesHasReachedMax: updatedReachedMax,
      podcastEpisodesRequestState: requestState,
    );
  }

  void _onSeedPodcastEpisodes(
    SeedPodcastEpisodesEvent event,
    Emitter<HomeState> emit,
  ) {
    if (event.episodes.isEmpty) return;
    emit(
      _withEpisodesForKeys(
        keys: {
          ..._episodeCacheKeys(
            event.keys.isNotEmpty ? event.keys.first : '',
            event.episodes,
          ),
          ...event.keys.map((k) => k.trim()).where((k) => k.isNotEmpty),
        }.toList(),
        episodes: event.episodes,
        page: event.page,
        reachedMax: event.reachedMax,
        requestState: RequestState.loaded,
      ),
    );
  }

  Future<void> _onGetPodcastEpisode(
    GetPodcastEpisodeEvent event,
    Emitter<HomeState> emit,
  ) async {
    emit(state.copyWith(transcriptRequestState: RequestState.loading));

    final response = await getPodcastEpisodeUseCase.call(event.uuid);

    response.fold(
      (f) => emit(state.copyWith(transcriptRequestState: RequestState.error)),
      (res) => emit(
        state.copyWith(
          transcriptRequestState: RequestState.loaded,
          currentTranscript: res?.transcript,
        ),
      ),
    );
  }

  Future<void> _onGetDeepEpisode(
    GetPodcastDeepEvent event,
    Emitter<HomeState> emit,
  ) async {
    if (event.uuid.trim().isEmpty) {
      emit(state.copyWith(deepState: RequestState.error));
      return;
    }

    emit(state.copyWith(deepState: RequestState.loading));

    final response = await getPodcastDeepUsecase.call(
      event.uuid,
      event.type,
      event.channelId,
    );

    response.fold(
      (f) => emit(state.copyWith(deepState: RequestState.error)),
      (res) {
        if (res == null) {
          emit(state.copyWith(deepState: RequestState.error));
          return;
        }
        emit(
          state.copyWith(deepState: RequestState.loaded, deepEpisode: res),
        );
      },
    );
  }

  Future<void> _onGetSearchHistory(
    GetSearchHistoryEvent event,
    Emitter<HomeState> emit,
  ) async {
    final result = await getSearchHistoryUseCase.call();

    result.fold(
      (f) => emit(state.copyWith(error: f.message)),
      (history) => emit(state.copyWith(searchHistory: history)),
    );
  }

  Future<void> _onClearSearchHistory(
    ClearSearchHistoryEvent event,
    Emitter<HomeState> emit,
  ) async {
    final result = await clearSearchHistoryUseCase.call();

    result.fold(
      (f) => emit(state.copyWith(error: f.message)),
      (_) => emit(state.copyWith(searchHistory: [])),
    );
  }

  Future<void> _onRemoveSearchQuery(
    RemoveSearchQueryEvent event,
    Emitter<HomeState> emit,
  ) async {
    final result = await removeSearchQueryUseCase.call(event.query);

    result.fold((f) => emit(state.copyWith(error: f.message)), (_) async {
      final history = await getSearchHistoryUseCase.call();
      history.fold(
        (f) => emit(state.copyWith(error: f.message)),
        (h) => emit(state.copyWith(searchHistory: h)),
      );
    });
  }
}
