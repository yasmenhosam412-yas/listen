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
