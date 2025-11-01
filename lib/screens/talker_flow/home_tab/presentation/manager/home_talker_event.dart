part of 'home_talker_bloc.dart';

class HomeTalkerEvent extends Equatable {
  const HomeTalkerEvent();

  @override
  List<Object?> get props => [];
}

class PublishEpisodeTalkerEvent extends HomeTalkerEvent {
  final PodcastEpisodePublishModel publishModel;

  PublishEpisodeTalkerEvent({required this.publishModel});
}
