import 'package:equatable/equatable.dart';
import 'package:liste/core/utils/bloc_enum.dart';
import 'package:liste/screens/listener_flow/user_profile_tab/data/models/user_plan.dart';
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
  final String? error;
  final UserPlan? userPlan;
  final PopularContentModel? podcasts;
  final List<UserProgressModel>? userProgressModel;
  final List<UserProgressModel>? userCompltedModel;
  final int? userProgressModelCount;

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
    this.progressState = RequestState.loading,
    this.completedState = RequestState.loading,
    this.userProgressModelCount,
  });

  ProfileState copyWith({
    UserModel? userModel,
    UserPlan? userPlan,
    PopularContentModel? podcasts,
    List<UserProgressModel>? userProgressModel,
    List<UserProgressModel>? userCompltedModel,
    int? userProgressModelCount,
    String? error,
    RequestState? profileState,
    RequestState? profileEditState,
    RequestState? profileEditPassState,
    RequestState? planState,
    RequestState? progressState,
    RequestState? completedState,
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
      completedState: completedState ?? this.completedState,
      userProgressModelCount:
          userProgressModelCount ?? this.userProgressModelCount,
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
    profileEditPassState,
  ];
}
