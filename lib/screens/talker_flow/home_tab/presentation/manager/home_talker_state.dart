part of 'home_talker_bloc.dart';

class HomeTalkerState extends Equatable {
  final RequestState requestStateAction;
  final RequestState requestStateGetPodcast;

  final String errorMessage;
  final String errorMessageGetPodcast;

  final List<PodcastEpisodePublishModel> published;
  final PodcastModel? podcastModel;
  final bool nullPodcastModel;

  const HomeTalkerState({
    this.requestStateAction = RequestState.initial,
    this.requestStateGetPodcast = RequestState.initial,
    this.errorMessage = '',
    this.errorMessageGetPodcast = '',
    this.published = const [],
    this.podcastModel,
    this.nullPodcastModel = false,
  });

  HomeTalkerState copyWith({
    RequestState? requestStateAction,
    RequestState? requestStateGetPodcast,
    String? errorMessage,
    String? errorMessageGetPodcast,
    List<PodcastEpisodePublishModel>? published,
    PodcastModel? Function()? podcastModel, // Changed to allow null
    bool? nullPodcastModel,
  }) {
    return HomeTalkerState(
      requestStateAction:
      requestStateAction ?? this.requestStateAction,
      requestStateGetPodcast:
      requestStateGetPodcast ?? this.requestStateGetPodcast,
      errorMessage: errorMessage ?? this.errorMessage,
      errorMessageGetPodcast:
      errorMessageGetPodcast ?? this.errorMessageGetPodcast,
      published: published ?? this.published,
      podcastModel: podcastModel != null ? podcastModel() : this.podcastModel,
      nullPodcastModel:
      nullPodcastModel ?? this.nullPodcastModel,
    );
  }

  @override
  List<Object?> get props => [
    requestStateAction,
    requestStateGetPodcast,
    errorMessage,
    errorMessageGetPodcast,
    published,
    podcastModel,
    nullPodcastModel,
  ];
}