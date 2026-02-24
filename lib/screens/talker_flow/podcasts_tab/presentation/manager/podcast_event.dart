import 'package:equatable/equatable.dart';


class PodcastTalkerEvent extends Equatable {
  const PodcastTalkerEvent();

  @override
  List<Object?> get props => [];
}

class GetPublishEpisodeTalkerEvent extends PodcastTalkerEvent {

  const GetPublishEpisodeTalkerEvent();
}
