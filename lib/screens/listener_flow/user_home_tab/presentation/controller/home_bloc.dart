import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:liste/screens/listener_flow/user_home_tab/domain/entity/last_listen.dart';
import 'package:liste/screens/listener_flow/user_home_tab/domain/usecases/clear_search_history_usecase.dart';
import 'package:liste/screens/listener_flow/user_home_tab/domain/usecases/get_podcast_by_category.dart';
import 'package:liste/screens/listener_flow/user_home_tab/domain/usecases/get_lastlisten_usecase.dart';
import 'package:liste/screens/listener_flow/user_home_tab/domain/usecases/get_podcast_search.dart';
import 'package:liste/screens/listener_flow/user_home_tab/domain/usecases/get_search_history_usecase.dart';
import 'package:liste/screens/listener_flow/user_home_tab/domain/usecases/get_user_profile_usecase.dart';
import 'package:liste/screens/listener_flow/user_home_tab/domain/usecases/remove_search_query_usecase.dart';
import 'package:liste/screens/listener_flow/user_home_tab/domain/usecases/save_lastlisten_usecase.dart';
import 'package:liste/screens/listener_flow/user_home_tab/domain/usecases/get_podcast_episodes_usecase.dart';
import 'package:liste/screens/listener_flow/user_home_tab/domain/usecases/get_podcast_episode_usecase.dart';
import 'package:liste/screens/listener_flow/user_home_tab/domain/usecases/get_podcast_deep_usecase.dart';
import 'package:liste/screens/listener_flow/user_home_tab/domain/usecases/save_search_history_usecase.dart';
import 'package:liste/screens/listener_flow/user_home_tab/presentation/controller/home_event.dart';
import 'package:liste/screens/listener_flow/user_home_tab/presentation/controller/home_state.dart';
import '../../../../../core/utils/bloc_enum.dart';
import '../../data/models/popular_content_model.dart';

class HomeBloc extends Bloc<HomeEvent, HomeState> {
  final GetUserProfileCategoriesUseCase getUserProfileUseCase;
  final GetPodcastByCategory getPodcastPopularByCat;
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

