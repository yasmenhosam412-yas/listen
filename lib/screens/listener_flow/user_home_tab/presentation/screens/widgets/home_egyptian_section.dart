import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:liste/core/services/service_locator.dart';
import 'package:liste/core/utils/app_colors.dart';
import 'package:liste/core/utils/app_texts.dart';
import 'package:liste/core/utils/enums.dart';
import 'package:liste/screens/listener_flow/published_tab/presentation/widgets/published_cover_card.dart';
import 'package:liste/screens/listener_flow/user_home_tab/data/models/popular_content_model.dart';
import 'package:liste/screens/listener_flow/user_home_tab/domain/usecases/get_podcast_by_category.dart';
import 'package:liste/screens/listener_flow/user_home_tab/presentation/screens/home_page_utils.dart';
import 'package:liste/screens/listener_flow/user_home_tab/presentation/screens/podcast_item.dart';
import 'package:liste/screens/listener_flow/user_home_tab/presentation/screens/widgets/home_section_header.dart';

/// Egyptian podcasts from Taddy `getTopChartsByCountry`, shown in two rows
/// that load the next page as the row is scrolled.
class HomeEgyptianSection extends StatefulWidget {
  const HomeEgyptianSection({
    super.key,
    required this.lang,
    required this.onSelected,
    this.reloadToken = 0,
  });

  final String lang;
  final void Function(EpisodeModel episode, List<EpisodeModel> queue)
      onSelected;
  final int reloadToken;

  @override
  State<HomeEgyptianSection> createState() => _HomeEgyptianSectionState();
}

class _HomeEgyptianSectionState extends State<HomeEgyptianSection> {
  static const int _pageSize = 10;
  static const double _cardWidth = 128;
  static const double _gap = 12;
  static const double _cardHeight = _cardWidth / 0.72;
  static const double _gridHeight = _cardHeight * 2 + _gap;

  late final GetPodcastByCategory _getPodcastByCategory;
  final ScrollController _scrollController = ScrollController();

  List<PodcastSeriesModel> _series = const [];
  final Set<String> _seenIds = {};
  int _page = 1;
  int _requestId = 0;
  bool _loading = true;
  bool _loadingMore = false;
  bool _hasReachedMax = false;

  @override
  void initState() {
    super.initState();
    _getPodcastByCategory = sl<GetPodcastByCategory>();
    _scrollController.addListener(_onScroll);
    _load(reset: true);
  }

