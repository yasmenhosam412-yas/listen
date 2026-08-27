import 'package:equatable/equatable.dart';
import 'package:liste/core/utils/enums.dart';
import 'package:liste/screens/listener_flow/user_home_tab/data/models/popular_content_model.dart';

abstract class HomeEvent extends Equatable {
  const HomeEvent();

  @override
  List<Object?> get props => [];
}

class GetProfileCategoriesEvent extends HomeEvent {
  final String uid;
  final List<String> seed;

  const GetProfileCategoriesEvent({
    required this.uid,
    this.seed = const [],
  });

  @override
  List<Object?> get props => [uid, seed];
}

class GetPodcastPopular extends HomeEvent {
  final List<Genre> category;
  final String lang;
  final int? page;
  final int? limit;

  const GetPodcastPopular({
    required this.category,
    required this.lang,
    this.page = 1,
    this.limit = 20,
  });
}

class SaveLastListenEvent extends HomeEvent {
  final EpisodeModel episodeModel;
  final String uid;
  final Duration progress;
  final Duration? duration;

  const SaveLastListenEvent({
    required this.episodeModel,
    required this.uid,
    required this.progress,
    this.duration,
  });

  @override
  List<Object?> get props => [
    uid,
    episodeModel.uuid,
    progress.inSeconds,
    duration?.inSeconds,
  ];
}

class GetLastListenEvent extends HomeEvent {
  final String uid;

  const GetLastListenEvent({required this.uid});
}

class RemoveLastListenEvent extends HomeEvent {
  final String uid;
  final String episodeUuid;

  const RemoveLastListenEvent({
    required this.uid,
    required this.episodeUuid,
  });

  @override
  List<Object?> get props => [uid, episodeUuid];
}

class ClearLastListenEvent extends HomeEvent {
  final String uid;

  const ClearLastListenEvent({required this.uid});

  @override
  List<Object?> get props => [uid];
}

class GetPodcastSearchEvent extends HomeEvent {
  final String query;
  final String lang;
  final int page;
  final int limit;
  final bool saveToHistory;

  const GetPodcastSearchEvent(this.query, this.lang, this.page, this.limit, {this.saveToHistory = true});

  @override
  List<Object?> get props => [query, lang, page, limit, saveToHistory];
}

class LoadCategoriesAndPopularEvent extends HomeEvent {
  final String uid;
  final String lang;
  final int page;
  final int limit;

  const LoadCategoriesAndPopularEvent({
    required this.uid,
    required this.lang,
    this.page = 1,
    this.limit = 10,
  });
}

class ClearSearchEvent extends HomeEvent {}

class GetPodcastEpisodesEvent extends HomeEvent {
  final String uuid;
  final int page;
  final int limit;
  final bool forceRefresh;

  const GetPodcastEpisodesEvent({
    required this.uuid,
    this.page = 1,
    this.limit = 25,
    this.forceRefresh = false,
  });

  @override
  List<Object?> get props => [uuid, page, limit, forceRefresh];
}

class SeedPodcastEpisodesEvent extends HomeEvent {
  final List<String> keys;
  final List<EpisodeModel> episodes;
  final int page;
  final bool reachedMax;

  const SeedPodcastEpisodesEvent({
    required this.keys,
    required this.episodes,
    this.page = 1,
    this.reachedMax = false,
  });

  @override
  List<Object?> get props => [keys, episodes, page, reachedMax];
}

class GetPodcastEpisodeEvent extends HomeEvent {
  final String uuid;

  const GetPodcastEpisodeEvent({required this.uuid});

  @override
  List<Object?> get props => [uuid];
}

class GetPodcastDeepEvent extends HomeEvent {
  final String uuid;
  final String type;
  final String channelId;

  const GetPodcastDeepEvent({
    required this.uuid,
    required this.type,
    required this.channelId,
  });

  @override
  List<Object?> get props => [uuid,type,channelId];
}

class GetSearchHistoryEvent extends HomeEvent {}

class ClearSearchHistoryEvent extends HomeEvent {}

class RemoveSearchQueryEvent extends HomeEvent {
  final String query;
  const RemoveSearchQueryEvent(this.query);

  @override
  List<Object?> get props => [query];
}

class ResetHomeEvent extends HomeEvent {}
