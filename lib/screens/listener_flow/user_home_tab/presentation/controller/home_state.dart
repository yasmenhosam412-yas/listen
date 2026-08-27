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
  final List<LastListenEntity> lastListens;
  final bool hasReachedMax;
  final int currentPage;
  final RequestState lastListenState;

  final Map<String, List<EpisodeModel>> podcastEpisodes;
  final Map<String, int> podcastEpisodesPage;
  final Map<String, bool> podcastEpisodesHasReachedMax;
  final RequestState podcastEpisodesRequestState;

  final String? currentTranscript;
  final RequestState transcriptRequestState;
  final EpisodeModel? deepEpisode;
  final RequestState deepState;

  final List<String> searchHistory;
  final List<String> favedCategories;
  final RequestState categoriesRequestState;

  const HomeState({
    this.popularContentModel,
    this.searchResult,
    this.popularRequestState = RequestState.loading,
    this.favRequestState = RequestState.loading,
    this.lastListenState = RequestState.loading,
    this.searchRequestState = RequestState.idle,
    this.error,
    this.lastListenEntity,
    this.lastListens = const [],
    this.hasReachedMax = false,
    this.currentPage = 1,
    this.podcastEpisodes = const {},
    this.podcastEpisodesPage = const {},
    this.podcastEpisodesHasReachedMax = const {},
    this.podcastEpisodesRequestState = RequestState.idle,
    this.currentTranscript,
    this.transcriptRequestState = RequestState.idle,
    this.deepEpisode,
    this.deepState = RequestState.loading,
    this.searchHistory = const [],
    this.favedCategories = const [],
    this.categoriesRequestState = RequestState.idle,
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
    bool resetLastListenEntity = false,
    List<LastListenEntity>? lastListens,
    bool? hasReachedMax,
    int? currentPage,
    Map<String, List<EpisodeModel>>? podcastEpisodes,
    Map<String, int>? podcastEpisodesPage,
    Map<String, bool>? podcastEpisodesHasReachedMax,
    RequestState? podcastEpisodesRequestState,
    String? currentTranscript,
    RequestState? transcriptRequestState,
    EpisodeModel? deepEpisode,
    RequestState? deepState,
    List<String>? searchHistory,
    List<String>? favedCategories,
    RequestState? categoriesRequestState,
  }) {
    return HomeState(
      popularContentModel: popularContentModel ?? this.popularContentModel,
      searchResult: searchResult ?? this.searchResult,
      popularRequestState: popularRequestState ?? this.popularRequestState,
      favRequestState: favRequestState ?? this.favRequestState,
      lastListenState: lastListenState ?? this.lastListenState,
      searchRequestState: searchRequestState ?? this.searchRequestState,
      error: error ?? this.error,
      lastListenEntity: resetLastListenEntity
          ? lastListenEntity
          : lastListenEntity ?? this.lastListenEntity,
      lastListens: lastListens ?? this.lastListens,
      hasReachedMax: hasReachedMax ?? this.hasReachedMax,
      currentPage: currentPage ?? this.currentPage,
      podcastEpisodes: podcastEpisodes ?? this.podcastEpisodes,
      podcastEpisodesPage: podcastEpisodesPage ?? this.podcastEpisodesPage,
      podcastEpisodesHasReachedMax:
          podcastEpisodesHasReachedMax ?? this.podcastEpisodesHasReachedMax,
      podcastEpisodesRequestState:
          podcastEpisodesRequestState ?? this.podcastEpisodesRequestState,
      currentTranscript: currentTranscript ?? this.currentTranscript,
      transcriptRequestState:
          transcriptRequestState ?? this.transcriptRequestState,
      deepEpisode: deepEpisode ?? this.deepEpisode,
      deepState: deepState ?? this.deepState,
      searchHistory: searchHistory ?? this.searchHistory,
      favedCategories: favedCategories ?? this.favedCategories,
      categoriesRequestState:
          categoriesRequestState ?? this.categoriesRequestState,
    );
  }

  @override
  List<Object?> get props => [
    popularContentModel,
    searchResult,
    popularRequestState,
    favRequestState,
    searchRequestState,
    error,
    lastListenEntity,
    lastListens,
    hasReachedMax,
    currentPage,
    lastListenState,
    podcastEpisodes,
    podcastEpisodesPage,
    podcastEpisodesHasReachedMax,
    podcastEpisodesRequestState,
    currentTranscript,
    transcriptRequestState,
    deepEpisode,
    deepState,
    searchHistory,
    favedCategories,
    categoriesRequestState,
  ];
}
