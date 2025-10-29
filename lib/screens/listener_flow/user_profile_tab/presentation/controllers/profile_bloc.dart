import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:liste/core/utils/bloc_enum.dart';
import 'package:liste/screens/listener_flow/user_profile_tab/data/models/user_plan.dart';
import 'package:liste/screens/listener_flow/user_profile_tab/domain/usecases/get_completed_usecase.dart';
import 'package:liste/screens/listener_flow/user_profile_tab/domain/usecases/get_podcast_by_categories.dart';
import 'package:liste/screens/listener_flow/user_profile_tab/domain/usecases/get_user_plan_usercase.dart';
import 'package:liste/screens/listener_flow/user_profile_tab/domain/usecases/get_user_profile_usecase.dart';
import 'package:liste/screens/listener_flow/user_profile_tab/domain/usecases/get_user_progress.dart';
import 'package:liste/screens/listener_flow/user_profile_tab/domain/usecases/save_completed_usecase.dart';
import 'package:liste/screens/listener_flow/user_profile_tab/domain/usecases/save_user_plan_usecase.dart';
import '../../domain/usecases/save_progress_usecase.dart';
import 'profile_event.dart';
import 'profile_state.dart';

class ProfileBloc extends Bloc<ProfileEvent, ProfileState> {
  final GetUserProfileUseCase getUserProfileUseCase;
  final SaveUserPlanUseCase saveUserPlanUseCase;
  final GetUserPlanUseCase getUserPlanUseCase;
  final GetUserProgress getUserProgress;
  final SaveUserProgressUseCase saveProgressUseCase;
  final GetPodcastByCategories getPodcastByCategories;
  final SaveCompletedUseCase saveCompletedUseCase;
  final GetCompletedUseCase getCompletedUseCase;

  ProfileBloc(
    this.getUserProfileUseCase,
    this.saveUserPlanUseCase,
    this.getUserPlanUseCase,
    this.getUserProgress,
    this.saveProgressUseCase,
    this.getPodcastByCategories,
    this.saveCompletedUseCase,
    this.getCompletedUseCase,
  ) : super(const ProfileState()) {
    on<GetUserProfileEvent>((event, emit) async {
      emit(state.copyWith(profileState: RequestState.loading));

      final result = await getUserProfileUseCase(event.uid);
      result.fold(
        (failure) => emit(
          state.copyWith(
            profileState: RequestState.error,
            error: failure.message,
          ),
        ),
        (user) => emit(
          state.copyWith(profileState: RequestState.loaded, userModel: user),
        ),
      );
    });

    on<GetPodcastByCategoriesEvent>((event, emit) async {
      if (event.page == 1) {
        emit(state.copyWith(profileState: RequestState.loading));
      }

      final result = await getPodcastByCategories(
        event.cats,
        event.lang,
        page: event.page,
        limit: event.limit,
      );

      result.fold(
        (failure) => emit(
          state.copyWith(
            profileState: RequestState.error,
            error: failure.message,
          ),
        ),
        (newPods) {
          final oldPods = state.podcasts;

          final updatedPods = (event.page == 1 || oldPods == null)
              ? newPods
              : oldPods.copyWith(
                  podcastSeries: [
                    ...oldPods.podcastSeries,
                    ...newPods.podcastSeries,
                  ],
                );

          emit(
            state.copyWith(
              profileState: RequestState.loaded,
              podcasts: updatedPods,
            ),
          );
        },
      );
    });

    on<GetUserPlanEvent>((event, emit) async {
      emit(state.copyWith(planState: RequestState.loading));

      final result = await getUserPlanUseCase(event.uid);
      result.fold(
        (failure) => emit(
          state.copyWith(planState: RequestState.error, error: failure.message),
        ),
        (plan) => emit(
          state.copyWith(planState: RequestState.loaded, userPlan: plan),
        ),
      );
    });

    on<SaveUserPlanEvent>((event, emit) async {
      emit(state.copyWith(planState: RequestState.loading));

      final result = await saveUserPlanUseCase(event.uid, event.userPlan);
      result.fold(
        (failure) => emit(
          state.copyWith(planState: RequestState.error, error: failure.message),
        ),
        (success) async {
          final updatedPlan = await getUserPlanUseCase(event.uid);
          updatedPlan.fold(
            (failure) => emit(
              state.copyWith(
                planState: RequestState.error,
                error: failure.message,
              ),
            ),
            (plan) => emit(
              state.copyWith(planState: RequestState.loaded, userPlan: plan),
            ),
          );
        },
      );
    });

    on<GetUserProgressEvent>((event, emit) async {
      emit(state.copyWith(progressState: RequestState.loading));

      final result = await getUserProgress.call();
      result.fold(
        (failure) => emit(
          state.copyWith(
            progressState: RequestState.error,
            error: failure.message,
          ),
        ),
        (progressList) => emit(
          state.copyWith(
            progressState: RequestState.loaded,
            userProgressModel: progressList,
          ),
        ),
      );
    });

    on<SaveUserProgressEvent>((event, emit) async {
      emit(state.copyWith(progressState: RequestState.loading));

      final result = await saveProgressUseCase.call(event.progressModel);
      result.fold(
        (failure) => emit(
          state.copyWith(
            progressState: RequestState.error,
            error: failure.message,
          ),
        ),
        (_) => emit(state.copyWith(progressState: RequestState.loaded)),
      );
    });
    on<SaveUserCompletedEvent>((event, emit) async {
      emit(state.copyWith(progressState: RequestState.loading));

      final result = await saveCompletedUseCase.call(event.progressModel);
      result.fold(
        (failure) => emit(
          state.copyWith(
            progressState: RequestState.error,
            error: failure.message,
          ),
        ),
        (_) => emit(state.copyWith(progressState: RequestState.loaded)),
      );
    });

    on<GetUserCompletedEvent>((event, emit) async {
      emit(state.copyWith(progressState: RequestState.loading));

      final result = await getCompletedUseCase.call();
      result.fold(
        (failure) => emit(
          state.copyWith(
            progressState: RequestState.error,
            error: failure.message,
          ),
        ),
        (completed) => emit(
          state.copyWith(
            progressState: RequestState.loaded,
            userCompltedModel: completed,

          ),
        ),
      );
    });
  }
}
