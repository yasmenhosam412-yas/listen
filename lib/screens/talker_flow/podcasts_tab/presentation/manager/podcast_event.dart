import 'package:equatable/equatable.dart';

import '../../../home_tab/data/models/podcast_episode_publish.dart';

class PodcastTalkerEvent extends Equatable {
  const PodcastTalkerEvent();

  @override
  List<Object?> get props => [];
}

class GetPublishEpisodeTalkerEvent extends PodcastTalkerEvent {

  GetPublishEpisodeTalkerEvent();
}
