import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:liste/core/utils/app_images.dart';
import 'package:liste/core/utils/bloc_enum.dart';
import 'package:liste/screens/listener_flow/user_fav_tab/presentation/controller/fav_bloc.dart';
import 'package:liste/screens/listener_flow/user_fav_tab/presentation/controller/fav_event.dart';
import 'package:liste/screens/listener_flow/user_fav_tab/presentation/controller/fav_state.dart';
import 'package:liste/screens/listener_flow/user_home_tab/data/models/popular_content_model.dart';
import 'package:liste/screens/listener_flow/user_home_tab/presentation/screens/widgets/grid_shimmer.dart';
import 'package:youtube_player_flutter/youtube_player_flutter.dart';
import '../../../../../core/utils/app_colors.dart';
import '../../../../../core/utils/app_text_styles.dart';
import '../../../../../core/utils/app_texts.dart';
import '../../../../../core/utils/enums.dart';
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

class _FavScreenState extends State<FavScreen> with SingleTickerProviderStateMixin {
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
    context.locale;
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
          labelStyle: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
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
            return ep.source != "Published" && !ep.uuid.startsWith("quran");
          }).toList();

          final published = allFavs.where((item) {
            final ep = _mapToEpisode(item, _mapToSeries(item));
            return ep.source == "Published";
          }).toList();

          final quranItems = allFavs.where((item) {
            final ep = _mapToEpisode(item, _mapToSeries(item));
            return ep.uuid.startsWith("quran");
          }).toList();

          return TabBarView(
            controller: _mainTabController,
            children: [
              _buildFavGrid(podcasts, state.favListUUIDS),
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

    return DefaultTabController(
      length: 4,
      child: Column(
        children: [
          TabBar(
            isScrollable: true,
            labelColor: AppColors.primary2,
            unselectedLabelColor: Colors.grey,
            indicatorColor: AppColors.primary2,
            indicatorWeight: 2,
            labelStyle: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
            tabs: const [
              Tab(text: "All"),
              Tab(text: "Audio"),
              Tab(text: "Video"),
              Tab(text: "YouTube"),
            ],
          ),
          Expanded(
            child: TabBarView(
              children: [
                _buildPublishedContent(items, favUUIDs),
                _buildPublishedContent(
                  items.where((item) {
                    final ep = _mapToEpisode(item, _mapToSeries(item));
                    return ep.contentType == ContentType.audio;
                  }).toList(),
                  favUUIDs,
                ),
                _buildPublishedContent(
                  items.where((item) {
                    final ep = _mapToEpisode(item, _mapToSeries(item));
                    return ep.contentType == ContentType.video;
                  }).toList(),
                  favUUIDs,
                ),
                _buildPublishedContent(
                  items.where((item) {
                    final ep = _mapToEpisode(item, _mapToSeries(item));
                    return ep.contentType == ContentType.youtube;
                  }).toList(),
                  favUUIDs,
                ),
              ],
            ),
          ),
        ],
      ),
    );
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

        if (episode.contentType == ContentType.youtube) {
          return YoutubeFavWidget(
            episode: episode,
            onDelete: () {
              context.read<FavBloc>().add(
                ToggleFavEvent(episode: episode, podcastSerisec: favItem.podcastSeries),
              );
            },
          );
        }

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
                  borderRadius: const BorderRadius.horizontal(left: Radius.circular(16)),
                  child: Image.network(
                    episode.imageUrl,
                    width: 110,
                    height: 110,
                    fit: BoxFit.cover,
                  ),
                ),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.all(12.0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          episode.title,
                          style: AppTextStyles.font14Black.copyWith(fontWeight: FontWeight.bold),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 4),
                        Text(
                          episode.description,
                          style: AppTextStyles.font14Black.copyWith(fontSize: 11, color: Colors.grey),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const Spacer(),
                        Row(
                          children: [
                            Icon(
                              episode.contentType == ContentType.audio ? Icons.mic : Icons.videocam,
                              size: 14,
                              color: AppColors.primary2,
                            ),
                            const SizedBox(width: 4),
                            Text(
                              episode.contentType.name.toUpperCase(),
                              style: TextStyle(fontSize: 10, color: AppColors.primary2, fontWeight: FontWeight.bold),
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
                      ToggleFavEvent(episode: episode, podcastSerisec: favItem.podcastSeries),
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

  Widget _buildFavGrid(List<dynamic> items, List<String> favUUIDs, {bool hideEpisodes = false}) {
    if (items.isEmpty) return _buildEmptyState();

    return Padding(
      padding: const EdgeInsets.all(10.0),
      child: GridView.builder(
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
            onSelected: (podcast) {
              _onPodcastSelected(podcast, favItem.podcastSeries);
            },
            podcastSelected: selectedPodcast ?? episode,
            favUUIDS: favUUIDs,
            podcastSeriesModel: series,
            hideEpisodes: hideEpisodes,
          );
        },
      ),
    );
  }

  Widget _buildEmptyState() {
    return Padding(
      padding: const EdgeInsets.all(8.0),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Image.asset(AppImages.doubleTab, width: 150, height: 150),
          Center(
            child: Text(
              AppTexts.noFavYet,
              style: AppTextStyles.font14Black.copyWith(
                fontSize: 16,
                color: Colors.grey,
                height: 1.8,
              ),
              textAlign: TextAlign.center,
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

  EpisodeModel _mapToEpisode(dynamic favItem, PodcastSeriesModel series) {
    final foundEpisode = favItem.podcastSeries.cast<EpisodeModel?>().firstWhere(
      (e) => e?.uuid == favItem.uuid,
      orElse: () => null,
    );

    EpisodeModel ep = foundEpisode ?? EpisodeModel(
      uuid: favItem.uuid,
      title: favItem.subtitle,
      description: favItem.description,
      mediaUrl: favItem.audioUrl,
      imageUrl: favItem.imageUrl,
      rating: series.avgRating,
      source: favItem.podcastSeries.isNotEmpty ? favItem.podcastSeries.first.source : null,
      contentType: (favItem.audioUrl.contains("youtube.com") || favItem.audioUrl.contains("youtu.be"))
          ? ContentType.youtube 
          : ContentType.audio,
    );

    if (ep.contentType != ContentType.youtube && (ep.mediaUrl.contains("youtube.com") || ep.mediaUrl.contains("youtu.be"))) {
       ep = EpisodeModel(
          uuid: ep.uuid,
          title: ep.title,
          description: ep.description,
          mediaUrl: ep.mediaUrl,
          imageUrl: ep.imageUrl,
          rating: ep.rating,
          source: ep.source,
          contentType: ContentType.youtube,
       );
    }
    return ep;
  }

  void _onPodcastSelected(EpisodeModel podcast, List<EpisodeModel> episodes) {
    if (selectedPodcast?.uuid == podcast.uuid) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: AppColors.primary,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          content: Row(
            children: [
              const Icon(Icons.info_outline, color: Colors.white),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  AppTexts.alreadyPlaying,
                  style: AppTextStyles.font14White.copyWith(fontSize: 12),
                ),
              ),
            ],
          ),
          duration: const Duration(seconds: 3),
        ),
      );
      return;
    }

    setState(() {
      selectedPodcast = podcast;
    });
    widget.onSelectNew(podcast, Duration.zero, episodes);
  }
}

class YoutubeFavWidget extends StatefulWidget {
  final EpisodeModel episode;
  final VoidCallback onDelete;

  const YoutubeFavWidget({super.key, required this.episode, required this.onDelete});

  @override
  State<YoutubeFavWidget> createState() => _YoutubeFavWidgetState();
}

class _YoutubeFavWidgetState extends State<YoutubeFavWidget> {
  late YoutubePlayerController _controller;

  @override
  void initState() {
    super.initState();
    final videoId = YoutubePlayer.convertUrlToId(widget.episode.mediaUrl);
    _controller = YoutubePlayerController(
      initialVideoId: videoId ?? '',
      flags: const YoutubePlayerFlags(autoPlay: false, mute: false),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 24),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.1),
            blurRadius: 15,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Stack(
            children: [
              ClipRRect(
                borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
                child: YoutubePlayer(
                  controller: _controller,
                  showVideoProgressIndicator: true,
                  progressIndicatorColor: AppColors.primary2,
                ),
              ),
              Positioned(
                top: 8,
                right: 8,
                child: CircleAvatar(
                  backgroundColor: Colors.white.withValues(alpha: 0.8),
                  child: IconButton(
                    onPressed: widget.onDelete,
                    icon: const Icon(Icons.favorite, color: Colors.red, size: 20),
                  ),
                ),
              ),
            ],
          ),
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  widget.episode.title,
                  style: AppTextStyles.font16Black.copyWith(fontWeight: FontWeight.bold),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 8),
                Text(
                  widget.episode.description,
                  style: AppTextStyles.font14Black.copyWith(fontSize: 13, color: Colors.grey.shade600),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
