import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:liste/core/utils/bloc_enum.dart';
import 'package:liste/screens/listener_flow/user_home_tab/data/models/popular_content_model.dart';
import 'package:liste/screens/listener_flow/user_profile_tab/domain/usecases/change_user_password_usecase.dart';
import 'package:liste/screens/listener_flow/user_profile_tab/domain/usecases/clear_user_progresses.dart';
import 'package:liste/screens/listener_flow/user_profile_tab/domain/usecases/delete_use_case.dart';
import 'package:liste/screens/listener_flow/user_profile_tab/domain/usecases/edit_plan_usecase.dart';
import 'package:liste/screens/listener_flow/user_profile_tab/domain/usecases/edit_user_profile_usecase.dart';
import 'package:liste/screens/listener_flow/user_profile_tab/domain/usecases/update_favourite_categories_usecase.dart';
import 'package:liste/screens/listener_flow/user_profile_tab/domain/usecases/get_completed_usecase.dart';
import 'package:liste/screens/listener_flow/user_profile_tab/domain/usecases/get_podcast_by_categories.dart';
import 'package:liste/screens/listener_flow/user_profile_tab/domain/usecases/get_podcast_episodes.dart';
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
  final DeleteUseCase deleteUseCase;
  final GetUserProgress getUserProgress;
  final SaveUserProgressUseCase saveProgressUseCase;
  final GetPodcastByCategories getPodcastByCategories;
  final SaveCompletedUseCase saveCompletedUseCase;
  final GetCompletedUseCase getCompletedUseCase;
  final EditPlanUseCase editPlanUseCase;
  final EditUserProfileUseCase editUserProfileUseCase;
  final UpdateFavouriteCategoriesUseCase updateFavouriteCategoriesUseCase;
  final ChangeUserPasswordUseCase changeUserPasswordUseCase;
  final GetPodcastEpisodes getPodcastEpisodes;
  final ClearUserProgresses clearUserProgresses;

  ProfileBloc(
    this.getUserProfileUseCase,
    this.saveUserPlanUseCase,
    this.getUserPlanUseCase,
    this.getUserProgress,
    this.saveProgressUseCase,
    this.getPodcastByCategories,
    this.saveCompletedUseCase,
    this.getCompletedUseCase,
    this.editPlanUseCase,
    this.editUserProfileUseCase,
    this.updateFavouriteCategoriesUseCase,
    this.changeUserPasswordUseCase,
    this.getPodcastEpisodes,
    this.clearUserProgresses,
    this.deleteUseCase,
  ) : super(const ProfileState()) {
    on<ResetProfileEvent>((event, emit) => emit(const ProfileState()));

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
      if (state.userPlan == null) {
        emit(state.copyWith(planState: RequestState.loading));
      }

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

    on<DeleteEvent>((event, emit) async {
      final oldPlan = state.userPlan;
      final updatedPlan = state.userPlan
          ?.where((element) => element.uuid != event.uuid)
          .toList();

      emit(state.copyWith(userPlan: updatedPlan));

      final result = await deleteUseCase(event.uuid, event.uid);
      result.fold(
        (failure) =>
            emit(state.copyWith(userPlan: oldPlan, error: failure.message)),
        (_) {
          // Optimistically updated
        },
      );
    });

    on<SaveUserPlanEvent>((event, emit) async {
      final oldPlan = state.userPlan ?? [];

      if (oldPlan.any((e) => e.uuid == event.userPlan.uuid)) {
        return;
      }

      final updatedPlan = List<EpisodeModel>.from(oldPlan)..add(event.userPlan);

      emit(state.copyWith(userPlan: updatedPlan));

      final result = await saveUserPlanUseCase(event.uid, event.userPlan);

      result.fold(
        (failure) =>
            emit(state.copyWith(userPlan: oldPlan, error: failure.message)),
        (_) {},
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
      final result = await saveProgressUseCase.call(event.progressModel);
      result.fold(
        (failure) => emit(state.copyWith(error: failure.message)),
        (_) {},
      );
    });

    on<EditUserProfileEvent>((event, emit) async {
      emit(state.copyWith(profileEditState: RequestState.loading));

      final result = await editUserProfileUseCase(
        event.uid,
        event.username,
        event.image,
      );

      result.fold(
        (failure) => emit(
          state.copyWith(
            profileEditState: RequestState.error,
            error: failure.message,
          ),
        ),
        (user) => emit(
          state.copyWith(
            profileEditState: RequestState.loaded,
            userModel: user,
          ),
        ),
      );
    });

    on<UpdateFavouriteCategoriesEvent>((event, emit) async {
      emit(state.copyWith(categoriesEditState: RequestState.loading));

      final result = await updateFavouriteCategoriesUseCase(
        event.uid,
        event.categories,
      );

      result.fold(
        (failure) => emit(
          state.copyWith(
            categoriesEditState: RequestState.error,
            error: failure.message,
          ),
        ),
        (user) => emit(
          state.copyWith(
            categoriesEditState: RequestState.loaded,
            userModel: user,
          ),
        ),
      );
    });

    on<ChangePassEvent>((event, emit) async {
      emit(state.copyWith(profileEditPassState: RequestState.loading));

      final result = await changeUserPasswordUseCase.call(
        event.oldpass,
        event.newpass,
      );
      result.fold(
        (failure) => emit(
          state.copyWith(
            error: failure.message,
            profileEditPassState: RequestState.error,
          ),
        ),
        (success) {
          emit(state.copyWith(profileEditPassState: RequestState.loaded));
        },
      );
    });

    on<SaveUserCompletedEvent>((event, emit) async {
      final result = await saveCompletedUseCase.call(event.progressModel);
      result.fold(
        (failure) => emit(state.copyWith(error: failure.message)),
        (_) {
          add(const GetUserCompletedEvent());
        },
      );
    });

    on<GetPodcastEpisodeByUuid>((event, emit) async {
      emit(state.copyWith(episodesState: RequestState.loading, episodes: []));
      final result = await getPodcastEpisodes.call(event.uuid);
      result.fold(
        (failure) => emit(
          state.copyWith(
            error: failure.message,
            episodesState: RequestState.error,
          ),
        ),
        (right) {
          emit(
            state.copyWith(episodes: right, episodesState: RequestState.loaded),
          );
        },
      );
    });

    on<ClearProgressesEvent>((event, emit) async {
      emit(state.copyWith(clearState: RequestState.loading));
      try {
        await clearUserProgresses.clearProgresses();
        emit(
          state.copyWith(
            clearState: RequestState.loaded,
            userProgressModel: [],
          ),
        );
      } catch (e) {
        emit(
          state.copyWith(clearState: RequestState.error, error: e.toString()),
        );
      }
    });

    on<GetUserCompletedEvent>((event, emit) async {
      emit(state.copyWith(completedState: RequestState.loading));

      final result = await getCompletedUseCase.call();
      result.fold(
        (failure) => emit(
          state.copyWith(
            completedState: RequestState.error,
            error: failure.message,
          ),
        ),
        (completed) => emit(
          state.copyWith(
            completedState: RequestState.loaded,
            userCompltedModel: completed,
          ),
        ),
      );
    });
  }
}
