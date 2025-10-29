part of 'music_bloc.dart';

class MusicEvent extends Equatable {
  const MusicEvent();

  @override
  List<Object?> get props => [];
}

class SaveUserProgressesEvent extends MusicEvent {
  final UserProgressModel userProgressModel;

  const SaveUserProgressesEvent({required this.userProgressModel});
}

class GetUserProgressesEvent extends MusicEvent {
  const GetUserProgressesEvent();
}

class DeleteUserProgressEvent extends MusicEvent {
  final String uuid;
  const DeleteUserProgressEvent(this.uuid);
}

class PlayEpisodeEvent extends MusicEvent {
  final EpisodeModel currentEpisode;
  final List<EpisodeModel> allEpisodes;

  const PlayEpisodeEvent({
    required this.currentEpisode,
    required this.allEpisodes,
  });

  @override
  List<Object?> get props => [currentEpisode, allEpisodes];
}

class LoadPreviousEpisodesEvent extends MusicEvent {}
