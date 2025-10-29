part of 'music_bloc.dart';

class MusicState extends Equatable {
  final RequestState requestState;
  final List<UserProgressModel> userProgressModel;
  final String errorMessage;

  // Current playing episode and history
  final EpisodeModel? currentEpisode;
  final List<EpisodeModel> previousEpisodes;

  const MusicState({
    this.requestState = RequestState.loading,
    this.userProgressModel = const [],
    this.errorMessage = '',
    this.currentEpisode,
    this.previousEpisodes = const [],
  });

  MusicState copyWith({
    RequestState? requestState,
    List<UserProgressModel>? userProgressModel,
    String? errorMessage,
    EpisodeModel? currentEpisode,
    List<EpisodeModel>? previousEpisodes,
  }) {
    return MusicState(
      requestState: requestState ?? this.requestState,
      userProgressModel: userProgressModel ?? this.userProgressModel,
      errorMessage: errorMessage ?? this.errorMessage,
      currentEpisode: currentEpisode ?? this.currentEpisode,
      previousEpisodes: previousEpisodes ?? this.previousEpisodes,
    );
  }

  @override
  List<Object?> get props => [
    requestState,
    userProgressModel,
    errorMessage,
    currentEpisode,
    previousEpisodes,
  ];
}
