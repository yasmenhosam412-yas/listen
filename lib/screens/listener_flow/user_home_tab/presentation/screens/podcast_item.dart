import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_html/flutter_html.dart';
import 'package:liste/core/utils/app_colors.dart';
import 'package:liste/core/utils/app_images.dart';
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
  final Function(EpisodeModel podcast) onSelected;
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

  @override
  Widget build(BuildContext context) {
    final isFav = favUUIDS.contains(podcast.uuid);
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return GestureDetector(
      onTap: () => onSelected(podcast),
      onDoubleTap: () {
        context.read<FavBloc>().add(
          ToggleFavEvent(episode: podcast, podcastSerisec: allEpisodes),
        );
      },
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
                    child: CachedNetworkImage(
                      imageUrl: podcast.imageUrl,
                      fit: BoxFit.cover,
                      width: double.infinity,
                      height: double.infinity,
                      memCacheHeight: 400,
                      memCacheWidth: 400,
                      placeholder: (context, url) => Container(
                        color: isDark
                            ? Colors.grey.shade900
                            : Colors.grey.shade200,
                        child: const Center(
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            valueColor: AlwaysStoppedAnimation<Color>(
                              AppColors.primary2,
                            ),
                          ),
                        ),
                      ),
                      errorWidget: (context, url, error) => Container(
                        color: isDark
                            ? Colors.grey.shade900
                            : Colors.grey.shade100,
                        child: Center(
                          child: Image.asset(AppImages.noImage, width: 40),
                        ),
                      ),
                    ),
                  ),
                  if (podcast.rating > 4.5)
                    Positioned(
                      top: 8,
                      left: 8,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.amber,
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: const Text(
                          "TOP",
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 9,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ),
                  Positioned(
                    top: 8,
                    right: 8,
                    child: (published == true)
                        ? Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.black.withValues(alpha: 0.75),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  avgRating?.toStringAsFixed(1) ?? "0.0",
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 11,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                const SizedBox(width: 4),
                                const Icon(
                                  Icons.star,
                                  color: Colors.amber,
                                  size: 12,
                                ),
                              ],
                            ),
                          )
                        : GestureDetector(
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
                                color: isDark
                                    ? Colors.black.withValues(alpha: 0.5)
                                    : Colors.white.withValues(alpha: 0.85),
                                shape: BoxShape.circle,
                                boxShadow: [
                                  BoxShadow(
                                    color: Colors.black.withValues(alpha: 0.1),
                                    blurRadius: 4,
                                  ),
                                ],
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
                          height: 1.2,
                        ),
              ),
            ),

            const Spacer(),
            if (!hideEpisodes)
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
                child: InkWell(
                  onTap: (allEpisodes.isNotEmpty || podcastSeriesUuid != null)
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
                          (allEpisodes.isNotEmpty || podcastSeriesUuid != null)
                              ? AppTexts.allEpisodes
                              : AppTexts.noEpsiodesYet,
                          style: TextStyle(
                            fontSize: 10,
                            color: isDark ? AppColors.primary : AppColors.primary2.withValues(alpha: 0.9),
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        if (allEpisodes.isNotEmpty || podcastSeriesUuid != null)
                          Icon(
                            Icons.keyboard_arrow_right_rounded,
                            size: 14,
                            color: isDark ? AppColors.primary : AppColors.primary2,
                          ),
                      ],
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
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
  final Function(EpisodeModel) onSelected;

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

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
    if (widget.podcastSeriesUuid != null) {
      context.read<HomeBloc>().add(
        GetPodcastEpisodesEvent(uuid: widget.podcastSeriesUuid!, page: 1),
      );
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

      if (!reachedMax && !isLoading) {
        final currentPage =
            state.podcastEpisodesPage[widget.podcastSeriesUuid] ?? 1;
        context.read<HomeBloc>().add(
          GetPodcastEpisodesEvent(
            uuid: widget.podcastSeriesUuid!,
            page: currentPage + 1,
          ),
        );
      }
    }
  }

  bool get _isBottom {
    if (!_scrollController.hasClients) return false;
    final maxScroll = _scrollController.position.maxScrollExtent;
    final currentScroll = _scrollController.offset;
    return currentScroll >= (maxScroll * 0.9);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Dialog(
      backgroundColor: theme.colorScheme.surface,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
      child: SizedBox(
        width: MediaQuery.sizeOf(context).height * 0.42,
        height: MediaQuery.sizeOf(context).height * 0.7,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 20, 12, 12),
              child: Row(
                children: [
                  Text(
                    AppTexts.allEpisodes2,
                    style:
                        (isDark
                                ? AppTextStyles.font14White
                                : AppTextStyles.font14Black)
                            .copyWith(
                              fontSize: 18,
                              fontWeight: FontWeight.w800,
                            ),
                  ),
                  const Spacer(),
                  IconButton(
                    icon: Icon(
                      Icons.close_rounded,
                      color: isDark ? Colors.white70 : Colors.black54,
                    ),
                    onPressed: () => Navigator.pop(context),
                  ),
                ],
              ),
            ),
            Divider(height: 1, thickness: 0.5, color: theme.dividerColor),
            Expanded(
              child: BlocBuilder<HomeBloc, HomeState>(
                builder: (context, state) {
                  final episodes = widget.podcastSeriesUuid != null
                      ? (state.podcastEpisodes[widget.podcastSeriesUuid] ??
                            widget.initialEpisodes)
                      : widget.initialEpisodes;

                  if (episodes.isEmpty &&
                      state.podcastEpisodesRequestState ==
                          RequestState.loading) {
                    return const Center(
                      child: CircularProgressIndicator(
                        color: AppColors.primary2,
                      ),
                    );
                  }

                  return GridView.builder(
                    controller: _scrollController,
                    padding: const EdgeInsets.all(20),
                    physics: const BouncingScrollPhysics(),
                    itemCount:
                        episodes.length +
                        (state.podcastEpisodesRequestState ==
                                RequestState.loading
                            ? 2
                            : 0),
                    gridDelegate:
                        const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 2,
                          mainAxisSpacing: 18,
                          crossAxisSpacing: 18,
                          childAspectRatio: 0.7,
                        ),
                    itemBuilder: (context, index) {
                      if (index >= episodes.length) {
                        return const Center(
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: AppColors.primary2,
                          ),
                        );
                      }
                      final episode = episodes[index];

                      return GestureDetector(
                        onTap: () {
                          widget.onSelected(episode);
                          Navigator.pop(context);
                        },
                        child: Container(
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(20),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withValues(
                                  alpha: isDark ? 0.2 : 0.1,
                                ),
                                blurRadius: 8,
                                offset: const Offset(0, 4),
                              ),
                            ],
                          ),
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(20),
                            child: Stack(
                              children: [
                                CachedNetworkImage(
                                  imageUrl: episode.imageUrl,
                                  width: double.infinity,
                                  height: double.infinity,
                                  fit: BoxFit.cover,
                                  memCacheHeight: 400,
                                  memCacheWidth: 400,
                                  placeholder: (context, url) => Container(
                                    color: isDark
                                        ? Colors.grey.shade900
                                        : Colors.grey.shade200,
                                    child: const Center(
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                        color: AppColors.primary2,
                                      ),
                                    ),
                                  ),
                                  errorWidget: (context, url, error) =>
                                      Image.asset(
                                        AppImages.noImage,
                                        fit: BoxFit.cover,
                                      ),
                                ),
                                Positioned(
                                  bottom: 0,
                                  left: 0,
                                  right: 0,
                                  child: Container(
                                    padding: const EdgeInsets.all(12),
                                    decoration: BoxDecoration(
                                      gradient: LinearGradient(
                                        begin: Alignment.bottomCenter,
                                        end: Alignment.topCenter,
                                        colors: [
                                          Colors.black.withValues(alpha: .85),
                                          Colors.transparent,
                                        ],
                                      ),
                                    ),
                                    child: Html(
                                      data: episode.title,
                                      style: {
                                        "body": Style(
                                          color: Colors.white,
                                          fontSize: FontSize(11),
                                          fontWeight: FontWeight.w700,
                                          lineHeight: const LineHeight(1.2),
                                          maxLines: 2,
                                          textOverflow: TextOverflow.ellipsis,
                                        ),
                                      },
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
}
