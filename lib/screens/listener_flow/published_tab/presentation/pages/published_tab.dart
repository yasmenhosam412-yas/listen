import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:liste/core/utils/bloc_enum.dart';
import 'package:liste/core/utils/enums.dart';
import 'package:liste/core/utils/paddings.dart';
import 'package:liste/core/widgets/custom_elevated_button.dart';
import 'package:liste/screens/listener_flow/published_tab/presentation/manager/publish_event.dart';
import 'package:liste/screens/listener_flow/user_home_tab/data/models/popular_content_model.dart';
import 'package:liste/screens/listener_flow/user_home_tab/presentation/screens/widgets/grid_shimmer.dart';

import '../../../../../core/utils/app_colors.dart';
import '../../../../../core/utils/app_text_styles.dart';
import '../../../../../core/utils/app_texts.dart';
import '../../../user_fav_tab/presentation/controller/fav_bloc.dart';
import '../../../user_fav_tab/presentation/controller/fav_state.dart';
import '../manager/publish_bloc.dart';
import '../manager/publish_state.dart';
import 'channel_details_screen.dart';

class PublishedTab extends StatefulWidget {
  final Function(
    EpisodeModel episode,
    Duration progress,
    List<EpisodeModel> episodes,
  )
  onSelectNew;
  final Function(EpisodeModel episode, int progress) onComplete;

  const PublishedTab({
    super.key,
    required this.onSelectNew,
    required this.onComplete,
  });

  @override
  State<PublishedTab> createState() => _PublishedTabState();
}

class _PublishedTabState extends State<PublishedTab> {
  @override
  void initState() {
    super.initState();
    _loadData();
  }

  void _loadData() {
    context.read<PublishBloc>().add(GetAllPublishedEvent());
  }

  String _getCategoryDisplayName(String category) {
    for (var genre in Genre.values) {
      if (genre.name == category) {
        return genre.displayName;
      }
    }

    for (var listeningCat in ListeningCategory.values) {
      if (listeningCat.name == category) {
        return listeningCat.displayName;
      }
    }

    return category;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey.shade50,
      body: SafeArea(
        child: BlocBuilder<PublishBloc, PublishState>(
          builder: (context, state) {
            if (state.requestState == RequestState.loading &&
                state.publishedPodcasts.isEmpty) {
              return const Padding(
                padding: EdgeInsets.all(AppPadding.small),
                child: GridShimmer(),
              );
            }

            if (state.publishedPodcasts.isEmpty) {
              return Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      AppTexts.noPodcastsFound,
                      style: AppTextStyles.font16Black,
                    ),
                    const SizedBox(height: 16),
                    CustomElevatedButton(
                      onPressed: _loadData,
                      text: AppTexts.reload,
                      backgroundColor: AppColors.primary2,
                    ),
                  ],
                ),
              );
            }

            final Map<String, List<PodcastSeriesModel>> seriesByCategory = {};

            for (var item in state.publishedPodcasts) {
              final categories = item.genres.where((g) => g.isNotEmpty).toList();
              if (categories.isEmpty) {
                categories.add(ListeningCategory.podcasts.name);
              }

              for (var category in categories) {
                seriesByCategory.putIfAbsent(category, () => []).add(item);
              }
            }

