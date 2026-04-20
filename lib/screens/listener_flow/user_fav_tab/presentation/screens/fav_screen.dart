import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:liste/core/utils/app_images.dart';
import 'package:liste/core/utils/bloc_enum.dart';
import 'package:liste/screens/listener_flow/user_fav_tab/data/models/fav_model.dart';
import 'package:liste/screens/listener_flow/user_fav_tab/presentation/controller/fav_bloc.dart';
import 'package:liste/screens/listener_flow/user_fav_tab/presentation/controller/fav_event.dart';
import 'package:liste/screens/listener_flow/user_fav_tab/presentation/controller/fav_state.dart';
import 'package:liste/screens/listener_flow/user_home_tab/data/models/popular_content_model.dart';
import 'package:liste/screens/listener_flow/user_home_tab/presentation/screens/widgets/grid_shimmer.dart';

import '../../../../../core/utils/app_colors.dart';
import '../../../../../core/utils/app_text_styles.dart';
import '../../../../../core/utils/app_texts.dart';
import '../../../../../core/utils/enums.dart';
import '../../../published_tab/presentation/widgets/video_overlay.dart';
import '../../../user_home_tab/presentation/screens/podcast_item.dart';

class FavScreen extends StatefulWidget {
  final Function(
    EpisodeModel episode,
    Duration progress,
    List<EpisodeModel> episodes,
  )
  onSelectNew;

  const FavScreen({super.key, required this.onSelectNew});

  @override
  State<FavScreen> createState() => _FavScreenState();
}

