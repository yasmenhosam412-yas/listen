import 'package:equatable/equatable.dart';
import 'package:liste/screens/talker_flow/home_tab/data/models/podcast_episode_publish.dart';

class PodcastTalkerEvent extends Equatable {
  const PodcastTalkerEvent();

  @override
  List<Object?> get props => [];
}

class GetPublishEpisodeTalkerEvent extends PodcastTalkerEvent {
  const GetPublishEpisodeTalkerEvent();
}

class DeletePublishEpisodeTalkerEvent extends PodcastTalkerEvent {
  final String id;

  const DeletePublishEpisodeTalkerEvent(this.id);
}

class UpdatePublishEpisodeTalkerEvent extends PodcastTalkerEvent {
  final PodcastEpisodePublishModel episode;

  const UpdatePublishEpisodeTalkerEvent(this.episode);

  @override
  List<Object?> get props => [episode];
}

class ResetPodcastTalkerEvent extends PodcastTalkerEvent {}