            return RefreshIndicator(
              onRefresh: () async {
                _loadData();
              },
              backgroundColor: Colors.white,
              color: AppColors.primary2,
              child: BlocBuilder<FavBloc, FavState>(
                builder: (context, favState) {
                  return ListView.builder(
                    padding: EdgeInsets.only(
                      left: 16,
                      right: 16,
                      top: 12,
                      bottom: MediaQuery.of(context).padding.bottom + 100,
                    ),
                    itemCount: seriesByCategory.length,
                    itemBuilder: (context, index) {
                      final categoryKey = seriesByCategory.keys.elementAt(index);
                      final seriesList = seriesByCategory[categoryKey]!;
                      final displayName = _getCategoryDisplayName(categoryKey);

                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Padding(
                            padding: const EdgeInsets.symmetric(vertical: 8.0),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(
                                  displayName,
                                  style: AppTextStyles.font16Black.copyWith(
                                    fontWeight: FontWeight.w900,
                                    fontSize: 20,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          SizedBox(
                            height: 220,
                            child: ListView.builder(
                              scrollDirection: Axis.horizontal,
                              itemCount: seriesList.length,
                              clipBehavior: Clip.none,
                              itemBuilder: (context, sIndex) {
                                final series = seriesList[sIndex];
                                final hasYoutube = series.episodes.any((e) => e.contentType == ContentType.youtube);
                                final hasVideo = series.episodes.any((e) => e.contentType == ContentType.video);
                                final hasRss = series.episodes.any((e) => e.contentType == ContentType.rss);

                                return GestureDetector(
                                  onTap: () {
                                    Navigator.push(
                                      context,
                                      MaterialPageRoute(
                                        builder: (context) => ChannelDetailsScreen(
                                          series: series,
                                          onSelectNew: widget.onSelectNew,
                                        ),
                                      ),
                                    );
                                  },
                                  child: Container(
                                    width: 160,
                                    margin: const EdgeInsets.only(right: 16),
                                    decoration: BoxDecoration(
                                      color: Colors.white,
                                      borderRadius: BorderRadius.circular(24),
                                      boxShadow: [
                                        BoxShadow(
                                          color: Colors.black.withValues(alpha: 0.04),
                                          blurRadius: 10,
                                          offset: const Offset(0, 4),
                                        ),
                                      ],
                                    ),
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Stack(
                                          children: [
                                            Hero(
                                              tag: series.uuid,
                                              child: ClipRRect(
                                                borderRadius: const BorderRadius.vertical(
                                                    top: Radius.circular(24)),
                                                child: CachedNetworkImage(
                                                  imageUrl: series.imageUrl,
                                                  height: 130,
                                                  width: 160,
                                                  fit: BoxFit.cover,
                                                ),
                                              ),
                                            ),
                                            Positioned(
                                              top: 10,
                                              right: 10,
                                              child: Container(
                                                padding: const EdgeInsets.symmetric(
                                                    horizontal: 8, vertical: 4),
                                                decoration: BoxDecoration(
                                                  color: Colors.black.withValues(alpha: 0.6),
                                                  borderRadius: BorderRadius.circular(12),
                                                ),
                                                child: Row(
                                                  mainAxisSize: MainAxisSize.min,
                                                  children: [
                                                    const Icon(Icons.star_rounded,
                                                        color: Colors.amber, size: 14),
                                                    const SizedBox(width: 4),
                                                    Text(
                                                      series.avgRating.toStringAsFixed(1),
                                                      style: const TextStyle(
                                                          color: Colors.white,
                                                          fontSize: 11,
                                                          fontWeight: FontWeight.bold),
                                                    ),
                                                  ],
                                                ),
                                              ),
                                            ),
                                            if (hasYoutube || hasVideo || hasRss)
                                              Positioned(
                                                bottom: 8,
                                                left: 8,
                                                child: Row(
                                                  children: [
                                                    if (hasYoutube)
                                                      _buildTypeBadge(Icons.play_circle_filled, Colors.red),
                                                    if (hasVideo)
                                                      const SizedBox(width: 4),
                                                    if (hasVideo)
                                                      _buildTypeBadge(Icons.videocam_rounded, Colors.blue),
                                                    if (hasRss)
                                                      const SizedBox(width: 4),
                                                    if (hasRss)
                                                      _buildTypeBadge(Icons.rss_feed_rounded, Colors.green),
                                                  ],
                                                ),
                                              ),
                                          ],
                                        ),
                                        Padding(
                                          padding: const EdgeInsets.all(12),
                                          child: Column(
                                            crossAxisAlignment: CrossAxisAlignment.start,
                                            children: [
                                              Text(
                                                series.name,
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                                style: AppTextStyles.font14Black.copyWith(
                                                    fontWeight: FontWeight.w900,
                                                    fontSize: 15),
                                              ),
                                              const SizedBox(height: 4),
                                              Row(
                                                children: [
                                                  Icon(Icons.video_library_outlined,
                                                      size: 14, color: Colors.grey.shade400),
                                                  const SizedBox(width: 6),
                                                  Text(
                                                    "${series.episodes.length} Items",
                                                    style: TextStyle(
                                                        color: Colors.grey.shade500,
                                                        fontSize: 11,
                                                        fontWeight: FontWeight.w500),
                                                  ),
                                                ],
                                              ),
                                            ],
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                );
                              },
                            ),
                          ),
                          const SizedBox(height: 28),
                        ],
                      );
                    },
                  );
                },
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _buildTypeBadge(IconData icon, Color color) {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.6),
        shape: BoxShape.circle,
        border: Border.all(color: color.withValues(alpha: 0.5), width: 1),
      ),
      child: Icon(icon, color: color, size: 14),
    );
  }
}
