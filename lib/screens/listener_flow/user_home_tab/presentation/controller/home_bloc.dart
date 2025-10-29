import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:liste/screens/listener_flow/user_home_tab/domain/usecases/getPodcastByCategory.dart';
import 'package:liste/screens/listener_flow/user_home_tab/domain/usecases/get_lastlisten_usecase.dart';
import 'package:liste/screens/listener_flow/user_home_tab/domain/usecases/get_podcast_search.dart';
import 'package:liste/screens/listener_flow/user_home_tab/domain/usecases/get_user_profile_usecase.dart';
import 'package:liste/screens/listener_flow/user_home_tab/domain/usecases/save_lastlisten_usecase.dart';
import 'package:liste/screens/listener_flow/user_home_tab/presentation/controller/home_event.dart';
import 'package:liste/screens/listener_flow/user_home_tab/presentation/controller/home_state.dart';
import '../../../../../core/utils/bloc_enum.dart';

class HomeBloc extends Bloc<HomeEvent, HomeState> {
  final GetUserProfileCategoriesUseCase getUserProfileUseCase;
  final GetPadcastByCatgeory getPodcastPopularByCat;
  final GetLastListenUseCase getLastListenUseCase;
  final SaveLastListenUseCase saveLastListenUseCase;
  final GetPodcastSearch getPodcastSearch;

  HomeBloc({
    required this.getPodcastPopularByCat,
    required this.getUserProfileUseCase,
    required this.getLastListenUseCase,
    required this.saveLastListenUseCase,
    required this.getPodcastSearch,
  }) : super(const HomeState()) {
    on<GetPodcastPopular>(_onGetPodcastPopular);
    on<GetPodcastSearchEvent>(_onGetPodcastSearch);
    on<SaveLastListenEvent>(_onSaveLastListen);
    on<GetLastListenEvent>(_onGetLastListen);
  }

  Future<void> _onGetPodcastPopular(
    GetPodcastPopular event,
    Emitter<HomeState> emit,
  ) async {
    final isFirstPage = event.page == 1;
    final currentModel = state.popularContentModel;

    if (isFirstPage) {
      emit(state.copyWith(popularRequestState: RequestState.loading));
    }

    final response = await getPodcastPopularByCat.call(
      event.category,
      event.lang,
      limitPerPage: event.limit ?? 20,
      page: event.page ?? 1,
    );

    response.fold(
      (failure) {
        emit(
          state.copyWith(
            popularRequestState: RequestState.error,
            error: failure.message,
          ),
        );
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
            popularRequestState: isFirstPage
                ? RequestState.loaded
                : RequestState.idle,
            currentPage: event.page ?? 1,
            hasReachedMax: newList.isEmpty,
          ),
        );
      },
    );
  }

  Future<void> _onGetPodcastSearch(
    GetPodcastSearchEvent event,
    Emitter<HomeState> emit,
  ) async {
    emit(state.copyWith(popularRequestState: RequestState.loading));

    final response = await getPodcastSearch.call(event.query, event.lang);

    response.fold(
      (failure) {
        emit(
          state.copyWith(
            popularRequestState: RequestState.error,
            error: failure.message,
          ),
        );
      },
      (popularResult) {
        emit(
          state.copyWith(
            popularRequestState: RequestState.loaded,
            searchResult: popularResult,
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

    response.fold((failure) {
      emit(state.copyWith(error: failure.message));
    }, (_) {});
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
            lastListen: lastListenEntity,
            lastListenState: RequestState.loaded,
          ),
        );
      },
    );
  }
}
