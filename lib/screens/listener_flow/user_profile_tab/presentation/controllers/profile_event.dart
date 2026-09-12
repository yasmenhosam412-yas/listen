import 'package:equatable/equatable.dart';
import 'package:liste/core/utils/enums.dart';
import 'package:liste/screens/listener_flow/user_home_tab/data/models/popular_content_model.dart';
import '../../../user_home_tab/data/models/user_progress_model.dart';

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
  final EpisodeModel userPlan;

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


class DeleteEvent extends ProfileEvent {
  final  String uuid;
  final  String uid;
  const DeleteEvent(this.uuid, this.uid);
}

class SaveUserProgressEvent extends ProfileEvent {
  final UserProgressModel progressModel;

  const SaveUserProgressEvent(this.progressModel);
}

class SaveUserCompletedEvent extends ProfileEvent {
  final UserProgressModel progressModel;

  const SaveUserCompletedEvent(this.progressModel);
}

class GetPodcastEpisodeByUuid extends ProfileEvent {
  final String uuid;

  const GetPodcastEpisodeByUuid(this.uuid);
}

class GetUserCompletedEvent extends ProfileEvent {
  const GetUserCompletedEvent();
}

/// Loads profile + plan + progress + completed in parallel (one event).
class LoadListenerProfileEvent extends ProfileEvent {
  final String uid;
  final bool force;

  const LoadListenerProfileEvent({
    required this.uid,
    this.force = false,
  });

  @override
  List<Object?> get props => [uid, force];
}

class ClearProgressesEvent extends ProfileEvent {}

class EditUserPlanEvent extends ProfileEvent {
  final String uid;
  final EpisodeModel usePlan;

  const EditUserPlanEvent(this.uid, this.usePlan);
}

class EditUserProfileEvent extends ProfileEvent {
  final String uid;
  final String username;
  final String? image;

  const EditUserProfileEvent({
    required this.uid,
    required this.username,
    required this.image,
  });
}

class UpdateFavouriteCategoriesEvent extends ProfileEvent {
  final String uid;
  final List<String> categories;

  const UpdateFavouriteCategoriesEvent({
    required this.uid,
    required this.categories,
  });

  @override
  List<Object?> get props => [uid, categories];
}

class ChangePassEvent extends ProfileEvent {
  final String oldpass;
  final String? newpass;

  const ChangePassEvent({required this.oldpass, required this.newpass});
}

class ResetProfileEvent extends ProfileEvent {}
