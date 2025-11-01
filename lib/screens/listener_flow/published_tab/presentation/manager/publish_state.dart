import 'package:equatable/equatable.dart';
import 'package:liste/core/utils/bloc_enum.dart';
import 'package:liste/screens/talker_flow/home_tab/data/models/podcast_episode_publish.dart';

class PublishState extends Equatable {
  final String? errorMessage;
  final RequestState? requestState;
  final List<PodcastEpisodePublishModel> publishedEpisodes;

  const PublishState({
    this.errorMessage,
    this.requestState,
    this.publishedEpisodes = const [],
  });

  PublishState copyWith({
    String? errorMessage,
    RequestState? requestState,
    List<PodcastEpisodePublishModel>? publishedEpisodes,
  }) {
    return PublishState(
      requestState: requestState ?? this.requestState,
      errorMessage: errorMessage ?? this.errorMessage,
      publishedEpisodes: publishedEpisodes ?? this.publishedEpisodes,
    );
  }

  @override
  List<Object?> get props => [errorMessage, requestState, publishedEpisodes];
}
