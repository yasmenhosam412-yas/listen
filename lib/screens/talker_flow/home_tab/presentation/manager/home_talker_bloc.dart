import 'dart:async';

import 'package:bloc/bloc.dart';
import 'package:equatable/equatable.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:liste/core/utils/bloc_enum.dart';
import 'package:liste/screens/talker_flow/core/notify_new_episode.dart';
import 'package:liste/screens/talker_flow/home_tab/data/models/podcast_episode_publish.dart';
import 'package:liste/screens/talker_flow/home_tab/data/models/podcast_model.dart';
import 'package:liste/screens/talker_flow/home_tab/domain/use_cases/create_podcast_usecase.dart';
import 'package:liste/screens/talker_flow/home_tab/domain/use_cases/delete_podcast_usecase.dart';
import 'package:liste/screens/talker_flow/home_tab/domain/use_cases/get_podcast_usecase.dart';
import 'package:liste/screens/talker_flow/home_tab/domain/use_cases/puplish_podast_usecase.dart';
import 'package:liste/screens/talker_flow/home_tab/domain/use_cases/update_podcast_usecase.dart';

part 'home_talker_event.dart';

part 'home_talker_state.dart';

class HomeTalkerBloc extends Bloc<HomeTalkerEvent, HomeTalkerState> {
  final PublishPodcastUseCase publishPodcastUseCase;
  final CreatePodcastUsecase createPodcastUsecase;
  final GetPodcastUsecase getPodcastUsecase;
  final DeletePodcastUsecase deletePodcastUsecase;
  final UpdatePodcastUsecase updatePodcastUsecase;

  HomeTalkerBloc(
    this.publishPodcastUseCase,
    this.createPodcastUsecase,
    this.getPodcastUsecase,
    this.deletePodcastUsecase,
    this.updatePodcastUsecase,
  ) : super(const HomeTalkerState()) {
    on<ResetHomeTalkerEvent>((event, emit) => emit(const HomeTalkerState()));

    // ---------------- GET PODCAST ----------------
    on<GetPodcastEvent>((event, emit) async {
      if (state.requestStateGetPodcast == RequestState.loading) return;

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
              podcastModel: () => success,
              nullPodcastModel: success == null,
            ),
          );
        },
      );
    });

    // ---------------- PUBLISH EPISODE ----------------
    on<PublishEpisodeTalkerEvent>((event, emit) async {
      emit(state.copyWith(requestStateAction: RequestState.loading));

      final response = await publishPodcastUseCase.call(event.publishModel);

      response.fold(
        (failure) {
          emit(
            state.copyWith(
              requestStateAction: RequestState.error,
              errorMessage: failure.message,
            ),
          );
        },
        (success) {
          emit(
            state.copyWith(
              requestStateAction: RequestState.loaded,
              published: success,
            ),
          );
          final uid = FirebaseAuth.instance.currentUser?.uid;
          if (uid != null) {
            unawaited(
              notifyPublishedEpisodeToAllUsers(
                publisherUserId: uid,
                episode: event.publishModel,
              ),
            );
          }
        },
      );
    });

    // ---------------- CREATE PODCAST ----------------
    on<CreatePodcastEvent>((event, emit) async {
      emit(state.copyWith(requestStateAction: RequestState.loading));

      final response = await createPodcastUsecase.call(event.podcastModel);

      response.fold(
        (failure) {
          emit(
            state.copyWith(
              requestStateAction: RequestState.error,
              errorMessage: failure.message,
            ),
          );
        },
        (success) {
          final userId = FirebaseAuth.instance.currentUser?.uid;
          emit(state.copyWith(
            requestStateAction: RequestState.loaded,
            podcastModel: () => PodcastModel(
              podcastId: userId,
              podcastName: event.podcastModel.podcastName,
              podcastDesc: event.podcastModel.podcastDesc,
              podcastImage: event.podcastModel.podcastImage,
              podcastCategory: event.podcastModel.podcastCategory,
            ),
            nullPodcastModel: false,
          ));
          if (userId != null) {
            unawaited(
              notifyNewChannelToAllUsers(
                publisherUserId: userId,
                channelName: event.podcastModel.podcastName ?? '',
              ),
            );
          }
          add(GetPodcastEvent());
        },
      );
    });

    // ---------------- UPDATE PODCAST ----------------
    on<UpdatePodcastEvent>((event, emit) async {
      emit(state.copyWith(requestStateAction: RequestState.loading));

      final response = await updatePodcastUsecase.call(event.podcastModel);

      response.fold(
        (failure) {
          emit(
            state.copyWith(
              requestStateAction: RequestState.error,
              errorMessage: failure.message,
            ),
          );
        },
        (success) {
          emit(state.copyWith(
            requestStateAction: RequestState.loaded,
            podcastModel: () => event.podcastModel,
            nullPodcastModel: false,
          ));
          add(GetPodcastEvent());
        },
      );
    });

    // ---------------- DELETE PODCAST ----------------
    on<DeletePodcastEvent>((event, emit) async {
      emit(state.copyWith(requestStateAction: RequestState.loading));

      final response = await deletePodcastUsecase.call();

      response.fold(
        (failure) {
          emit(
            state.copyWith(
              requestStateAction: RequestState.error,
              errorMessage: failure.message,
            ),
          );
        },
        (success) {
          emit(
            state.copyWith(
              requestStateAction: RequestState.loaded,
              nullPodcastModel: true,
              podcastModel: () => null,
              published: [],
            ),
          );
        },
      );
    });
  }
}
