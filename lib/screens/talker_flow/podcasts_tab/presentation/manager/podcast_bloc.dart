import 'package:bloc/bloc.dart';
import 'package:liste/screens/talker_flow/podcasts_tab/domain/use_cases/delete_episode_usecase.dart';
import 'package:liste/screens/talker_flow/podcasts_tab/domain/use_cases/update_episode_usecase.dart';
import 'package:liste/screens/talker_flow/podcasts_tab/presentation/manager/podcast_event.dart';
import 'package:liste/screens/talker_flow/podcasts_tab/presentation/manager/podcast_state.dart';

import '../../../../../core/utils/bloc_enum.dart';
import '../../domain/use_cases/get_user_published_usecase.dart';

class PodcastBloc extends Bloc<PodcastTalkerEvent, PodcastTalkerState> {
  final GetUserPublishedUseCase publishPodcastUseCase;
  final DeleteEpisodeUsecase deleteEpisodeUsecase;
  final UpdateEpisodeUseCase updateEpisodeUseCase;

  PodcastBloc(
    this.publishPodcastUseCase,
    this.deleteEpisodeUsecase,
    this.updateEpisodeUseCase,
  ) : super(PodcastTalkerState()) {
    on<GetPublishEpisodeTalkerEvent>((event, emit) async {
      emit(state.copyWith(requestState: RequestState.loading));

      final response = await publishPodcastUseCase.call();

      response.fold(
        (failure) {
          emit(
            state.copyWith(
              requestState: RequestState.error,
              errorMessage: failure.message,
            ),
          );
        },
        (success) {
          emit(
            state.copyWith(
              requestState: RequestState.loaded,
              published: success,
              errorMessage: "",
            ),
          );
        },
      );
    });

    on<DeletePublishEpisodeTalkerEvent>((event, emit) async {
      emit(
        state.copyWith(
          requestStateDelete: RequestState.loading,
          errorMessage: "",
        ),
      );

      final response = await deleteEpisodeUsecase.call(event.id);

      response.fold(
        (failure) {
          emit(
            state.copyWith(
              requestStateDelete: RequestState.error,
              errorMessage: failure.message,
            ),
          );
        },
        (success) {
          final updatedList =
              state.published.where((episode) => episode.uuid != event.id).toList();

          emit(
            state.copyWith(
              requestStateDelete: RequestState.loaded,
              published: updatedList,
            ),
          );
        },
      );
    });

    on<UpdatePublishEpisodeTalkerEvent>((event, emit) async {
      emit(state.copyWith(requestState: RequestState.loading));

      final response = await updateEpisodeUseCase.call(event.episode);

      response.fold(
        (failure) {
          emit(
            state.copyWith(
              requestState: RequestState.error,
              errorMessage: failure.message,
            ),
          );
        },
        (success) {
          final updatedList = state.published.map((e) {
            return e.uuid == event.episode.uuid ? event.episode : e;
          }).toList();

          emit(
            state.copyWith(
              requestState: RequestState.loaded,
              published: updatedList,
            ),
          );
        },
      );
    });
  }
}
