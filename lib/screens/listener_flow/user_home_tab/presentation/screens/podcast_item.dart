import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:html/parser.dart' as html_parser;
import 'package:liste/core/utils/app_colors.dart';
import 'package:liste/core/utils/app_images.dart';
import 'package:liste/core/utils/network_image_url_optimizer.dart';
import 'package:liste/core/widgets/deferred_grid_cover_image.dart';
import 'package:liste/core/utils/app_text_styles.dart';
import 'package:liste/core/utils/app_texts.dart';
import 'package:liste/core/utils/bloc_enum.dart';
import '../../../../../screens/listener_flow/user_home_tab/data/models/popular_content_model.dart';
import '../../../user_fav_tab/presentation/controller/fav_bloc.dart';
import '../../../user_fav_tab/presentation/controller/fav_event.dart';
import '../controller/home_bloc.dart';
import '../controller/home_event.dart';
import '../controller/home_state.dart';

class PodcastGridItem extends StatelessWidget {
  final EpisodeModel podcast;
  final List<EpisodeModel> allEpisodes;
  final String? podcastSeriesUuid;
  /// [queueEpisodes] should be every episode in playback order for this pick
  /// (use the merged dialog list when opening from the episodes sheet).
  final void Function(EpisodeModel episode, List<EpisodeModel> queueEpisodes)
      onSelected;
  final EpisodeModel? podcastSelected;
  final List<String> favUUIDS;
  final bool? published;
  final double? avgRating;
  final PodcastSeriesModel? podcastSeriesModel;
  final bool hideEpisodes;

  const PodcastGridItem({
    super.key,
    required this.podcast,
    required this.allEpisodes,
    required this.onSelected,
    required this.podcastSelected,
    required this.favUUIDS,
    this.podcastSeriesUuid,
    this.published,
    this.avgRating,
    this.podcastSeriesModel,
    this.hideEpisodes = false,
  });

  static bool _isValidUrl(String? imageUrl) {
    if (imageUrl == null) return false;
    final url = imageUrl.trim().toLowerCase();
    if (url.isEmpty) return false;

    final blacklistedDomains = [
      "0zz0.com",
      "buzzsprout.com",
      "pippa.io",
      "simplecastcdn.com",
    ];

    if (blacklistedDomains.any((domain) => url.contains(domain))) return false;
    if (url.startsWith("http://")) return false;

    return true;
  }

