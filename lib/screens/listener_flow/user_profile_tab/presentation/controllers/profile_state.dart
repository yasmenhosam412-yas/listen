import 'package:equatable/equatable.dart';
import 'package:liste/core/utils/bloc_enum.dart';
import '../../../../auth/data/models/user_model.dart';
import '../../../user_home_tab/data/models/popular_content_model.dart';
import '../../../user_home_tab/data/models/user_progress_model.dart';

class ProfileState extends Equatable {
  final UserModel? userModel;
  final RequestState profileState;
  final RequestState planState;
  final RequestState progressState;
  final RequestState completedState;
  final RequestState profileEditPassState;
  final RequestState profileEditState;
  final RequestState categoriesEditState;
  final RequestState episodesState;
  final RequestState clearState;
  final String? error;
  final List<EpisodeModel>? userPlan;
  final PopularContentModel? podcasts;
  final List<UserProgressModel>? userProgressModel;
  final List<UserProgressModel>? userCompltedModel;
  final int? userProgressModelCount;
  final List<EpisodeModel>? episodes;
  final EpisodeModel? episodeModel;

  const ProfileState({
    this.userModel,
    this.userPlan,
    this.podcasts,
    this.userProgressModel,
    this.userCompltedModel,
    this.error,
    this.profileState = RequestState.loading,
    this.planState = RequestState.loading,
    this.profileEditState = RequestState.idle,
    this.profileEditPassState = RequestState.idle,
    this.categoriesEditState = RequestState.idle,
    this.progressState = RequestState.loading,
    this.completedState = RequestState.loading,
    this.userProgressModelCount,
    this.episodes,
    this.episodesState = RequestState.initial,  this.clearState = RequestState.initial, this.episodeModel,
  });

  ProfileState copyWith({
    UserModel? userModel,
    List<EpisodeModel>? userPlan,
    PopularContentModel? podcasts,
    List<UserProgressModel>? userProgressModel,
    List<UserProgressModel>? userCompltedModel,
    List<EpisodeModel>? episodes,
    int? userProgressModelCount,
    String? error,
    RequestState? profileState,
    RequestState? profileEditState,
    RequestState? profileEditPassState,
    RequestState? categoriesEditState,
    RequestState? planState,
    RequestState? progressState,
    RequestState? completedState,
    RequestState? clearState,
    RequestState? episodesState,
    EpisodeModel? episodeModel
  }) {
    return ProfileState(
      userModel: userModel ?? this.userModel,
      userPlan: userPlan ?? this.userPlan,
      podcasts: podcasts ?? this.podcasts,
      userProgressModel: userProgressModel ?? this.userProgressModel,
      userCompltedModel: userCompltedModel ?? this.userCompltedModel,
      error: error ?? this.error,
      profileState: profileState ?? this.profileState,
      planState: planState ?? this.planState,
      progressState: progressState ?? this.progressState,
      profileEditPassState: profileEditPassState ?? this.profileEditPassState,
      profileEditState: profileEditState ?? this.profileEditState,
      categoriesEditState: categoriesEditState ?? this.categoriesEditState,
      completedState: completedState ?? this.completedState,
      userProgressModelCount:
          userProgressModelCount ?? this.userProgressModelCount,
      episodes: episodes ?? this.episodes,
      episodesState: episodesState ?? this.episodesState,
      clearState: clearState ?? this.clearState,
      episodeModel: episodeModel ?? this.episodeModel
    );
  }

  @override
  List<Object?> get props => [
    userModel,
    userPlan,
    podcasts,
    userProgressModel,
    error,
    profileState,
    planState,
    progressState,
    completedState,
    userProgressModelCount,
    userCompltedModel,
    profileEditState,
    categoriesEditState,
    episodes,
    profileEditPassState,
    episodesState,
    clearState,
    episodeModel
  ];
}
