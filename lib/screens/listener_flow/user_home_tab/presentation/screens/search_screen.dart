import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:liste/core/utils/app_colors.dart';
import 'package:liste/core/utils/app_texts.dart';
import 'package:liste/screens/listener_flow/user_fav_tab/presentation/controller/fav_bloc.dart';
import 'package:liste/screens/listener_flow/user_fav_tab/presentation/controller/fav_state.dart';
import 'package:liste/core/utils/enums.dart';
import 'package:liste/screens/listener_flow/user_home_tab/presentation/screens/category_browse_screen.dart';
import 'package:liste/screens/listener_flow/user_home_tab/presentation/screens/podcast_item.dart';
import 'package:liste/screens/listener_flow/user_home_tab/presentation/screens/widgets/home_page_theme.dart';
import 'package:liste/screens/listener_flow/user_home_tab/presentation/screens/widgets/search_bar_field.dart';
import 'package:liste/screens/listener_flow/user_home_tab/presentation/screens/widgets/search_category_suggestions.dart';
import 'package:liste/screens/listener_flow/user_home_tab/presentation/screens/widgets/search_empty_state.dart';
import 'package:liste/screens/listener_flow/user_home_tab/presentation/screens/widgets/search_header.dart';
import 'package:liste/screens/listener_flow/user_home_tab/presentation/screens/widgets/search_history_section.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:skeletonizer/skeletonizer.dart';
import '../../../../../core/utils/bloc_enum.dart';
import '../../data/models/popular_content_model.dart';
import '../controller/home_bloc.dart';
import '../controller/home_event.dart';
import '../controller/home_state.dart';

class SearchScreen extends StatefulWidget {
  final Function(EpisodeModel, Duration, List<EpisodeModel>) onSelectNew;
  final String lang;
  final String? initialQuery;

  const SearchScreen({
    super.key,
    required this.onSelectNew,
    required this.lang,
    this.initialQuery,
  });

  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  final TextEditingController _controller = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  Timer? _debounce;
  List<String> _localRecentSearches = [];
  Map<String, List<PodcastSeriesModel>> _cachedSearchResults = {};
  List<PodcastSeriesModel>? _activeCachedResults;
  String? _activeCachedQuery;

  static const int _pageSize = 20;
  static const String _recentSearchesKey = 'search_recent_local_v1';
  static const String _searchResultsCacheKey = 'search_results_cache_v1';
  static const int _maxRecentSearches = 12;
  static const int _maxCachedQueries = 20;

