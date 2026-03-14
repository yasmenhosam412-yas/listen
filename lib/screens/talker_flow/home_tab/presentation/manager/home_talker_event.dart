part of 'home_talker_bloc.dart';

class HomeTalkerEvent extends Equatable {
  const HomeTalkerEvent();

  @override
  List<Object?> get props => [];
}

class PublishEpisodeTalkerEvent extends HomeTalkerEvent {
  final PodcastEpisodePublishModel publishModel;

  const PublishEpisodeTalkerEvent({required this.publishModel});
}

class GetPodcastEvent extends HomeTalkerEvent {}

class CreatePodcastEvent extends HomeTalkerEvent {
  final PodcastModel podcastModel;

  const CreatePodcastEvent({required this.podcastModel});
}

class DeletePodcastEvent extends HomeTalkerEvent {}
