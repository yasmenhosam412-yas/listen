part of 'home_talker_bloc.dart';

class HomeTalkerState extends Equatable {
  final RequestState requestState;
  final String errorMessage;
  final List<PodcastEpisodePublishModel> published;
  final RequestState requestStateGetPodcast;
  final String errorMessageGetPodcast;
  final PodcastModel? podcastModel;

  const HomeTalkerState({
    this.requestState = RequestState.initial,
    this.errorMessage = '',
    this.published = const [],
    this.requestStateGetPodcast = RequestState.initial,
    this.errorMessageGetPodcast = '',
    this.podcastModel,
  });

  HomeTalkerState copyWith({
    RequestState? requestState,
    String? errorMessage,
    List<PodcastEpisodePublishModel>? published,
    RequestState? requestStateGetPodcast,
    String? errorMessageGetPodcast,
    PodcastModel? podcastModel,
    bool nullPodcastModel = false,
  }) {
    return HomeTalkerState(
      requestState: requestState ?? this.requestState,
      errorMessage: errorMessage ?? this.errorMessage,
      published: published ?? this.published,
      requestStateGetPodcast:
          requestStateGetPodcast ?? this.requestStateGetPodcast,
      errorMessageGetPodcast:
          errorMessageGetPodcast ?? this.errorMessageGetPodcast,
      podcastModel: nullPodcastModel ? null : (podcastModel ?? this.podcastModel),
    );
  }

  @override
  List<Object?> get props => [
    requestState,
    errorMessage,
    published,
    requestStateGetPodcast,
    errorMessageGetPodcast,
    podcastModel,
  ];
}
