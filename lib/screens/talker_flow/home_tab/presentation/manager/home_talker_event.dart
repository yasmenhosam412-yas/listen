part of 'home_talker_bloc.dart';

class HomeTalkerEvent extends Equatable {
  const HomeTalkerEvent();

  @override
  List<Object?> get props => [];
}

class PublishEpisodeTalkerEvent extends HomeTalkerEvent {
  final PodcastEpisodePublishModel publishModel;

  const PublishEpisodeTalkerEvent({required this.publishModel});

  @override
  List<Object?> get props => [publishModel];
}

class GetPodcastEvent extends HomeTalkerEvent {}

class CreatePodcastEvent extends HomeTalkerEvent {
  final PodcastModel podcastModel;

  const CreatePodcastEvent({required this.podcastModel});

  @override
  List<Object?> get props => [podcastModel];
}

class UpdatePodcastEvent extends HomeTalkerEvent {
  final PodcastModel podcastModel;

  const UpdatePodcastEvent({required this.podcastModel});

  @override
  List<Object?> get props => [podcastModel];
}

class DeletePodcastEvent extends HomeTalkerEvent {}

class ResetHomeTalkerEvent extends HomeTalkerEvent {}
