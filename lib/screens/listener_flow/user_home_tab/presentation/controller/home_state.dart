import 'package:equatable/equatable.dart';
import 'package:liste/core/utils/bloc_enum.dart';
import 'package:liste/screens/listener_flow/user_home_tab/data/models/popular_content_model.dart';

import '../../domain/entity/last_listen.dart';

class HomeState extends Equatable {
  final PopularContentModel? popularContentModel;
  final List<PodcastSeriesModel>? searchResult;
  final RequestState popularRequestState;
  final RequestState favRequestState;
  final RequestState searchRequestState;
  final String? error;
  final LastListenEntity? lastListenEntity;
  final bool hasReachedMax;
  final int currentPage;
  final RequestState lastListenState;

  // Pagination for episodes within a podcast
  final Map<String, List<EpisodeModel>> podcastEpisodes;
  final Map<String, int> podcastEpisodesPage;
  final Map<String, bool> podcastEpisodesHasReachedMax;
  final RequestState podcastEpisodesRequestState;

  const HomeState({
    this.popularContentModel,
    this.searchResult,
    this.popularRequestState = RequestState.loading,
    this.favRequestState = RequestState.loading,
    this.lastListenState = RequestState.loading,
    this.searchRequestState = RequestState.idle,
    this.error,
    this.lastListenEntity,
    this.hasReachedMax = false,
    this.currentPage = 1,
    this.podcastEpisodes = const {},
    this.podcastEpisodesPage = const {},
    this.podcastEpisodesHasReachedMax = const {},
    this.podcastEpisodesRequestState = RequestState.idle,
  });

  HomeState copyWith({
    PopularContentModel? popularContentModel,
    List<PodcastSeriesModel>? searchResult,
    RequestState? popularRequestState,
    RequestState? favRequestState,
    RequestState? lastListenState,
    RequestState? searchRequestState,
    String? error,
    LastListenEntity? lastListenEntity,
    bool? hasReachedMax,
    int? currentPage,
    Map<String, List<EpisodeModel>>? podcastEpisodes,
    Map<String, int>? podcastEpisodesPage,
    Map<String, bool>? podcastEpisodesHasReachedMax,
    RequestState? podcastEpisodesRequestState,
  }) {
    return HomeState(
      popularContentModel: popularContentModel ?? this.popularContentModel,
      searchResult: searchResult ?? this.searchResult,
      popularRequestState: popularRequestState ?? this.popularRequestState,
      favRequestState: favRequestState ?? this.favRequestState,
      lastListenState: lastListenState ?? this.lastListenState,
      searchRequestState: searchRequestState ?? this.searchRequestState,
      error: error ?? this.error,
      lastListenEntity: lastListenEntity ?? this.lastListenEntity,
      hasReachedMax: hasReachedMax ?? this.hasReachedMax,
      currentPage: currentPage ?? this.currentPage,
      podcastEpisodes: podcastEpisodes ?? this.podcastEpisodes,
      podcastEpisodesPage: podcastEpisodesPage ?? this.podcastEpisodesPage,
      podcastEpisodesHasReachedMax:
          podcastEpisodesHasReachedMax ?? this.podcastEpisodesHasReachedMax,
      podcastEpisodesRequestState:
          podcastEpisodesRequestState ?? this.podcastEpisodesRequestState,
    );
  }

  @override
  List<Object?> get props => [
        popularContentModel,
        searchResult,
        popularRequestState,
        favRequestState,
        error,
        lastListenEntity,
        hasReachedMax,
        currentPage,
        lastListenState,
        podcastEpisodes,
        podcastEpisodesPage,
        podcastEpisodesHasReachedMax,
        podcastEpisodesRequestState,
      ];
}