  HomeBloc({
    required this.getPodcastPopularByCat,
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
    on<GetPodcastPopular>(_onGetPodcastPopular);
    on<GetPodcastSearchEvent>(_onGetPodcastSearch);
    on<SaveLastListenEvent>(_onSaveLastListen);
    on<GetLastListenEvent>(_onGetLastListen);
    on<ClearSearchEvent>(_onClearSearch);
    on<GetPodcastEpisodesEvent>(_onGetPodcastEpisodes);
    on<GetPodcastEpisodeEvent>(_onGetPodcastEpisode);
    on<GetPodcastDeepEvent>(_onGetDeepEpisode);
    on<GetSearchHistoryEvent>(_onGetSearchHistory);
    on<ClearSearchHistoryEvent>(_onClearSearchHistory);
    on<RemoveSearchQueryEvent>(_onRemoveSearchQuery);
    on<ResetHomeEvent>(_onResetHome);
  }

  void _onResetHome(ResetHomeEvent event, Emitter<HomeState> emit) {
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
    final isFirstPage = event.page == 1;
    final currentModel = state.popularContentModel;

    if (isFirstPage) {
      final cacheResult = await getPodcastPopularByCat.homeRepository
          .getCachedPopularPodcasts(event.lang, event.page ?? 1);

      cacheResult.fold((_) => null, (cachedContent) {
        if (cachedContent != null) {
          emit(
            state.copyWith(
              popularContentModel: cachedContent,
              popularRequestState: RequestState.loaded,
              currentPage: event.page ?? 1,
              hasReachedMax: false,
            ),
          );
        }
      });

      if (state.popularContentModel == null) {
        emit(
          state.copyWith(
            popularRequestState: RequestState.loading,
            hasReachedMax: false,
          ),
        );
      }
    }

    final response = await getPodcastPopularByCat.call(
      event.category,
      event.lang,
      limitPerPage: event.limit ?? 20,
      page: event.page ?? 1,
    );

    response.fold(
      (failure) {
        if (state.popularContentModel == null) {
          emit(
            state.copyWith(
              popularRequestState: RequestState.error,
              error: failure.message,
            ),
          );
        }
      },
      (popularContent) {
        final newList = popularContent.podcastSeries;
        final existingList = currentModel?.podcastSeries ?? [];

        final mergedList = isFirstPage
            ? newList
            : [...existingList, ...newList];

        final updatedModel = popularContent.copyWith(podcastSeries: mergedList);

        emit(
          state.copyWith(
            popularContentModel: updatedModel,
            popularRequestState: RequestState.loaded,
            currentPage: event.page ?? 1,
            hasReachedMax:
                newList.isEmpty || newList.length < (event.limit ?? 20),
          ),
        );
      },
    );
  }

  Future<void> _onGetPodcastSearch(
    GetPodcastSearchEvent event,
    Emitter<HomeState> emit,
  ) async {
    final isFirstPage = event.page == 1;
    final currentSearch = state.searchResult ?? [];

    if (isFirstPage && event.query.isNotEmpty) {
      emit(state.copyWith(searchRequestState: RequestState.loading));
      if (event.saveToHistory) {
        await saveSearchHistoryUseCase.call(event.query);
        final historyResult = await getSearchHistoryUseCase.call();
        historyResult.fold(
          (_) => null,
          (history) => emit(state.copyWith(searchHistory: history)),
        );
      }
    }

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

    final response = await getPodcastSearch.call(
      event.query,
      event.lang,
      page: event.page,
      limitPerPage: event.limit,
    );

    response.fold(
      (failure) {
        emit(
          state.copyWith(
            searchRequestState: RequestState.error,
            error: failure.message,
          ),
        );
      },
      (searchResult) {
        final mergedResult = isFirstPage
            ? searchResult
            : [...currentSearch, ...searchResult];

        emit(
          state.copyWith(
            searchRequestState: RequestState.loaded,
            searchResult: mergedResult,
            currentPage: event.page,
            hasReachedMax: searchResult.isEmpty,
          ),
        );
      },
    );
  }

  Future<void> _onSaveLastListen(
    SaveLastListenEvent event,
    Emitter<HomeState> emit,
  ) async {
    final response = await saveLastListenUseCase.call(
      event.uid,
      event.progress,
      event.episodeModel,
    );

    response.fold(
      (failure) {
        emit(state.copyWith(error: failure.message));
      },
      (_) {
        emit(
          state.copyWith(
            lastListenEntity: LastListenEntity(
              episodeModel: event.episodeModel,
              uid: event.uid,
              position: event.progress,
            ),
          ),
        );
      },
    );
  }

  Future<void> _onGetLastListen(
    GetLastListenEvent event,
    Emitter<HomeState> emit,
  ) async {
    emit(state.copyWith(lastListenState: RequestState.loading));
    final response = await getLastListenUseCase.call(event.uid);

    response.fold(
      (failure) {
        emit(
          state.copyWith(
            error: failure.message,
            lastListenState: RequestState.error,
          ),
        );
      },
      (lastListenEntity) {
        emit(
          state.copyWith(
            lastListenEntity: lastListenEntity,
            lastListenState: RequestState.loaded,
          ),
        );
      },
    );
  }

  Future<void> _onGetPodcastEpisodes(
    GetPodcastEpisodesEvent event,
    Emitter<HomeState> emit,
  ) async {
    final isFirstPage = event.page == 1;
    final currentEpisodes = state.podcastEpisodes[event.uuid] ?? [];

    if (isFirstPage) {
      final cacheResult = await getPodcastEpisodesUseCase.executeCached(
        event.uuid,
        event.page,
      );

      cacheResult.fold((_) => null, (cachedEpisodes) {
        if (cachedEpisodes != null && cachedEpisodes.isNotEmpty) {
          final updatedEpisodes = Map<String, List<EpisodeModel>>.from(
            state.podcastEpisodes,
          );
          updatedEpisodes[event.uuid] = cachedEpisodes;

          emit(
            state.copyWith(
              podcastEpisodes: updatedEpisodes,
              podcastEpisodesRequestState: RequestState.loaded,
            ),
          );
        }
      });
    }

    if (state.podcastEpisodes[event.uuid] == null || !isFirstPage) {
      emit(state.copyWith(podcastEpisodesRequestState: RequestState.loading));
    }

    final response = await getPodcastEpisodesUseCase.call(
      event.uuid,
      page: event.page,
      limitPerPage: event.limit,
    );

    response.fold(
      (failure) {
        if (state.podcastEpisodes[event.uuid] == null) {
          emit(
            state.copyWith(
              podcastEpisodesRequestState: RequestState.error,
              error: failure.message,
            ),
          );
        } else {
          emit(
            state.copyWith(podcastEpisodesRequestState: RequestState.loaded),
          );
        }
      },
      (episodes) {
        final mergedEpisodes = isFirstPage
            ? episodes
            : [...currentEpisodes, ...episodes];

        final updatedEpisodes = Map<String, List<EpisodeModel>>.from(
          state.podcastEpisodes,
        );
        updatedEpisodes[event.uuid] = mergedEpisodes;

        final updatedPages = Map<String, int>.from(state.podcastEpisodesPage);
        updatedPages[event.uuid] = event.page;

        final updatedReachedMax = Map<String, bool>.from(
          state.podcastEpisodesHasReachedMax,
        );
        updatedReachedMax[event.uuid] =
            episodes.isEmpty || episodes.length < event.limit;

        emit(
          state.copyWith(
            podcastEpisodes: updatedEpisodes,
            podcastEpisodesPage: updatedPages,
            podcastEpisodesHasReachedMax: updatedReachedMax,
            podcastEpisodesRequestState: RequestState.loaded,
          ),
        );
      },
    );
  }

  Future<void> _onGetPodcastEpisode(
    GetPodcastEpisodeEvent event,
    Emitter<HomeState> emit,
  ) async {
    emit(state.copyWith(transcriptRequestState: RequestState.loading));
    final response = await getPodcastEpisodeUseCase.call(event.uuid);

    response.fold(
      (failure) {
        emit(
          state.copyWith(
            transcriptRequestState: RequestState.error,
            error: failure.message,
          ),
        );
      },
      (episode) {
        emit(
          state.copyWith(
            transcriptRequestState: RequestState.loaded,
            currentTranscript: episode?.transcript,
          ),
        );
      },
    );
  }

  Future<void> _onGetDeepEpisode(
    GetPodcastDeepEvent event,
    Emitter<HomeState> emit,
  ) async {
    emit(state.copyWith(deepState: RequestState.loading));
    final response = await getPodcastDeepUsecase.call(
      event.uuid,
      event.type,
      event.channelId,
    );

    response.fold(
      (failure) {
        emit(
          state.copyWith(deepState: RequestState.error, error: failure.message),
        );
      },
      (episode) {
        emit(
          state.copyWith(deepState: RequestState.loaded, deepEpisode: episode),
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
      (failure) => emit(state.copyWith(error: failure.message)),
      (history) => emit(state.copyWith(searchHistory: history)),
    );
  }

  Future<void> _onClearSearchHistory(
    ClearSearchHistoryEvent event,
    Emitter<HomeState> emit,
  ) async {
    final result = await clearSearchHistoryUseCase.call();
    result.fold(
      (failure) => emit(state.copyWith(error: failure.message)),
      (_) => emit(state.copyWith(searchHistory: [])),
    );
  }

  Future<void> _onRemoveSearchQuery(
    RemoveSearchQueryEvent event,
    Emitter<HomeState> emit,
  ) async {
    final result = await removeSearchQueryUseCase.call(event.query);

    final bool isSuccess = result.fold((failure) {
      emit(state.copyWith(error: failure.message));
      return false;
    }, (_) => true);

    if (isSuccess) {
      final historyResult = await getSearchHistoryUseCase.call();
      historyResult.fold(
        (failure) => emit(state.copyWith(error: failure.message)),
        (history) => emit(state.copyWith(searchHistory: history)),
      );
    }
  }
}