  @override
  void didUpdateWidget(HomeEgyptianSection oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.lang != widget.lang ||
        oldWidget.reloadToken != widget.reloadToken) {
      _load(reset: true);
    }
  }

  @override
  void dispose() {
    _scrollController.removeListener(_onScroll);
    _scrollController.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (!_scrollController.hasClients) return;
    if (_loading || _loadingMore || _hasReachedMax) return;
    final position = _scrollController.position;
    if (position.maxScrollExtent <= 0) return;
    if (position.pixels < position.maxScrollExtent - 280) return;
    _load(reset: false);
  }

  Future<void> _load({required bool reset}) async {
    if (!reset) {
      if (_loading || _loadingMore || _hasReachedMax) return;
    }

    final requestId = reset ? ++_requestId : _requestId;
    final page = reset ? 1 : _page + 1;

    if (mounted) {
      setState(() {
        if (reset) {
          _loading = true;
          _loadingMore = false;
          _hasReachedMax = false;
          _page = 1;
          _seenIds.clear();
        } else {
          _loadingMore = true;
        }
      });
    }

    if (reset) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted || !_scrollController.hasClients) return;
        _scrollController.jumpTo(0);
      });
    }

    final response = await _getPodcastByCategory.call(
      const <Genre>[],
      widget.lang,
      page: page,
      limitPerPage: _pageSize,
    );
    if (!mounted || requestId != _requestId) return;

    response.fold(
      (_) => setState(() {
        _loading = false;
        _loadingMore = false;
        if (reset) _series = const [];
      }),
      (data) {
        final raw = data.podcastSeries
            .where((series) => series.uuid.trim().isNotEmpty)
            .toList();
        final incoming = raw.where(_hasNameAndDescription).toList();
        final newRawCount = raw.where((series) => !_seenIds.contains(series.uuid)).length;
        var shouldFill = false;
        setState(() {
          _loading = false;
          _loadingMore = false;
          for (final series in raw) {
            _seenIds.add(series.uuid);
          }
          if (reset) {
            _series = incoming;
          } else {
            final ids = _series.map((series) => series.uuid).toSet();
            final merged = List<PodcastSeriesModel>.from(_series);
            for (final series in incoming) {
              if (ids.add(series.uuid)) merged.add(series);
            }
            if (newRawCount == 0 && raw.isNotEmpty) {
              _hasReachedMax = true;
            }
            _series = merged;
          }
          _page = page;
          if (raw.isEmpty || raw.length < _pageSize) {
            _hasReachedMax = true;
          }
          shouldFill = !_hasReachedMax && _series.length < _pageSize;
        });
        if (shouldFill) _load(reset: false);
      },
    );
  }

  bool _hasNameAndDescription(PodcastSeriesModel series) {
    final name = series.name.trim();
    final description = series.description
        .replaceAll(RegExp(r'<[^>]*>|&[^;]+;'), ' ')
        .trim();
    return name.isNotEmpty && description.isNotEmpty;
  }

  @override
  Widget build(BuildContext context) {
    if (!_loading && !_loadingMore && _series.isEmpty) {
      return const SizedBox.shrink();
    }

    final columnCount = (_series.length / 2).ceil();

    return Padding(
      padding: const EdgeInsets.only(top: 8, bottom: 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
            child: HomeSectionHeader(title: AppTexts.egyptianPodcasts),
          ),
          if (_loading || (_series.isEmpty && _loadingMore))
            const _EgyptianRailShimmer()
          else
            SizedBox(
              height: _gridHeight,
              child: ListView.separated(
                key: const PageStorageKey<String>('home_egyptian_podcasts'),
                controller: _scrollController,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                scrollDirection: Axis.horizontal,
                physics: const BouncingScrollPhysics(),
                scrollCacheExtent: ScrollCacheExtent.pixels(240),
                addAutomaticKeepAlives: false,
                itemCount: columnCount + (_loadingMore ? 1 : 0),
                separatorBuilder: (_, __) => const SizedBox(width: _gap),
                itemBuilder: (context, index) {
                  if (index >= columnCount) {
                    return const SizedBox(
                      width: 36,
                      child: Center(
                        child: SizedBox(
                          width: 22,
                          height: 22,
                          child: CircularProgressIndicator(
                            strokeWidth: 2.4,
                            color: AppColors.primary2,
                          ),
                        ),
                      ),
                    );
                  }

                  final top = _series[index * 2];
                  final bottomIndex = index * 2 + 1;
                  final bottom = bottomIndex < _series.length
                      ? _series[bottomIndex]
                      : null;

                  return Column(
                    children: [
                      _cover(top),
                      const SizedBox(height: _gap),
                      if (bottom != null)
                        _cover(bottom)
                      else
                        const SizedBox(width: _cardWidth, height: _cardHeight),
                    ],
                  );
                },
              ),
            ),
        ],
      ),
    );
  }

  Widget _cover(PodcastSeriesModel item) {
    return PublishedCoverCard(
      title: item.name.trim().isEmpty ? AppTexts.podcasts : item.name.trim(),
      imageUrl: coverUrlForSeries(item),
      itemKey: item.uuid,
      episodeCount: item.episodes.length,
      avgRating: item.avgRating,
      width: _cardWidth,
      series: item,
      onTap: () {
        final episode = representativeEpisodeForSeries(item);
        widget.onSelected(episode, item.episodes);
      },
      onAllEpisodes: () {
        PodcastEpisodesSheet.show(
          context,
          seriesUuid: item.uuid,
          initialEpisodes: item.episodes,
          seriesCoverUrl: coverUrlForSeries(item),
          onSelected: widget.onSelected,
          series: item,
        );
      },
    );
  }
}

class _EgyptianRailShimmer extends StatelessWidget {
  const _EgyptianRailShimmer();

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: _HomeEgyptianSectionState._gridHeight,
      child: ListView.separated(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        scrollDirection: Axis.horizontal,
        physics: const NeverScrollableScrollPhysics(),
        itemCount: 3,
        separatorBuilder: (_, __) =>
            const SizedBox(width: _HomeEgyptianSectionState._gap),
        itemBuilder: (_, __) => Column(
          children: [
            _placeholder(),
            const SizedBox(height: _HomeEgyptianSectionState._gap),
            _placeholder(),
          ],
        ),
      ),
    );
  }

  Widget _placeholder() {
    return Container(
      width: _HomeEgyptianSectionState._cardWidth,
      height: _HomeEgyptianSectionState._cardHeight,
      decoration: BoxDecoration(
        color: Colors.black12,
        borderRadius: BorderRadius.circular(16),
      ),
    );
  }
}
