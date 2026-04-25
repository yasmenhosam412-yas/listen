import 'package:equatable/equatable.dart';
import 'package:liste/core/utils/bloc_enum.dart';
import 'package:liste/screens/listener_flow/user_home_tab/data/models/popular_content_model.dart';

class PublishState extends Equatable {
  final String? errorMessage;
  final RequestState requestState;
  final List<PodcastSeriesModel> publishedPodcasts;

  const PublishState({
    this.errorMessage,
    this.requestState = RequestState.initial,
    this.publishedPodcasts = const [],
  });

  PublishState copyWith({
    String? errorMessage,
    RequestState? requestState,
    List<PodcastSeriesModel>? publishedPodcasts,
  }) {
    return PublishState(
      requestState: requestState ?? this.requestState,
      errorMessage: errorMessage ?? this.errorMessage,
      publishedPodcasts: publishedPodcasts ?? this.publishedPodcasts,
    );
  }

  @override
  List<Object?> get props => [errorMessage, requestState, publishedPodcasts];
}
