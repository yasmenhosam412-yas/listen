import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:liste/core/utils/bloc_enum.dart';
import 'package:liste/screens/talker_flow/podcasts_tab/domain/use_cases/delete_episode_usecase.dart';
import 'package:liste/screens/talker_flow/podcasts_tab/domain/use_cases/get_user_published_usecase.dart';
import 'package:liste/screens/talker_flow/podcasts_tab/domain/use_cases/update_episode_usecase.dart';
import 'package:liste/screens/talker_flow/podcasts_tab/presentation/manager/podcast_event.dart';
import 'package:liste/screens/talker_flow/podcasts_tab/presentation/manager/podcast_state.dart';

class PodcastBloc extends Bloc<PodcastTalkerEvent, PodcastTalkerState> {
  final GetUserPublishedUseCase getUserPublishedUseCase;
  final DeleteEpisodeUsecase deleteEpisodeUsecase;
  final UpdateEpisodeUseCase updateEpisodeUseCase;

  PodcastBloc(
    this.getUserPublishedUseCase,
    this.deleteEpisodeUsecase,
    this.updateEpisodeUseCase,
  ) : super(const PodcastTalkerState()) {
    on<GetPublishEpisodeTalkerEvent>(_onGetPublishEpisodeTalker);
    on<DeletePublishEpisodeTalkerEvent>(_onDeletePublishEpisodeTalker);
    on<UpdatePublishEpisodeTalkerEvent>(_onUpdatePublishEpisodeTalker);
    on<ResetPodcastTalkerEvent>((event, emit) => emit(const PodcastTalkerState()));
  }

  Future<void> _onGetPublishEpisodeTalker(
    GetPublishEpisodeTalkerEvent event,
    Emitter<PodcastTalkerState> emit,
  ) async {
    if (state.requestState == RequestState.loading) return;

    emit(state.copyWith(requestState: RequestState.loading));

    final result = await getUserPublishedUseCase.call();

    result.fold(
      (failure) => emit(
        state.copyWith(
          requestState: RequestState.error,
          errorMessage: failure.message,
        ),
      ),
      (episodes) =>
          emit(state.copyWith(requestState: RequestState.loaded, published: episodes)),
    );
  }

  Future<void> _onDeletePublishEpisodeTalker(
    DeletePublishEpisodeTalkerEvent event,
    Emitter<PodcastTalkerState> emit,
  ) async {
    final result = await deleteEpisodeUsecase.call(event.id);

    result.fold(
      (failure) => emit(
        state.copyWith(
          requestState: RequestState.error,
          errorMessage: failure.message,
        ),
      ),
      (_) {
        final newEpisodes =
            state.published.where((e) => e.uuid != event.id).toList();
        emit(state.copyWith(published: newEpisodes));
      },
    );
  }

  Future<void> _onUpdatePublishEpisodeTalker(
    UpdatePublishEpisodeTalkerEvent event,
    Emitter<PodcastTalkerState> emit,
  ) async {
    final result = await updateEpisodeUseCase.call(event.episode);

    result.fold(
      (failure) => emit(
        state.copyWith(
          requestState: RequestState.error,
          errorMessage: failure.message,
        ),
      ),
      (_) {
        final newEpisodes = state.published.map((e) {
          return e.uuid == event.episode.uuid ? event.episode : e;
        }).toList();
        emit(state.copyWith(published: newEpisodes));
      },
    );
  }
}
