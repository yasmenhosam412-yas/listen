import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:liste/core/utils/app_colors.dart';
import 'package:liste/core/utils/app_texts.dart';
import 'package:liste/core/widgets/custom_text_field.dart';
import 'package:liste/screens/listener_flow/user_fav_tab/presentation/controller/fav_bloc.dart';
import 'package:liste/screens/listener_flow/user_fav_tab/presentation/controller/fav_state.dart';
import 'package:liste/screens/listener_flow/user_home_tab/presentation/screens/podcast_item.dart';
import 'package:liste/screens/listener_flow/widgets/listener_joy_banner.dart';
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

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: AppBar(
        elevation: 0,
        surfaceTintColor: Colors.transparent,
        backgroundColor: theme.appBarTheme.backgroundColor,
        leading: IconButton(
          icon: Icon(
            Icons.arrow_back_ios_new,
            color: isDark ? Colors.white : Colors.black,
            size: 20,
          ),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          AppTexts.searchPodcasts,
          style: theme.appBarTheme.titleTextStyle?.copyWith(fontSize: 18),
        ),
        centerTitle: true,
      ),
      body: Column(
        children: [
          const ListenerJoyBanner(padding: EdgeInsets.fromLTRB(16, 8, 16, 0)),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
            child: Hero(
              tag: 'search_bar',
              child: Material(
                color: Colors.transparent,
                child: CustomTextField(
                  controller: _controller,
                  hintText: AppTexts.search,
                  onChanged: _onSearchChanged,
                  textInputAction: TextInputAction.search,
                  onSubmitted: (query) {
                    if (query.trim().isNotEmpty) {
                      _onSearchChanged(query);
                    }
                  },
                  prefixIcon: const Icon(
                    Icons.search,
                    color: AppColors.primary2,
                    size: 22,
                  ),
                  suffixIcon: _controller.text.isNotEmpty
                      ? IconButton(
                          icon: const Icon(
                            Icons.cancel_rounded,
                            color: Colors.grey,
                            size: 20,
                          ),
                          onPressed: _clearSearch,
                        )
                      : null,
                ),
              ),
            ),
          ),
          Expanded(
            child: BlocConsumer<HomeBloc, HomeState>(
              listener: (context, state) {
                if (state.searchRequestState == RequestState.loaded) {
                  _isFetchingMore = false;
                  final currentQuery = _controller.text.trim();
                  if (_currentPage == 1 && currentQuery.isNotEmpty) {
                    _saveRecentSearch(currentQuery);
                    _cacheQueryResults(currentQuery, state.searchResult ?? const []);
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
                    ...state.searchHistory.where((e) => !_localRecentSearches.contains(e)),
                  ];
                  if (history.isNotEmpty) {
                    return _buildSearchHistory(context, history);
                  }
                  return _buildEmptyState(
                    context,
                    icon: Icons.search_rounded,
                    message: AppTexts.startTypingSearch,
                  );
                }

                final normalizedCurrent = _controller.text.trim().toLowerCase();
                final hasCachedForQuery =
                    _activeCachedQuery == normalizedCurrent &&
                    (_activeCachedResults?.isNotEmpty ?? false);
                final results = (state.searchResult == null || state.searchResult!.isEmpty) &&
                        hasCachedForQuery
                    ? _activeCachedResults!
                    : (state.searchResult ?? []);
                final isLoading =
                    state.searchRequestState == RequestState.loading &&
                    _currentPage == 1;

                if (state.searchRequestState == RequestState.error &&
                    _currentPage == 1) {
                  return _buildEmptyState(
                    context,
                    icon: Icons.error_outline,
                    message: state.error ?? AppTexts.unexpectedError,
                  );
                }

                if (!isLoading &&
                    results.isEmpty &&
                    state.searchRequestState == RequestState.loaded) {
                  return _buildEmptyState(
                    context,
                    icon: Icons.search_off_rounded,
                    message: AppTexts.noPodcastsFound,
                  );
                }

                return BlocBuilder<FavBloc, FavState>(
                  builder: (context, favState) {
                    return Skeletonizer(
                      enabled: isLoading,
                      child: GridView.builder(
                        controller: _scrollController,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 8,
                        ),
                        itemCount: isLoading
                            ? 6
                            : results.length + (_isFetchingMore ? 1 : 0),
                        physics: const BouncingScrollPhysics(),
                        gridDelegate:
                            const SliverGridDelegateWithFixedCrossAxisCount(
                              crossAxisCount: 2,
                              crossAxisSpacing: 16,
                              mainAxisSpacing: 16,
                              childAspectRatio: 0.72,
                            ),
                        itemBuilder: (context, index) {
                          if (!isLoading && index == results.length) {
                            return const Center(
                              child: Padding(
                                padding: EdgeInsets.all(16.0),
                                child: CircularProgressIndicator(
                                  color: AppColors.primary2,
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
                            onSelected: (episode, queue) => _onPodcastSelected(
                              episode,
                              queue,
                            ),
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
    );
  }

  Widget _buildSearchHistory(BuildContext context, List<String> history) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                AppTexts.recentSearches,
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 16,
                  color: isDark ? Colors.white : Colors.black,
                ),
              ),
              TextButton(
                onPressed: () async {
                  await _persistRecentSearches([]);
                  if (!context.mounted) return;
                  context.read<HomeBloc>().add(ClearSearchHistoryEvent());
                },
                child: Text(
                  AppTexts.clearAll,
                  style: const TextStyle(color: AppColors.primary2),
                ),
              ),
            ],
          ),
        ),
        Expanded(
          child: ListView.separated(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            itemCount: history.length,
            separatorBuilder: (context, index) => Divider(
              height: 1,
              color: isDark ? Colors.grey.shade800 : Colors.grey.shade200,
            ),
            itemBuilder: (context, index) {
              final query = history[index];
              return ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(
                  Icons.history,
                  color: Colors.grey,
                  size: 20,
                ),
                title: Text(
                  query,
                  style: TextStyle(
                    fontSize: 14,
                    color: isDark ? Colors.white70 : Colors.black87,
                  ),
                ),
                trailing: IconButton(
                  icon: const Icon(Icons.close, size: 18, color: Colors.grey),
                  onPressed: () async {
                    final next = List<String>.from(_localRecentSearches)
                      ..remove(query);
                    await _persistRecentSearches(next);
                    if (!context.mounted) return;
                    context.read<HomeBloc>().add(RemoveSearchQueryEvent(query));
                  },
                ),
                onTap: () => _onHistoryItemTap(query),
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _buildEmptyState(
    BuildContext context, {
    required IconData icon,
    required String message,
  }) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Center(
      child: FadeIn(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: AppColors.primary2.withValues(alpha: 0.05),
                shape: BoxShape.circle,
              ),
              child: Icon(
                icon,
                size: 64,
                color: AppColors.primary2.withValues(alpha: 0.3),
              ),
            ),
            const SizedBox(height: 24),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 48),
              child: Text(
                message,
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: isDark ? Colors.white70 : Colors.grey.shade600,
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  letterSpacing: 0.2,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class FadeIn extends StatefulWidget {
  final Widget child;

  const FadeIn({super.key, required this.child});

  @override
  State<FadeIn> createState() => _FadeInState();
}

class _FadeInState extends State<FadeIn> with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _animation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 600),
    );
    _animation = CurvedAnimation(parent: _controller, curve: Curves.easeIn);
    _controller.forward();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FadeTransition(opacity: _animation, child: widget.child);
  }
}
