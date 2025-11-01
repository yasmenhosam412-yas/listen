import 'package:bloc/bloc.dart';
import 'package:equatable/equatable.dart';
import 'package:liste/screens/talker_flow/podcasts_tab/presentation/manager/podcast_event.dart';
import 'package:liste/screens/talker_flow/podcasts_tab/presentation/manager/podcast_state.dart';

import '../../../../../core/utils/bloc_enum.dart';
import '../../domain/use_cases/get_user_published_usecase.dart';

class PodcastBloc extends Bloc<PodcastTalkerEvent, PodcastTalkerState> {
  final GetUserPublishedUseCase publishPodcastUseCase;

  PodcastBloc(this.publishPodcastUseCase) : super(PodcastTalkerState()) {
    on<GetPublishEpisodeTalkerEvent>((event, emit) async {
      emit(state.copyWith(requestState: RequestState.loading));

      final response = await publishPodcastUseCase.call();

      response.fold(
        (failure) {
          emit(
            state.copyWith(
              requestState: RequestState.error,
              message: failure.message,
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