  @override
  Widget build(BuildContext context) {
    final rawImageUrl = podcast.imageUrl.trim();
    final optimizedImageUrl = NetworkImageUrlOptimizer.optimize(
      rawImageUrl,
      NetworkImagePreset.thumb,
    );
    final skipGridDeferral = NetworkImageUrlOptimizer.gridCoverCanSkipDeferral(
      optimizedImageUrl,
    );
    final isFav = favUUIDS.contains(podcast.uuid);
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return GestureDetector(
      onTap: () => onSelected(podcast, allEpisodes),
      onDoubleTap: () {
        context.read<FavBloc>().add(
          ToggleFavEvent(episode: podcast, podcastSerisec: allEpisodes),
        );
      },
      child: RepaintBoundary(
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 300),
          decoration: BoxDecoration(
            color: theme.colorScheme.surface,
            borderRadius: BorderRadius.circular(20),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: isDark ? 0.2 : 0.08),
                blurRadius: 15,
                offset: const Offset(0, 5),
              ),
            ],
            border: Border.all(
              color: isFav
                  ? AppColors.redBlood.withValues(alpha: 0.6)
                  : Colors.transparent,
              width: 2,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                flex: 6,
                child: Stack(
                  children: [
                    ClipRRect(
                      borderRadius: const BorderRadius.vertical(
                        top: Radius.circular(20),
                      ),
                      child: _isValidUrl(podcast.imageUrl)
                          ? DeferredGridCoverImage(
                              itemKey: podcast.uuid,
                              imageUrl: optimizedImageUrl,
                              isDark: isDark,
                              skipDeferral: skipGridDeferral,
                            )
                          : _buildNoImage(isDark),
                    ),
                    Positioned(
                      top: 8,
                      right: 8,
                      child: GestureDetector(
                        onTap: () {
                          context.read<FavBloc>().add(
                            ToggleFavEvent(
                              episode: podcast,
                              podcastSerisec: allEpisodes,
                            ),
                          );
                        },
                        child: Container(
                          padding: const EdgeInsets.all(6),
                          decoration: BoxDecoration(
                            color: isDark ? Colors.black45 : Colors.white70,
                            shape: BoxShape.circle,
                          ),
                          child: Icon(
                            isFav ? Icons.favorite : Icons.favorite_border,
                            color: Colors.redAccent,
                            size: 16,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 10, 12, 4),
                child: Text(
                  podcastSeriesModel?.name ?? podcast.title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style:
                      (isDark
                              ? AppTextStyles.font14White
                              : AppTextStyles.font14Black)
                          .copyWith(
                            fontWeight: FontWeight.w700,
                            fontSize: 12.5,
                          ),
                ),
              ),
              const Spacer(),
              if (!hideEpisodes)
                Padding(
                  padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
                  child: InkWell(
                    onTap: allEpisodes.isNotEmpty
                        ? () => showEpisodesDialog(context)
                        : null,
                    child: Container(
                      padding: const EdgeInsets.symmetric(vertical: 4),
                      decoration: BoxDecoration(
                        border: Border(
                          top: BorderSide(color: theme.dividerColor),
                        ),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            allEpisodes.isNotEmpty
                                ? AppTexts.allEpisodes
                                : AppTexts.noEpsiodesYet,
                            style: TextStyle(
                              fontSize: 10,
                              color: isDark
                                  ? AppColors.primary
                                  : AppColors.primary2,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  static Widget _buildNoImage(bool isDark) {
    return Container(
      color: isDark ? Colors.grey.shade900 : Colors.grey.shade100,
      width: double.infinity,
      height: double.infinity,
      child: Center(child: Image.asset(AppImages.noImage, width: 40)),
    );
  }

  void showEpisodesDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (dialogContext) {
        return BlocProvider.value(
          value: context.read<HomeBloc>(),
          child: _EpisodesDialogContent(
            podcastSeriesUuid: podcastSeriesUuid,
            initialEpisodes: allEpisodes,
            onSelected: onSelected,
          ),
        );
      },
    );
  }
}

class _EpisodesDialogContent extends StatefulWidget {
  final String? podcastSeriesUuid;
  final List<EpisodeModel> initialEpisodes;
  final void Function(EpisodeModel episode, List<EpisodeModel> queueEpisodes)
      onSelected;

  const _EpisodesDialogContent({
    required this.podcastSeriesUuid,
    required this.initialEpisodes,
    required this.onSelected,
  });

  @override
  State<_EpisodesDialogContent> createState() => _EpisodesDialogContentState();
}

class _EpisodesDialogContentState extends State<_EpisodesDialogContent> {
  final ScrollController _scrollController = ScrollController();
  int _lastRequestedPage = 1;

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
    if (widget.podcastSeriesUuid != null) {
      final state = context.read<HomeBloc>().state;
      final existingEpisodes = state.podcastEpisodes[widget.podcastSeriesUuid];
      _lastRequestedPage =
          state.podcastEpisodesPage[widget.podcastSeriesUuid] ?? 1;

      if (existingEpisodes == null || existingEpisodes.isEmpty) {
        context.read<HomeBloc>().add(
          GetPodcastEpisodesEvent(uuid: widget.podcastSeriesUuid!, page: 1),
        );
      }
    }
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (_isBottom && widget.podcastSeriesUuid != null) {
      final state = context.read<HomeBloc>().state;
      final reachedMax =
          state.podcastEpisodesHasReachedMax[widget.podcastSeriesUuid] ?? false;
      final isLoading =
          state.podcastEpisodesRequestState == RequestState.loading;
      final nextPage =
          (state.podcastEpisodesPage[widget.podcastSeriesUuid] ?? 1) + 1;

      if (!reachedMax && !isLoading && nextPage > _lastRequestedPage) {
        _lastRequestedPage = nextPage;
        context.read<HomeBloc>().add(
          GetPodcastEpisodesEvent(
            uuid: widget.podcastSeriesUuid!,
            page: nextPage,
          ),
        );
      }
    }
  }

  bool get _isBottom {
    if (!_scrollController.hasClients) return false;
    return _scrollController.offset >=
        (_scrollController.position.maxScrollExtent * 0.9);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Dialog(
      backgroundColor: theme.colorScheme.surface,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
      child: SizedBox(
        width: MediaQuery.sizeOf(context).width * 0.85,
        height: MediaQuery.sizeOf(context).height * 0.7,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 20, 12, 12),
              child: Row(
                children: [
                  Text(
                    AppTexts.allEpisodes2,
                    style: theme.textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const Spacer(),
                  IconButton(
                    icon: const Icon(Icons.close_rounded),
                    onPressed: () => Navigator.pop(context),
                  ),
                ],
              ),
            ),
            const Divider(height: 1),
            Expanded(
              child: BlocBuilder<HomeBloc, HomeState>(
                buildWhen: (p, c) =>
                    p.podcastEpisodes[widget.podcastSeriesUuid] !=
                        c.podcastEpisodes[widget.podcastSeriesUuid] ||
                    p.podcastEpisodesRequestState !=
                        c.podcastEpisodesRequestState,
                builder: (context, state) {
                  final episodes = widget.podcastSeriesUuid != null
                      ? (state.podcastEpisodes[widget.podcastSeriesUuid] ??
                            widget.initialEpisodes)
                      : widget.initialEpisodes;

                  return GridView.builder(
                    controller: _scrollController,
                    padding: const EdgeInsets.all(16),
                    itemCount:
                        episodes.length +
                        (state.podcastEpisodesRequestState ==
                                RequestState.loading
                            ? 2
                            : 0),
                    gridDelegate:
                        const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 2,
                          mainAxisSpacing: 16,
                          crossAxisSpacing: 16,
                          childAspectRatio: 0.75,
                        ),
                    itemBuilder: (context, index) {
                      if (index >= episodes.length) {
                        return const Center(
                          child: CircularProgressIndicator(strokeWidth: 2),
                        );
                      }
                      final ep = episodes[index];
                      return GestureDetector(
                        onTap: () {
                          widget.onSelected(ep, episodes);
                          Navigator.pop(context);
                        },
                        child: RepaintBoundary(
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(16),
                            child: Stack(
                              children: [
                                CachedNetworkImage(
                                  imageUrl: ep.imageUrl,
                                  fit: BoxFit.cover,
                                  width: double.infinity,
                                  height: double.infinity,
                                  memCacheHeight: 200,
                                  memCacheWidth: 200,
                                  placeholder: (context, url) =>
                                      Container(color: Colors.black12),
                                  errorWidget: (context, url, error) =>
                                      const Icon(Icons.error),
                                ),
                                Positioned(
                                  bottom: 0,
                                  left: 0,
                                  right: 0,
                                  child: Container(
                                    padding: const EdgeInsets.all(8),
                                    decoration: const BoxDecoration(
                                      gradient: LinearGradient(
                                        begin: Alignment.bottomCenter,
                                        end: Alignment.topCenter,
                                        colors: [
                                          Colors.black87,
                                          Colors.transparent,
                                        ],
                                      ),
                                    ),
                                    child: Text(
                                      cleanHtml(ep.title),
                                      maxLines: 2,
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 11,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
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
    );
  }

  String cleanHtml(String htmlText) {
    final document = html_parser.parse(htmlText);
    return document.body?.text.trim() ?? '';
  }
}
