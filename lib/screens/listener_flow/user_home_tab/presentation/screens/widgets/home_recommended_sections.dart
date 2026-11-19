import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:liste/core/services/service_locator.dart';
import 'package:liste/core/utils/app_colors.dart';
import 'package:liste/core/utils/app_texts.dart';
import 'package:liste/core/widgets/compact_cached_image.dart';
import 'package:liste/screens/listener_flow/user_home_tab/data/models/popular_content_model.dart';
import 'package:liste/screens/listener_flow/user_home_tab/domain/usecases/get_podcast_episode_usecase.dart';
import 'package:liste/screens/listener_flow/user_home_tab/domain/usecases/get_podcast_series_usecase.dart';
import 'package:liste/screens/listener_flow/user_home_tab/presentation/screens/home_page_utils.dart';
import 'package:liste/screens/listener_flow/user_home_tab/presentation/screens/podcast_item.dart';
import 'package:liste/screens/listener_flow/user_home_tab/presentation/screens/widgets/home_page_theme.dart';

/// Home rails driven by `app_config/home_recommendations` in Firestore.
/// The web dashboard writes `podcastIds` and `episodeIds`.
class HomeRecommendedSections extends StatefulWidget {
  const HomeRecommendedSections({
    super.key,
    required this.onSelected,
    this.reloadToken = 0,
  });

  final void Function(EpisodeModel episode, List<EpisodeModel> queue)
  onSelected;
  final int reloadToken;

  @override
  State<HomeRecommendedSections> createState() =>
      _HomeRecommendedSectionsState();
}

class _HomeRecommendedSectionsState extends State<HomeRecommendedSections> {
  static const String _docPath = 'app_config/home_recommendations';

  late final GetPodcastSeriesUseCase _getSeries;
  late final GetPodcastEpisodeUseCase _getEpisode;
  StreamSubscription<DocumentSnapshot<Map<String, dynamic>>>? _sub;

  List<String> _podcastIds = const [];
  List<String> _episodeIds = const [];
  List<PodcastSeriesModel> _series = const [];
  List<EpisodeModel> _episodes = const [];
  bool _loading = false;
  int _requestId = 0;

  @override
  void initState() {
    super.initState();
    _getSeries = sl<GetPodcastSeriesUseCase>();
    _getEpisode = sl<GetPodcastEpisodeUseCase>();
    final parts = _docPath.split('/');
    _sub = FirebaseFirestore.instance
        .collection(parts[0])
        .doc(parts[1])
        .snapshots()
        .listen(_onConfig, onError: (_) {});
  }

  @override
  void didUpdateWidget(HomeRecommendedSections oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.reloadToken != widget.reloadToken) {
      _load();
    }
  }

  @override
  void dispose() {
    _sub?.cancel();
    super.dispose();
  }

  void _onConfig(DocumentSnapshot<Map<String, dynamic>> snap) {
    final data = snap.data();
    final podcastIds = _idsOf(data?['podcastIds']);
    final episodeIds = _idsOf(data?['episodeIds']);
    if (_sameIds(podcastIds, _podcastIds) &&
        _sameIds(episodeIds, _episodeIds)) {
      return;
    }
    _podcastIds = podcastIds;
    _episodeIds = episodeIds;
    _load();
  }

  List<String> _idsOf(Object? raw) {
    if (raw is! List) return const [];
    final seen = <String>{};
    final ids = <String>[];
    for (final item in raw) {
      final id = item.toString().trim();
      if (id.isEmpty || !seen.add(id)) continue;
      ids.add(id);
    }
    return ids;
  }

  bool _sameIds(List<String> a, List<String> b) {
    if (a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      if (a[i] != b[i]) return false;
    }
    return true;
  }

  Future<void> _load() async {
    final requestId = ++_requestId;
    final podcastIds = List<String>.from(_podcastIds);
    final episodeIds = List<String>.from(_episodeIds);
    if (podcastIds.isEmpty && episodeIds.isEmpty) {
      if (!mounted) return;
      setState(() {
        _series = const [];
        _episodes = const [];
        _loading = false;
      });
      return;
    }

    if (mounted) setState(() => _loading = true);

    final series = <PodcastSeriesModel>[];
    for (final id in podcastIds) {
      final result = await _getSeries.call(id);
      if (!mounted || requestId != _requestId) return;
      result.fold((_) {}, (item) {
        if (item != null && item.uuid.trim().isNotEmpty) series.add(item);
      });
    }

    final episodes = <EpisodeModel>[];
    for (final id in episodeIds) {
      final result = await _getEpisode.call(id);
      if (!mounted || requestId != _requestId) return;
      result.fold((_) {}, (item) {
        if (item != null && item.uuid.trim().isNotEmpty) episodes.add(item);
      });
    }

    if (!mounted || requestId != _requestId) return;
    setState(() {
      _series = series;
      _episodes = episodes;
      _loading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    if (!_loading && _series.isEmpty && _episodes.isEmpty) {
      return const SizedBox.shrink();
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (_loading && _series.isEmpty && _episodes.isEmpty)
          const _RailShimmer()
        else ...[
          if (_series.isNotEmpty)
            _PodcastRail(series: _series, onSelected: widget.onSelected),
          if (_episodes.isNotEmpty)
            _EpisodeRail(episodes: _episodes, onSelected: widget.onSelected),
        ],
      ],
    );
  }
}

