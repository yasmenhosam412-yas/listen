part of 'home_talker_bloc.dart';

class HomeTalkerState extends Equatable {
  final RequestState requestState;
  final String errorMessage;
  final List<PodcastEpisodePublishModel> published;

  const HomeTalkerState({
    this.requestState = RequestState.initial,
    this.errorMessage = '',
    this.published = const [],
  });

  HomeTalkerState copyWith({
    RequestState? requestState,
    String? errorMessage,
    List<PodcastEpisodePublishModel>? published,
  }) {
    return HomeTalkerState(
      requestState: requestState ?? this.requestState,
      errorMessage: errorMessage ?? this.errorMessage,
      published: published ?? this.published,
    );
  }

  @override
  List<Object?> get props => [requestState, errorMessage];
}