  int _currentPage = 1;
  bool _isFetchingMore = false;
  bool _hasMore = true;
  String _lastQuery = '';

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
    context.read<HomeBloc>().add(GetSearchHistoryEvent());
    _loadLocalSearchData();
    _applyInitialQuery();
  }

  void _applyInitialQuery() {
    final query = widget.initialQuery?.trim();
    if (query == null || query.isEmpty) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _searchImmediately(query);
    });
  }

  void _searchImmediately(String query) {
    final trimmed = query.trim();
    if (trimmed.isEmpty) return;

    _debounce?.cancel();
    _lastQuery = trimmed;
    _currentPage = 1;
    _hasMore = true;
    _controller.text = trimmed;

    final normalized = trimmed.toLowerCase();
    _activeCachedQuery = normalized;
    _activeCachedResults = _cachedSearchResults[normalized];

    context.read<HomeBloc>().add(
      GetPodcastSearchEvent(trimmed, widget.lang, _currentPage, _pageSize),
    );
    setState(() {});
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

    _debounce = Timer(const Duration(milliseconds: 500), () {
      final trimmed = query.trim();

      if (trimmed == _lastQuery) return;

      _lastQuery = trimmed;
      _currentPage = 1;
      _hasMore = true;

      if (trimmed.isEmpty) {
        _activeCachedResults = null;
        _activeCachedQuery = null;
        context.read<HomeBloc>().add(ClearSearchEvent());
        return;
      }

      final cached = _cachedSearchResults[trimmed.toLowerCase()];
      setState(() {
        _activeCachedQuery = trimmed.toLowerCase();
        _activeCachedResults = cached;
      });

      context.read<HomeBloc>().add(
        GetPodcastSearchEvent(trimmed, widget.lang, _currentPage, _pageSize),
      );
    });
    setState(() {});
  }

  void _onHistoryItemTap(String query) {
    _controller.text = query;
    _lastQuery = '';
    _currentPage = 1;
    _hasMore = true;
    _saveRecentSearch(query);
    final normalized = query.trim().toLowerCase();
    _activeCachedQuery = normalized;
    _activeCachedResults = _cachedSearchResults[normalized];
    context.read<HomeBloc>().add(
      GetPodcastSearchEvent(query, widget.lang, _currentPage, _pageSize),
    );
    setState(() {});
  }

  void _clearSearch() {
    _controller.clear();
    _lastQuery = '';
    _currentPage = 1;
    _hasMore = true;
    _activeCachedQuery = null;
    _activeCachedResults = null;
    context.read<HomeBloc>().add(ClearSearchEvent());
    setState(() {});
  }

  void _onScroll() {
    if (!_scrollController.hasClients ||
        _controller.text.isEmpty ||
        !_hasMore ||
        _isFetchingMore) {
      return;
    }

    if (_scrollController.position.pixels >=
        _scrollController.position.maxScrollExtent * 0.8) {
      final state = context.read<HomeBloc>().state;
      if (state.searchRequestState != RequestState.loading) {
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
  }

  void _onPodcastSelected(EpisodeModel episode, List<EpisodeModel> episodes) {
    final queueSource = episodes.any((e) => e.uuid == episode.uuid)
        ? episodes
        : <EpisodeModel>[episode, ...episodes];
    widget.onSelectNew(episode, Duration.zero, queueSource);
    Navigator.pop(context);
  }

  void _openCategoryBrowse(ListeningCategory category) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => CategoryBrowseScreen(
          initialCategory: category,
          lang: widget.lang,
          onSelectNew: widget.onSelectNew,
        ),
      ),
    );
  }

  Future<void> _loadLocalSearchData() async {
    final prefs = await SharedPreferences.getInstance();
    final recents = prefs.getStringList(_recentSearchesKey) ?? const <String>[];
    final cacheString = prefs.getString(_searchResultsCacheKey);
    final parsedCache = <String, List<PodcastSeriesModel>>{};

    if (cacheString != null && cacheString.isNotEmpty) {
      try {
        final decoded = jsonDecode(cacheString) as Map<String, dynamic>;
        decoded.forEach((query, rawList) {
          final entries = (rawList as List<dynamic>)
              .map((e) => PodcastSeriesModel.fromJson(Map<String, dynamic>.from(e)))
              .toList();
          parsedCache[query] = entries;
        });
      } catch (_) {}
    }

    if (!mounted) return;
    setState(() {
      _localRecentSearches = recents;
      _cachedSearchResults = parsedCache;
    });
  }

  Future<void> _persistRecentSearches(List<String> next) async {
    final prefs = await SharedPreferences.getInstance();
    if (next.isEmpty) {
      await prefs.remove(_recentSearchesKey);
    } else {
      await prefs.setStringList(_recentSearchesKey, next);
    }
    if (!mounted) return;
    setState(() => _localRecentSearches = next);
  }

  Future<void> _saveRecentSearch(String query) async {
    final trimmed = query.trim();
    if (trimmed.isEmpty) return;
    final next = [..._localRecentSearches];
    next.remove(trimmed);
    next.insert(0, trimmed);
    if (next.length > _maxRecentSearches) {
      next.removeRange(_maxRecentSearches, next.length);
    }
    await _persistRecentSearches(next);
  }

  Future<void> _cacheQueryResults(String query, List<PodcastSeriesModel> results) async {
    final normalized = query.trim().toLowerCase();
    if (normalized.isEmpty || results.isEmpty) return;
    final updated = Map<String, List<PodcastSeriesModel>>.from(_cachedSearchResults);
    updated.remove(normalized);
    updated[normalized] = results;
    if (updated.length > _maxCachedQueries) {
      final oldestKey = updated.keys.first;
      updated.remove(oldestKey);
    }
    final serializable = <String, dynamic>{
      for (final e in updated.entries) e.key: e.value.map((p) => p.toJson()).toList(),
    };
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_searchResultsCacheKey, jsonEncode(serializable));
    if (!mounted) return;
    setState(() {
      _cachedSearchResults = updated;
      _activeCachedQuery = normalized;
      _activeCachedResults = updated[normalized];
    });
  }

  Future<void> _clearAllHistory() async {
    await _persistRecentSearches([]);
    if (!mounted) return;
    context.read<HomeBloc>().add(ClearSearchHistoryEvent());
  }

  Future<void> _removeHistoryItem(String query) async {
    final next = List<String>.from(_localRecentSearches)..remove(query);
    await _persistRecentSearches(next);
    if (!mounted) return;
    context.read<HomeBloc>().add(RemoveSearchQueryEvent(query));
  }

  String? _headerSubtitle(HomeState state, List<PodcastSeriesModel> results) {
    final query = _controller.text.trim();
    if (query.isEmpty) return null;
    if (state.searchRequestState == RequestState.loading && _currentPage == 1) {
      return AppTexts.search;
    }
    if (results.isNotEmpty) {
      return '${results.length} ${AppTexts.podcasts.toLowerCase()}';
    }
    return '"$query"';
  }

  @override
  Widget build(BuildContext context) {
    return Theme(
      data: HomePageTheme.pageTheme(context),
      child: Scaffold(
        backgroundColor: HomePageTheme.canvas,
        body: SafeArea(
          bottom: false,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              BlocBuilder<HomeBloc, HomeState>(
                builder: (context, state) {
                  final hasQuery = _controller.text.trim().isNotEmpty;
                  final results = hasQuery
                      ? _resolveResults(state)
                      : const <PodcastSeriesModel>[];
                  return SearchHeader(
                    subtitle: _headerSubtitle(state, results),
                    onBack: () => Navigator.pop(context),
                  );
                },
              ),
              SearchBarField(
                controller: _controller,
                hasText: _controller.text.isNotEmpty,
                onChanged: _onSearchChanged,
                onClear: _clearSearch,
                onSubmitted: (query) {
                  if (query.trim().isNotEmpty) {
                    _onSearchChanged(query);
                  }
                },
              ),
              Expanded(
                child: BlocConsumer<HomeBloc, HomeState>(
                  listener: (context, state) {
                    if (state.searchRequestState == RequestState.loaded) {
                      _isFetchingMore = false;
                      final currentQuery = _controller.text.trim();
                      if (_currentPage == 1 && currentQuery.isNotEmpty) {
                        _saveRecentSearch(currentQuery);
                        _cacheQueryResults(
                          currentQuery,
                          state.searchResult ?? const [],
                        );
                      }
                      if ((state.searchResult?.length ?? 0) <
                          (_currentPage * _pageSize)) {
                        _hasMore = false;
                      }
                    }
                    if (state.searchRequestState == RequestState.error) {
                      _isFetchingMore = false;
                    }
                  },
                  builder: (context, state) {
                    if (_controller.text.isEmpty) {
                      final history = <String>[
                        ..._localRecentSearches,
                        ...state.searchHistory
                            .where((e) => !_localRecentSearches.contains(e)),
                      ];
                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          const SizedBox(height: 4),
                          SearchCategorySuggestions(
                            onCategoryTap: _openCategoryBrowse,
                          ),
                          const SizedBox(height: 12),
                          Expanded(
                            child: history.isNotEmpty
                                ? SearchHistorySection(
                                    history: history,
                                    onItemTap: _onHistoryItemTap,
                                    onItemRemove: _removeHistoryItem,
                                    onClearAll: _clearAllHistory,
                                  )
                                : SearchEmptyState(
                                    icon: Icons.search_rounded,
                                    message: AppTexts.startTypingSearch,
                                  ),
                          ),
                        ],
                      );
                    }

                    final results = _resolveResults(state);
                    final isLoading =
                        state.searchRequestState == RequestState.loading &&
                        _currentPage == 1;

                    if (state.searchRequestState == RequestState.error &&
                        _currentPage == 1) {
                      return SearchEmptyState(
                        icon: Icons.error_outline_rounded,
                        message: state.error ?? AppTexts.unexpectedError,
                      );
                    }

                    if (!isLoading &&
                        results.isEmpty &&
                        state.searchRequestState == RequestState.loaded) {
                      return SearchEmptyState(
                        icon: Icons.search_off_rounded,
                        message: AppTexts.noPodcastsFound,
                        subtitle: AppTexts.tryAdjustingSearch,
                      );
                    }

                    return BlocBuilder<FavBloc, FavState>(
                      builder: (context, favState) {
                        return Skeletonizer(
                          enabled: isLoading,
                          child: GridView.builder(
                            controller: _scrollController,
                            padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
                            itemCount: isLoading
                                ? 6
                                : results.length + (_isFetchingMore ? 1 : 0),
                            physics: const BouncingScrollPhysics(),
                            gridDelegate:
                                const SliverGridDelegateWithFixedCrossAxisCount(
                                  crossAxisCount: 2,
                                  crossAxisSpacing: 12,
                                  mainAxisSpacing: 12,
                                  childAspectRatio: 0.72,
                                ),
                            itemBuilder: (context, index) {
                              if (!isLoading && index == results.length) {
                                return const Center(
                                  child: Padding(
                                    padding: EdgeInsets.all(16),
                                    child: CircularProgressIndicator(
                                      color: AppColors.primary2,
                                      strokeWidth: 2.5,
                                    ),
                                  ),
                                );
                              }

                              final podcastSeries = isLoading
                                  ? PodcastSeriesModel(
                                      uuid: '',
                                      name: AppTexts.loadingPodcastName,
                                      description: '',
                                      popularityRank: AppTexts.loadingPodcastRank,
                                      imageUrl: '',
                                      episodes: [],
                                      genres: [],
                                    )
                                  : results[index];

                              final firstEpisode =
                                  (podcastSeries.episodes.isNotEmpty)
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
                                onSelected: (episode, queue) =>
                                    _onPodcastSelected(episode, queue),
                                podcastSelected: null,
                                favUUIDS: favState.favListUUIDS,
                                podcastSeriesModel: podcastSeries,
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
        ),
      ),
    );
  }

  List<PodcastSeriesModel> _resolveResults(HomeState state) {
    final normalizedCurrent = _controller.text.trim().toLowerCase();
    final hasCachedForQuery =
        _activeCachedQuery == normalizedCurrent &&
        (_activeCachedResults?.isNotEmpty ?? false);
    if ((state.searchResult == null || state.searchResult!.isEmpty) &&
        hasCachedForQuery) {
      return _activeCachedResults!;
    }
    return state.searchResult ?? [];
  }
}
