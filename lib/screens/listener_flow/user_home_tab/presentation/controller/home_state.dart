import 'package:equatable/equatable.dart';
import 'package:liste/core/utils/bloc_enum.dart';
import 'package:liste/screens/listener_flow/user_fav_tab/data/models/fav_model.dart';
import 'package:liste/screens/listener_flow/user_home_tab/data/models/popular_content_model.dart';

import '../../data/models/search_responce.dart';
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
  });

  HomeState copyWith({
    PopularContentModel? popularContentModel,
    List<PodcastSeriesModel>? searchResult,
    RequestState? popularRequestState,
    RequestState? favRequestState,
    RequestState? lastListenState,
    RequestState? searchRequestState,
    String? error,
    LastListenEntity? lastListen,
    bool? hasReachedMax,
    int? currentPage,
  }) {
    return HomeState(
      popularContentModel: popularContentModel ?? this.popularContentModel,
      searchResult: searchResult ?? this.searchResult,
      popularRequestState: popularRequestState ?? this.popularRequestState,
      favRequestState: favRequestState ?? this.favRequestState,
      lastListenState: lastListenState ?? this.lastListenState,
      searchRequestState: searchRequestState ?? this.searchRequestState,
      error: error ?? this.error,
      lastListenEntity: lastListen ?? this.lastListenEntity,
      hasReachedMax: hasReachedMax ?? this.hasReachedMax,
      currentPage: currentPage ?? this.currentPage,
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
  ];
}