class _FavScreenState extends State<FavScreen>
    with SingleTickerProviderStateMixin {
  late TabController _mainTabController;

  EpisodeModel? selectedPodcast;

  @override
  void initState() {
    super.initState();
    _mainTabController = TabController(length: 3, vsync: this);
    context.read<FavBloc>().add(GetAllFav());
  }

  @override
  void dispose() {
    _mainTabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        toolbarHeight: 0,
        backgroundColor: Colors.white,
        elevation: 0,
        bottom: TabBar(
          controller: _mainTabController,
          labelColor: AppColors.primary2,
          unselectedLabelColor: Colors.grey,
          indicatorColor: AppColors.primary2,
          indicatorWeight: 3,
          labelStyle: const TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: 13,
          ),
          tabs: const [
            Tab(text: "Podcasts"),
            Tab(text: "Published"),
            Tab(text: "Quran"),
          ],
        ),
      ),
      body: BlocBuilder<FavBloc, FavState>(
        builder: (context, state) {
          if (state.requestState == RequestState.loading &&
              state.favListEoisodes.isEmpty) {
            return const Padding(
              padding: EdgeInsets.all(8.0),
              child: GridShimmer(),
            );
          }

          if (state.error != null && state.favListEoisodes.isEmpty) {
            return Center(
              child: Text(
                state.error!,
                style: const TextStyle(color: Colors.red),
              ),
            );
          }

          if (state.favListEoisodes.isEmpty &&
              state.requestState == RequestState.loaded) {
            return _buildEmptyState();
          }

          final allFavs = state.favListEoisodes;



          final podcasts = allFavs.where((item) {
            final ep = _mapToEpisode(item, _mapToSeries(item));
            return ep.source != "Published" && !ep.uuid.startsWith("quran") && ep.source != "RSS";
          }).toList();

          final published = allFavs.where((item) {
            final ep = _mapToEpisode(item, _mapToSeries(item));
            return ep.source == "Published" || ep.source == "RSS";
          }).toList();

          final quranItems = allFavs.where((item) {
            final ep = _mapToEpisode(item, _mapToSeries(item));
            return ep.uuid.startsWith("quran");
          }).toList();

          return TabBarView(
            controller: _mainTabController,
            children: [
              _buildFavGrid(podcasts, state.favListUUIDS, hideEpisodes: true),
              _buildPublishedView(published, state.favListUUIDS),
              _buildFavGrid(quranItems, state.favListUUIDS, hideEpisodes: true),
            ],
          );
        },
      ),
    );
  }

  Widget _buildPublishedView(List<dynamic> items, List<String> favUUIDs) {
    if (items.isEmpty) return _buildEmptyState();

    return _buildPublishedContent(items, favUUIDs);
  }

  Widget _buildPublishedContent(List<dynamic> items, List<String> favUUIDs) {
    if (items.isEmpty) return _buildEmptyState();

    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 100),
      itemCount: items.length,
      itemBuilder: (context, index) {
        final favItem = items[index];
        final series = _mapToSeries(favItem);
        final episode = _mapToEpisode(favItem, series);

        return Container(
          margin: const EdgeInsets.only(bottom: 16),
          height: 110,
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.05),
                blurRadius: 10,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: InkWell(
            onTap: () => _onPodcastSelected(episode, favItem.podcastSeries),
            borderRadius: BorderRadius.circular(16),
            child: Row(
              children: [
                ClipRRect(
                  borderRadius: const BorderRadius.horizontal(
                    left: Radius.circular(16),
                  ),
                  child: Image.network(
                    episode.imageUrl,
                    width: 110,
                    height: 110,
                    fit: BoxFit.cover,
                  ),
                ),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          episode.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTextStyles.font14Black.copyWith(
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          episode.description,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: AppTextStyles.font14Black.copyWith(
                            fontSize: 11,
                            color: Colors.grey,
                          ),
                        ),
                        const Spacer(),
                        Row(
                          children: [
                            Icon(
                              episode.contentType == ContentType.audio
                                  ? Icons.mic
                                  : episode.contentType == ContentType.youtube
                                  ? Icons.play_circle
                                  : Icons.videocam,
                              size: 14,
                              color: AppColors.primary2,
                            ),
                            const SizedBox(width: 4),
                            Text(
                              episode.contentType.name.toUpperCase(),
                              style: const TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
                IconButton(
                  onPressed: () {
                    context.read<FavBloc>().add(
                      ToggleFavEvent(episode: episode, podcastSerisec: []),
                    );
                  },
                  icon: const Icon(Icons.favorite, color: Colors.red, size: 20),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildFavGrid(
    List<dynamic> items,
    List<String> favUUIDs, {
    bool hideEpisodes = false,
  }) {
    if (items.isEmpty) return _buildEmptyState();

    return GridView.builder(
      padding: const EdgeInsets.all(10),
      itemCount: items.length,
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        mainAxisSpacing: 10,
        crossAxisSpacing: 10,
        childAspectRatio: 0.8,
      ),
      itemBuilder: (context, index) {
        final favItem = items[index];
        final series = _mapToSeries(favItem);
        final episode = _mapToEpisode(favItem, series);

        return PodcastGridItem(
          podcast: episode,
          allEpisodes: favItem.podcastSeries,
          podcastSeriesUuid: favItem.uuid,
          podcastSelected: selectedPodcast ?? episode,
          favUUIDS: favUUIDs,
          podcastSeriesModel: series,
          hideEpisodes: hideEpisodes,
          onSelected: (podcast) {
            _onPodcastSelected(podcast, favItem.podcastSeries);
          },
        );
      },
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Image.asset(AppImages.doubleTab, width: 150, height: 150),
          const SizedBox(height: 10),
          Text(
            AppTexts.noFavYet,
            textAlign: TextAlign.center,
            style: AppTextStyles.font14Black.copyWith(
              color: Colors.grey,
              fontSize: 16,
            ),
          ),
        ],
      ),
    );
  }

  PodcastSeriesModel _mapToSeries(dynamic favItem) {
    return PodcastSeriesModel(
      uuid: favItem.uuid,
      name: favItem.subtitle,
      description: favItem.description,
      imageUrl: favItem.imageUrl,
      episodes: favItem.podcastSeries,
      genres: const [],
      popularityRank: '0',
    );
  }

  EpisodeModel _mapToEpisode(FavModel favItem, PodcastSeriesModel series) {
    final foundEpisode = favItem.podcastSeries.cast<EpisodeModel?>().firstWhere(
      (e) => e?.uuid == favItem.uuid,
      orElse: () => null,
    );

    return foundEpisode ??
        EpisodeModel(
          uuid: favItem.uuid,
          title: favItem.subtitle,
          description: favItem.description,
          mediaUrl: favItem.audioUrl,
          imageUrl: favItem.imageUrl,
          rating: 0,
          source: favItem.source,
          contentType: (favItem.audioUrl.contains("youtube") || favItem.audioUrl.contains("youtu.be"))
              ? ContentType.youtube
              : ContentType.audio,
        );
  }

  void _showVideoOverlay(EpisodeModel episode) {
    showDialog(
      context: context,
      builder: (context) => VideoOverlay(activeVideoEpisode: episode),
    );
  }

  void _onPodcastSelected(EpisodeModel podcast, List<EpisodeModel> episodes) {
    if (podcast.contentType == ContentType.youtube) {
      _showVideoOverlay(podcast);
      return;
    }

    if (selectedPodcast?.uuid == podcast.uuid) return;

    setState(() => selectedPodcast = podcast);

    widget.onSelectNew(podcast, Duration.zero, episodes);
  }
}
