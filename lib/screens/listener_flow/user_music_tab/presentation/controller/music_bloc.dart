import 'package:bloc/bloc.dart';
import 'package:equatable/equatable.dart';
import 'package:liste/core/utils/bloc_enum.dart';
import 'package:liste/screens/listener_flow/user_music_tab/data/models/user_progress_model.dart';
import '../../../user_home_tab/data/models/popular_content_model.dart';
import '../../domain/usecases/delete_progress_usecase.dart';
import '../../domain/usecases/get_pregresses_usecase.dart';
import '../../domain/usecases/save_progresses_usecase.dart';

part 'music_event.dart';

part 'music_state.dart';

class MusicBloc extends Bloc<MusicEvent, MusicState> {
  final SaveProgressesUrlUseCase saveProgressesUrlUseCase;
  final GetProgressUseCase getProgressUseCase;
  final DeleteProgressUseCase deleteProgressUseCase;

  MusicBloc(
    this.saveProgressesUrlUseCase,
    this.getProgressUseCase,
    this.deleteProgressUseCase,
  ) : super(MusicState()) {
    on<GetUserProgressesEvent>((event, emit) async {
      emit(state.copyWith(requestState: RequestState.loading));
      final result = await getProgressUseCase.call();
      result.fold(
        (failure) => emit(
          state.copyWith(
            requestState: RequestState.error,
            errorMessage: failure.message,
          ),
        ),
        (progressList) => emit(
          state.copyWith(
            requestState: RequestState.loaded,
            userProgressModel: progressList,
          ),
        ),
      );
    });

    // Save user progress
    on<SaveUserProgressesEvent>((event, emit) async {
      emit(state.copyWith(requestState: RequestState.loading));
      final saveResult = await saveProgressesUrlUseCase.call(
        event.userProgressModel,
      );

      if (saveResult.isLeft()) {
        emit(
          state.copyWith(
            requestState: RequestState.error,
            errorMessage: saveResult.fold((f) => f.message, (_) => ''),
          ),
        );
        return;
      }

      final getResult = await getProgressUseCase.call();
      getResult.fold(
        (failure) => emit(
          state.copyWith(
            requestState: RequestState.error,
            errorMessage: failure.message,
          ),
        ),
        (progressList) => emit(
          state.copyWith(
            requestState: RequestState.loaded,
            userProgressModel: progressList,
          ),
        ),
      );
    });

    on<DeleteUserProgressEvent>((event, emit) async {
      emit(state.copyWith(requestState: RequestState.loading));
      final result = await deleteProgressUseCase.call(event.uuid);
      result.fold(
        (failure) => emit(
          state.copyWith(
            requestState: RequestState.error,
            errorMessage: failure.message,
          ),
        ),
        (_) => emit(state.copyWith(requestState: RequestState.loaded)),
      );
    });

    on<PlayEpisodeEvent>((event, emit) {
      final updatedPrevious = List<EpisodeModel>.from(state.previousEpisodes);
      if (!updatedPrevious.contains(event.currentEpisode)) {
        updatedPrevious.add(event.currentEpisode);
      }

      emit(
        state.copyWith(
          currentEpisode: event.currentEpisode,
          previousEpisodes: updatedPrevious,
        ),
      );
    });

    on<LoadPreviousEpisodesEvent>((event, emit) {
      emit(state.copyWith(previousEpisodes: state.previousEpisodes));
    });
  }
}
