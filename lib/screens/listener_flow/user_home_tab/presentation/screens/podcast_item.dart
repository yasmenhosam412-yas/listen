import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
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
    return GestureDetector(
      onTap: () => onSelected(podcast),
      onDoubleTap: () {
        context.read<FavBloc>().add(
          ToggleFavEvent(episode: podcast, podcastSerisec: allEpisodes),
        );
      },
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.06),
              blurRadius: 12,
              offset: const Offset(0, 4),
            ),
          ],
          border: Border.all(
            color: isFav
                ? AppColors.redBlood.withValues(alpha: 0.5)
                : Colors.transparent,
            width: 1.5,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              flex: 5,
              child: Stack(
                children: [
                  ClipRRect(
                    borderRadius: const BorderRadius.vertical(
                      top: Radius.circular(16),
                    ),
                    child: CachedNetworkImage(
                      imageUrl: podcast.imageUrl,
                      fit: BoxFit.cover,
                      width: double.infinity,
                      height: double.infinity,
                      memCacheHeight: 300,
                      memCacheWidth: 300,
                      placeholder: (context, url) => Container(
                        color: Colors.grey.shade200,
                        child: const Center(
                          child: SizedBox(
                            width: 24,
                            height: 24,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              valueColor: AlwaysStoppedAnimation<Color>(AppColors.primary2),
                            ),
                          ),
                        ),
                      ),
                      errorWidget: (context, url, error) => Container(
                        color: Colors.grey.shade100,
                        child: Center(
                          child: Image.asset(AppImages.noImage, width: 40),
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
                              color: Colors.black.withValues(alpha: 0.7),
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
                            child: CircleAvatar(
                              radius: 16,
                              backgroundColor: Colors.white.withValues(alpha: 0.9),
                              child: Icon(
                                isFav ? Icons.favorite : Icons.favorite_border,
                                color: Colors.redAccent,
                                size: 18,
                              ),
                            ),
                          ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(10, 8, 10, 4),
              child: Text(
                podcastSeriesModel?.name ?? podcast.title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTextStyles.font14Black.copyWith(
                  fontWeight: FontWeight.w600,
                  fontSize: 13,
                ),
              ),
            ),
            if (!hideEpisodes)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                child: InkWell(
                  onTap: (allEpisodes.isNotEmpty || podcastSeriesUuid != null)
                      ? () => showEpisodesDialog(context)
                      : null,
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          (allEpisodes.isNotEmpty || podcastSeriesUuid != null)
                              ? AppTexts.allEpisodes
                              : AppTexts.noEpsiodesYet,
                          style: AppTextStyles.font14Black.copyWith(
                            fontSize: 11,
                            color: AppColors.primary2.withValues(alpha: 0.8),
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                      if (allEpisodes.isNotEmpty || podcastSeriesUuid != null)
                        Icon(
                          Icons.arrow_forward_ios,
                          size: 10,
                          color: AppColors.primary2,
                        ),
                    ],
                  ),
                ),
              ),
            const SizedBox(height: 8),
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
    return Dialog(
      backgroundColor: Colors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      child: SizedBox(
        width: MediaQuery.sizeOf(context).height * 0.4,
        height: MediaQuery.sizeOf(context).height * 0.65,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
              child: Row(
                children: [
                  Text(
                    AppTexts.allEpisodes2,
                    style: AppTextStyles.font14Black.copyWith(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const Spacer(),
                  IconButton(
                    icon: const Icon(Icons.close),
                    onPressed: () => Navigator.pop(context),
                  ),
                ],
              ),
            ),
            const Divider(height: 1),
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
                      child: CircularProgressIndicator(color: AppColors.primary2),
                    );
                  }

                  return GridView.builder(
                    controller: _scrollController,
                    padding: const EdgeInsets.all(16),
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
                          mainAxisSpacing: 14,
                          crossAxisSpacing: 14,
                          childAspectRatio: 0.75,
                        ),
                    itemBuilder: (context, index) {
                      if (index >= episodes.length) {
                        return const Center(
                          child: SizedBox(
                            width: 30,
                            height: 30,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: AppColors.primary2,
                            ),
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
                            borderRadius: BorderRadius.circular(18),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withValues(alpha: 0.08),
                                blurRadius: 10,
                                offset: const Offset(0, 4),
                              ),
                            ],
                          ),
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(18),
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
                                    color: Colors.grey.shade200,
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
                                    padding: const EdgeInsets.all(10),
                                    decoration: BoxDecoration(
                                      gradient: LinearGradient(
                                        begin: Alignment.bottomCenter,
                                        end: Alignment.topCenter,
                                        colors: [
                                          Colors.black.withValues(alpha: .7),
                                          Colors.transparent,
                                        ],
                                      ),
                                    ),
                                    child: Text(
                                      episode.title,
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 12,
                                        fontWeight: FontWeight.w600,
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
}
