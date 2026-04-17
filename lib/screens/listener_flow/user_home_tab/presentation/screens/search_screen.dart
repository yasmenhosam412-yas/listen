import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:liste/core/utils/app_colors.dart';
import 'package:liste/core/utils/app_texts.dart';
import 'package:liste/core/widgets/custom_text_field.dart';
import 'package:liste/screens/listener_flow/user_fav_tab/presentation/controller/fav_bloc.dart';
import 'package:liste/screens/listener_flow/user_fav_tab/presentation/controller/fav_state.dart';
import 'package:liste/screens/listener_flow/user_home_tab/presentation/screens/podcast_item.dart';
import '../../../../../core/utils/bloc_enum.dart';
import '../../data/models/popular_content_model.dart';
import '../controller/home_bloc.dart';
import '../controller/home_event.dart';
import '../controller/home_state.dart';

class SearchScreen extends StatefulWidget {
  final Function(EpisodeModel, Duration, List<EpisodeModel>) onSelectNew;
  final String lang;

  const SearchScreen({
    super.key,
    required this.onSelectNew,
    required this.lang,
  });

  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  final TextEditingController _controller = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  Timer? _debounce;

  static const int _pageSize = 50;

  int _currentPage = 1;
  bool _isFetchingMore = false;
  bool _hasMore = true;
  String _lastQuery = '';

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
  }

  @override
  void dispose() {
    _controller.dispose();
    _debounce?.cancel();
    _scrollController.dispose();
    super.dispose();
  }

  void _onSearchChanged(String query) {
    if (_debounce?.isActive ?? false) _debounce!.cancel();

    _debounce = Timer(const Duration(milliseconds: 400), () {
      final trimmed = query.trim();

      if (trimmed == _lastQuery) return;

      _lastQuery = trimmed;
      _currentPage = 1;
      _hasMore = true;

      if (trimmed.isEmpty) {
        context.read<HomeBloc>().add(ClearSearchEvent());
        return;
      }

      context.read<HomeBloc>().add(
        GetPodcastSearchEvent(trimmed, widget.lang, _currentPage, _pageSize),
      );
    });
  }

  void _clearSearch() {
    _controller.clear();
    _lastQuery = '';
    _currentPage = 1;
    _hasMore = true;

    context.read<HomeBloc>().add(ClearSearchEvent());
  }

  void _onScroll() {
    if (!_scrollController.hasClients ||
        _controller.text.isEmpty ||
        !_hasMore ||
        _isFetchingMore) {
      return;
    }

    final threshold = _scrollController.position.maxScrollExtent - 150;

    if (_scrollController.position.pixels >= threshold) {
      _isFetchingMore = true;
      _currentPage++;

      context.read<HomeBloc>().add(
        GetPodcastSearchEvent(
          _controller.text.trim(),
          widget.lang,
          _currentPage,
          _pageSize,
        ),
      );
    }
  }

  void _onPodcastSelected(EpisodeModel episode, List<EpisodeModel> episodes) {
    widget.onSelectNew(episode, Duration.zero, episodes);
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        surfaceTintColor: Colors.white,
        title: Text(AppTexts.searchPodcasts),
        backgroundColor: Colors.white,
        actions: [
          if (_controller.text.isNotEmpty)
            IconButton(icon: const Icon(Icons.clear), onPressed: _clearSearch),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(12),
            child: CustomTextField(
              controller: _controller,
              hintText: AppTexts.search,
              onChanged: _onSearchChanged,
            ),
          ),
          Expanded(
            child: BlocConsumer<HomeBloc, HomeState>(
              listener: (context, state) {
                if (state.searchRequestState == RequestState.loaded) {
                  _isFetchingMore = false;

                  if ((state.searchResult?.length ?? 0) < _pageSize) {
                    _hasMore = false;
                  }
                }

                if (state.searchRequestState == RequestState.error) {
                  _isFetchingMore = false;
                }
              },
              builder: (context, state) {
                if (_controller.text.isEmpty) {
                  return Center(child: Text(AppTexts.startTypingSearch));
                }

                if (state.searchRequestState == RequestState.loading &&
                    _currentPage == 1) {
                  return const Center(
                    child: CircularProgressIndicator(color: AppColors.primary2),
                  );
                }

                if (state.searchRequestState == RequestState.error) {
                  return Center(
                    child: Text(state.error ?? AppTexts.unexpectedError),
                  );
                }

                final results = state.searchResult ?? [];

                final resultsWithEpisodes = results
                    .where((p) => p.episodes.isNotEmpty || p.uuid.isNotEmpty)
                    .toList();

                if (resultsWithEpisodes.isEmpty) {
                  return Center(child: Text(AppTexts.noPodcastsFound));
                }

                return BlocBuilder<FavBloc, FavState>(
                  builder: (context, favState) {
                    return Padding(
                      padding: const EdgeInsets.all(8),
                      child: GridView.builder(
                        controller: _scrollController,
                        itemCount:
                            resultsWithEpisodes.length +
                            (_isFetchingMore ? 1 : 0),
                        gridDelegate:
                            const SliverGridDelegateWithFixedCrossAxisCount(
                              crossAxisCount: 2,
                              crossAxisSpacing: 8,
                              mainAxisSpacing: 8,
                              childAspectRatio: 0.72,
                            ),
                        itemBuilder: (context, index) {
                          if (index == resultsWithEpisodes.length) {
                            return const Center(
                              child: CircularProgressIndicator(
                                color: AppColors.primary2,
                              ),
                            );
                          }

                          final podcastSeries = resultsWithEpisodes[index];
                          final firstEpisode = podcastSeries.episodes.isNotEmpty
                              ? podcastSeries.episodes.first
                              : EpisodeModel(
                                  uuid: podcastSeries.uuid,
                                  title: podcastSeries.name,
                                  description: podcastSeries.description,
                                  mediaUrl: "",
                                  imageUrl: podcastSeries.imageUrl,
                                );

                          return PodcastGridItem(
                            podcast: firstEpisode,
                            allEpisodes: podcastSeries.episodes,
                            podcastSeriesUuid: podcastSeries.uuid,
                            onSelected: (episode) =>
                                _onPodcastSelected(episode, podcastSeries.episodes),
                            podcastSelected: null,
                            favUUIDS: favState.favListUUIDS, podcastSeriesModel: podcastSeries,
                          );
                        },
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
