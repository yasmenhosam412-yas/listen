import 'package:bloc/bloc.dart';
import 'package:equatable/equatable.dart';
import 'package:liste/core/utils/bloc_enum.dart';
import 'package:liste/screens/talker_flow/home_tab/data/models/podcast_episode_publish.dart';
import 'package:liste/screens/talker_flow/home_tab/data/models/podcast_model.dart';
import 'package:liste/screens/talker_flow/home_tab/domain/use_cases/create_podcast_usecase.dart';
import 'package:liste/screens/talker_flow/home_tab/domain/use_cases/delete_podcast_usecase.dart';
import 'package:liste/screens/talker_flow/home_tab/domain/use_cases/get_podcast_usecase.dart';
import 'package:liste/screens/talker_flow/home_tab/domain/use_cases/puplish_podast_usecase.dart';

part 'home_talker_event.dart';

part 'home_talker_state.dart';

class HomeTalkerBloc extends Bloc<HomeTalkerEvent, HomeTalkerState> {
  final PublishPodcastUseCase publishPodcastUseCase;
  final CreatePodcastUsecase createPodcastUsecase;
  final GetPodcastUsecase getPodcastUsecase;
  final DeletePodcastUsecase deletePodcastUsecase;

  HomeTalkerBloc(
    this.publishPodcastUseCase,
    this.createPodcastUsecase,
    this.getPodcastUsecase,
    this.deletePodcastUsecase,
  ) : super(const HomeTalkerState()) {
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
    on<GetPodcastEvent>((event, emit) async {
      emit(state.copyWith(requestStateGetPodcast: RequestState.loading));

      final response = await getPodcastUsecase.call();

      response.fold(
        (failure) {
          emit(
            state.copyWith(
              requestStateGetPodcast: RequestState.error,
              errorMessageGetPodcast: failure.message,
            ),
          );
        },
        (success) {
          emit(
            state.copyWith(
              requestStateGetPodcast: RequestState.loaded,
              podcastModel: success,
              nullPodcastModel: success == null,
            ),
          );
        },
      );
    });
    on<CreatePodcastEvent>((event, emit) async {
      emit(state.copyWith(requestState: RequestState.loading));

      final response = await createPodcastUsecase.call(event.podcastModel);

      response.fold(
        (failure) {
          emit(
            state.copyWith(
              requestState: RequestState.error,
              errorMessage: failure.message,
            ),
          );
        },
        (success) async {
          emit(state.copyWith(requestState: RequestState.loaded));
          add(GetPodcastEvent());
        },
      );
    });
    on<DeletePodcastEvent>((event, emit) async {
      emit(state.copyWith(requestState: RequestState.loading));

      final response = await deletePodcastUsecase.call();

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
          // تفريغ الحالة تماماً لضمان العودة لشاشة "إنشاء بودكاست"
          emit(state.copyWith(
            requestState: RequestState.loaded,
            requestStateGetPodcast: RequestState.loaded, 
            nullPodcastModel: true,
            published: [],
          ));
        },
      );
    });
  }
}