class _PodcastRail extends StatelessWidget {
  const _PodcastRail({required this.series, required this.onSelected});

  final List<PodcastSeriesModel> series;
  final void Function(EpisodeModel episode, List<EpisodeModel> queue)
  onSelected;

  static const double _cover = 148;

  @override
  Widget build(BuildContext context) {
    // Aclonica draws taller than fontSize * height, so the rail follows the scaler.
    final titleBlock =
        MediaQuery.textScalerOf(context).scale(13 * 1.2) * 2 + 8;
    return Padding(
      padding: const EdgeInsets.only(top: 14, bottom: 6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const _SectionTitle(
            title: _TitleKind.podcasts,
            accent: AppColors.amberTwo,
          ),
          SizedBox(
            height: _cover + 8 + titleBlock,
            child: ListView.separated(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              scrollDirection: Axis.horizontal,
              physics: const BouncingScrollPhysics(),
              itemCount: series.length,
              separatorBuilder: (_, __) => const SizedBox(width: 14),
              itemBuilder: (context, index) {
                final item = series[index];
                final title = item.name.trim().isEmpty
                    ? AppTexts.podcasts
                    : item.name.trim();
                return _PodcastPoster(
                  title: title,
                  imageUrl: coverUrlForSeries(item),
                  episodeCount: item.episodes.length,
                  onPlay: () {
                    onSelected(
                      representativeEpisodeForSeries(item),
                      item.episodes,
                    );
                  },
                  onOpen: () {
                    PodcastEpisodesSheet.show(
                      context,
                      seriesUuid: item.uuid,
                      initialEpisodes: item.episodes,
                      seriesCoverUrl: coverUrlForSeries(item),
                      onSelected: onSelected,
                      series: item,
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

class _PodcastPoster extends StatelessWidget {
  const _PodcastPoster({
    required this.title,
    required this.imageUrl,
    required this.episodeCount,
    required this.onPlay,
    required this.onOpen,
  });

  final String title;
  final String imageUrl;
  final int episodeCount;
  final VoidCallback onPlay;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: _PodcastRail._cover,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Material(
            color: Colors.transparent,
            child: InkWell(
              borderRadius: BorderRadius.circular(22),
              onTap: onPlay,
              child: Ink(
                height: _PodcastRail._cover,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(22),
                  boxShadow: HomePageTheme.cardShadow,
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(22),
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      ColoredBox(
                        color: HomePageTheme.surface,
                        child: CompactCachedImage(
                          imageUrl: imageUrl,
                          width: _PodcastRail._cover,
                          height: _PodcastRail._cover,
                          fit: BoxFit.contain,
                          constrain: false,
                        ),
                      ),
                      const DecoratedBox(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [
                              Color(0x00000000),
                              Color(0x00000000),
                              Color(0xCC1A1208),
                            ],
                            stops: [0, 0.55, 1],
                          ),
                        ),
                      ),
                      PositionedDirectional(
                        top: 8,
                        start: 8,
                        child: _Chip(
                          label: AppTexts.featured,
                          color: AppColors.amberTwo,
                          foreground: const Color(0xFF3A2508),
                        ),
                      ),
                      PositionedDirectional(
                        end: 8,
                        bottom: 8,
                        child: _RoundIconButton(
                          icon: Icons.queue_music_rounded,
                          onTap: onOpen,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            title,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 13,
              height: 1.2,
              fontWeight: FontWeight.w800,
              color: HomePageTheme.inkPrimary,
            ),
          ),
        ],
      ),
    );
  }
}

class _EpisodeRail extends StatelessWidget {
  const _EpisodeRail({required this.episodes, required this.onSelected});

  final List<EpisodeModel> episodes;
  final void Function(EpisodeModel episode, List<EpisodeModel> queue)
  onSelected;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 8, bottom: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const _SectionTitle(
            title: _TitleKind.episodes,
            accent: AppColors.primary,
          ),
          SizedBox(
            height: 112,
            child: ListView.separated(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              scrollDirection: Axis.horizontal,
              physics: const BouncingScrollPhysics(),
              itemCount: episodes.length,
              separatorBuilder: (_, __) => const SizedBox(width: 10),
              itemBuilder: (context, index) {
                final item = episodes[index];
                final title = plainEpisodeTitle(item.title);
                final show = plainEpisodeTitle(item.podcastName);
                return _EpisodeTicket(
                  title: title.isEmpty ? AppTexts.episodes : title,
                  show: show,
                  imageUrl: item.imageUrl,
                  onPlay: () => onSelected(item, episodes),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

enum _TitleKind { podcasts, episodes }

class _SectionTitle extends StatelessWidget {
  const _SectionTitle({required this.title, required this.accent});

  final _TitleKind title;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    final label = title == _TitleKind.podcasts
        ? AppTexts.recommendedPodcasts
        : AppTexts.recommendedEpisodes;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
      child: Row(
        children: [
          Container(
            width: 8,
            height: 8,
            decoration: BoxDecoration(color: accent, shape: BoxShape.circle),
          ),
          const SizedBox(width: 8),
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w800,
                letterSpacing: -0.35,
                color: HomePageTheme.inkPrimary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _EpisodeTicket extends StatelessWidget {
  const _EpisodeTicket({
    required this.title,
    required this.show,
    required this.imageUrl,
    required this.onPlay,
  });

  final String title;
  final String show;
  final String imageUrl;
  final VoidCallback onPlay;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: HomePageTheme.surface,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: onPlay,
        child: Ink(
          width: 268,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: HomePageTheme.hairline),
          ),
          padding: const EdgeInsets.all(10),
          child: Row(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(14),
                child: ColoredBox(
                  color: HomePageTheme.surface,
                  child: CompactCachedImage(
                    imageUrl: imageUrl,
                    width: 72,
                    height: 72,
                    fit: BoxFit.contain,
                    constrain: false,
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 14,
                        height: 1.25,
                        fontWeight: FontWeight.w800,
                        color: HomePageTheme.inkPrimary,
                      ),
                    ),
                    if (show.isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Text(
                        show,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 11,
                          color: HomePageTheme.inkMuted,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: 8),
              const _RoundIconButton(
                icon: Icons.play_arrow_rounded,
                filled: true,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Chip extends StatelessWidget {
  const _Chip({
    required this.label,
    required this.color,
    required this.foreground,
  });

  final String label;
  final Color color;
  final Color foreground;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: foreground,
          fontSize: 9,
          fontWeight: FontWeight.w800,
          letterSpacing: 0.6,
        ),
      ),
    );
  }
}

class _RoundIconButton extends StatelessWidget {
  const _RoundIconButton({required this.icon, this.onTap, this.filled = false});

  final IconData icon;
  final VoidCallback? onTap;
  final bool filled;

  @override
  Widget build(BuildContext context) {
    final button = Container(
      width: 32,
      height: 32,
      decoration: BoxDecoration(
        color: filled
            ? AppColors.primary2
            : Colors.white.withValues(alpha: 0.92),
        shape: BoxShape.circle,
      ),
      child: Icon(
        icon,
        size: 18,
        color: filled ? Colors.white : const Color(0xFF1A1714),
      ),
    );
    if (onTap == null) return button;
    return GestureDetector(onTap: onTap, child: button);
  }
}

class _RailShimmer extends StatelessWidget {
  const _RailShimmer();

  @override
  Widget build(BuildContext context) {
    final tone = AppColors.primary2.withValues(alpha: 0.08);
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
      child: Column(
        children: [
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: Container(
              width: 148,
              height: 148,
              decoration: BoxDecoration(
                color: tone,
                borderRadius: BorderRadius.circular(22),
              ),
            ),
          ),
          const SizedBox(height: 16),
          Container(
            height: 88,
            decoration: BoxDecoration(
              color: tone,
              borderRadius: BorderRadius.circular(18),
            ),
          ),
        ],
      ),
    );
  }
}
