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
    final trimmed = imageUrl.trim();
    if (trimmed.isEmpty) return false;

    final uri = Uri.tryParse(trimmed);
    if (uri == null || !uri.hasScheme || !uri.isAbsolute) return false;
    if (uri.host.isEmpty) return false;

    final scheme = uri.scheme.toLowerCase();
    // Allow http and https; hosts like Buzzsprout/Pippa are normal podcast CDNs.
    return scheme == 'http' || scheme == 'https';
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
                              key: ValueKey('cover_${podcast.uuid}'),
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
            seriesCoverUrl: () {
              final fromEpisode = podcast.imageUrl.trim();
              if (fromEpisode.isNotEmpty) return fromEpisode;
              return (podcastSeriesModel?.imageUrl ?? '').trim();
            }(),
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
  /// Used when [EpisodeModel.imageUrl] is empty for a row (common from GraphQL lists).
  final String seriesCoverUrl;
  final void Function(EpisodeModel episode, List<EpisodeModel> queueEpisodes)
      onSelected;

  const _EpisodesDialogContent({
    required this.podcastSeriesUuid,
    required this.initialEpisodes,
    required this.seriesCoverUrl,
    required this.onSelected,
  });

  @override
  State<_EpisodesDialogContent> createState() => _EpisodesDialogContentState();
}

class _EpisodesDialogContentState extends State<_EpisodesDialogContent> {
  final ScrollController _scrollController = ScrollController();
  int _lastRequestedPage = 1;

  String _resolveEpisodeArtUrl(EpisodeModel ep, List<EpisodeModel> list) {
    var u = ep.imageUrl.trim();
    if (u.isNotEmpty) return u;
    final series = widget.seriesCoverUrl.trim();
    if (series.isNotEmpty) return series;
    for (final e in list) {
      u = e.imageUrl.trim();
      if (u.isNotEmpty) return u;
    }
    return '';
  }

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

  bool _looksLikeNetworkIssue(String? message) {
    if (message == null || message.trim().isEmpty) return true;
    final m = message.toLowerCase();
    return m.contains('internet') ||
        m.contains('network') ||
        m.contains('timeout') ||
        m.contains('connection') ||
        m.contains('socket') ||
        m.contains('host lookup') ||
        m.contains('failed host') ||
        m.contains('timed out');
  }

  String _messageForEpisodeLoadFailure(HomeState state) {
    if (_looksLikeNetworkIssue(state.error)) return AppTexts.noInternet;
    return state.error?.trim().isNotEmpty == true
        ? state.error!.trim()
        : AppTexts.problemLoadingPodcast;
  }

  void _retryEpisodesFetch(HomeBloc bloc, HomeState state) {
    final uuid = widget.podcastSeriesUuid;
    if (uuid == null) return;

    final blocList = state.podcastEpisodes[uuid];
    final hasServerList = blocList != null && blocList.isNotEmpty;

    if (!hasServerList) {
      bloc.add(GetPodcastEpisodesEvent(uuid: uuid, page: 1));
      return;
    }

    final loadedPage = state.podcastEpisodesPage[uuid] ?? 1;
    bloc.add(GetPodcastEpisodesEvent(uuid: uuid, page: loadedPage + 1));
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
                        c.podcastEpisodesRequestState ||
                    p.error != c.error,
                builder: (context, state) {
                  final episodes = widget.podcastSeriesUuid != null
                      ? (state.podcastEpisodes[widget.podcastSeriesUuid] ??
                            widget.initialEpisodes)
                      : widget.initialEpisodes;

                  final loading =
                      state.podcastEpisodesRequestState == RequestState.loading;
                  final failed =
                      state.podcastEpisodesRequestState == RequestState.error;

                  if (episodes.isEmpty && loading) {
                    return const Center(
                      child: Padding(
                        padding: EdgeInsets.all(24),
                        child: CircularProgressIndicator(strokeWidth: 2.5),
                      ),
                    );
                  }

                  if (episodes.isEmpty &&
                      failed &&
                      widget.podcastSeriesUuid != null) {
                    final msg = _messageForEpisodeLoadFailure(state);
                    return Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 24,
                        vertical: 16,
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.wifi_off_rounded,
                            size: 48,
                            color: theme.colorScheme.outline,
                          ),
                          const SizedBox(height: 16),
                          Text(
                            msg,
                            textAlign: TextAlign.center,
                            style: theme.textTheme.bodyLarge?.copyWith(
                              color: theme.colorScheme.onSurface,
                              height: 1.35,
                            ),
                          ),
                          const SizedBox(height: 24),
                          FilledButton.icon(
                            onPressed: () => _retryEpisodesFetch(
                              context.read<HomeBloc>(),
                              state,
                            ),
                            icon: const Icon(Icons.refresh_rounded, size: 20),
                            label: Text(AppTexts.tryAgain),
                          ),
                        ],
                      ),
                    );
                  }

                  if (episodes.isEmpty && !loading && !failed) {
                    return Center(
                      child: Padding(
                        padding: const EdgeInsets.all(24),
                        child: Text(
                          AppTexts.noEpsiodesYet,
                          textAlign: TextAlign.center,
                          style: theme.textTheme.bodyLarge,
                        ),
                      ),
                    );
                  }

                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (failed && episodes.isNotEmpty)
                        Material(
                          color: theme.colorScheme.errorContainer
                              .withValues(alpha: 0.65),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 10,
                            ),
                            child: Row(
                              children: [
                                Icon(
                                  Icons.cloud_off_outlined,
                                  size: 22,
                                  color: theme.colorScheme.onErrorContainer,
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Text(
                                    _messageForEpisodeLoadFailure(state),
                                    maxLines: 3,
                                    overflow: TextOverflow.ellipsis,
                                    style: theme.textTheme.bodySmall?.copyWith(
                                      color: theme.colorScheme.onErrorContainer,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                                TextButton(
                                  onPressed: () => _retryEpisodesFetch(
                                    context.read<HomeBloc>(),
                                    state,
                                  ),
                                  child: Text(AppTexts.tryAgain),
                                ),
                              ],
                            ),
                          ),
                        ),
                      Expanded(
                        child: GridView.builder(
                          controller: _scrollController,
                          padding: const EdgeInsets.all(16),
                          itemCount: episodes.length +
                              (loading ? 2 : 0),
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
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                ),
                              );
                            }
                            final ep = episodes[index];
                            final rawArt = _resolveEpisodeArtUrl(ep, episodes);
                            final imageUrl = NetworkImageUrlOptimizer.optimize(
                              rawArt,
                              NetworkImagePreset.thumb,
                            );
                            final showNetwork =
                                PodcastGridItem._isValidUrl(rawArt);
                            final isDark =
                                theme.brightness == Brightness.dark;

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
                                      if (showNetwork)
                                        DeferredGridCoverImage(
                                          key: ValueKey('ep_cover_${ep.uuid}'),
                                          itemKey: ep.uuid,
                                          imageUrl: imageUrl,
                                          isDark: isDark,
                                          skipDeferral: true,
                                        )
                                      else
                                        PodcastGridItem._buildNoImage(isDark),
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
                        ),
                      ),
                    ],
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
