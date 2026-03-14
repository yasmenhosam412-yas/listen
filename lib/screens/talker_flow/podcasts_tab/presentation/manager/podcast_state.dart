import 'package:equatable/equatable.dart';

import '../../../../../core/utils/bloc_enum.dart';
import '../../../home_tab/data/models/podcast_episode_publish.dart';

class PodcastTalkerState extends Equatable {
  final RequestState requestState;
  final RequestState requestStateDelete;
  final String errorMessage;
  final List<PodcastEpisodePublishModel> published;

  const PodcastTalkerState({
    this.requestState = RequestState.initial,
    this.requestStateDelete = RequestState.initial,
    this.errorMessage = '',
    this.published = const [],
  });

  PodcastTalkerState copyWith({
    RequestState? requestState,
    RequestState? requestStateDelete,
    String? errorMessage,
    List<PodcastEpisodePublishModel>? published,
  }) {
    return PodcastTalkerState(
      requestState: requestState ?? this.requestState,
      errorMessage: errorMessage ?? this.errorMessage,
      published: published ?? this.published,
      requestStateDelete: requestStateDelete ?? this.requestStateDelete,
    );
  }

  @override
  List<Object?> get props => [
    requestState,
    errorMessage,
    published,
    requestStateDelete,
  ];
}
