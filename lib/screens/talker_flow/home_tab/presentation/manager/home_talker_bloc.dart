import 'package:bloc/bloc.dart';
import 'package:equatable/equatable.dart';
import 'package:liste/core/utils/bloc_enum.dart';
import 'package:liste/screens/talker_flow/home_tab/data/models/podcast_episode_publish.dart';
import 'package:liste/screens/talker_flow/home_tab/domain/use_cases/puplish_podast_usecase.dart';

part 'home_talker_event.dart';

part 'home_talker_state.dart';

class HomeTalkerBloc extends Bloc<HomeTalkerEvent, HomeTalkerState> {
  final PublishPodcastUseCase publishPodcastUseCase;

  HomeTalkerBloc(this.publishPodcastUseCase) : super(HomeTalkerState()) {
    on<PublishEpisodeTalkerEvent>((event, emit) async {
      emit(state.copyWith(requestState: RequestState.loading));

      final response = await publishPodcastUseCase.call(event.publishModel);

      response.fold(
        (failure) {
          emit(
            state.copyWith(
              requestState: RequestState.error,
              errorMessage: failure.message,
              published: [],
            ),
          );
        },
        (success) {
          emit(
            state.copyWith(
              requestState: RequestState.loaded,
              published: success,
            ),
          );
        },
      );
    });
  }
}
