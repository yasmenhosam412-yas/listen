import 'package:equatable/equatable.dart';
import 'package:liste/core/utils/enums.dart';
import 'package:liste/screens/listener_flow/user_music_tab/data/models/user_progress_model.dart';
import 'package:liste/screens/listener_flow/user_profile_tab/data/models/user_plan.dart';

import '../../../user_home_tab/data/models/popular_content_model.dart';

abstract class ProfileEvent extends Equatable {
  const ProfileEvent();

  @override
  List<Object?> get props => [];
}

class GetUserProfileEvent extends ProfileEvent {
  final String uid;

  const GetUserProfileEvent({required this.uid});
}

class GetUserPlanEvent extends ProfileEvent {
  final String uid;

  const GetUserPlanEvent({required this.uid});
}

class SaveUserPlanEvent extends ProfileEvent {
  final String uid;
  final UserPlan userPlan;

  const SaveUserPlanEvent(this.userPlan, {required this.uid});
}

class GetPodcastByCategoriesEvent extends ProfileEvent {
  final String lang;
  final List<Genre> cats;
  final int limit;
  final int page;

  const GetPodcastByCategoriesEvent({
    required this.limit,
    required this.page,
    required this.lang,
    required this.cats,
  });
}

class GetUserProgressEvent extends ProfileEvent {
  const GetUserProgressEvent();
}

class SaveUserProgressEvent extends ProfileEvent {
  final UserProgressModel progressModel;

  const SaveUserProgressEvent(this.progressModel);
}
class SaveUserCompletedEvent extends ProfileEvent {
  final UserProgressModel progressModel;

  const SaveUserCompletedEvent(this.progressModel);
}

class GetUserCompletedEvent extends ProfileEvent {
  const GetUserCompletedEvent();
}