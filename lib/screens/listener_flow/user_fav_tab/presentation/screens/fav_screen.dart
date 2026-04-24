import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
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
    context.locale;
    final theme = Theme.of(context);

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: AppBar(
        toolbarHeight: 50,
        backgroundColor: theme.scaffoldBackgroundColor,
        elevation: 0,
        automaticallyImplyLeading: false,
        centerTitle: false,
        bottom: TabBar(
          controller: _mainTabController,
          labelColor: Colors.white,
          unselectedLabelColor: Colors.grey,
          indicatorSize: TabBarIndicatorSize.label,
          dividerColor: Colors.transparent,
          indicator: BoxDecoration(
            borderRadius: BorderRadius.circular(50),
            color: AppColors.primary2,
          ),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          labelStyle: const TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: 13,
          ),
          tabs: [
            Tab(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 10),
                child: Text(AppTexts.podcasts),
              ),
            ),
            Tab(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 10),
                child: Text(AppTexts.published),
              ),
            ),
            Tab(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 10),
                child: Text(AppTexts.quran),
              ),
            ),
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
            return ep.source != "Published" &&
                !ep.uuid.startsWith("quran") &&
                ep.source != "RSS";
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
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 100),
      itemCount: items.length,
      itemBuilder: (context, index) {
        final favItem = items[index];
        final series = _mapToSeries(favItem);
        final episode = _mapToEpisode(favItem, series);

        return Container(
          margin: const EdgeInsets.only(bottom: 16),
          decoration: BoxDecoration(
            color: theme.colorScheme.surface,
            borderRadius: BorderRadius.circular(20),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: isDark ? 0.2 : 0.04),
                blurRadius: 15,
                offset: const Offset(0, 8),
              ),
            ],
            border: isDark ? Border.all(color: theme.dividerColor) : null,
          ),
          child: InkWell(
            onTap: () => _onPodcastSelected(episode, favItem.podcastSeries),
            borderRadius: BorderRadius.circular(20),
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Row(
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(16),
                    child: Image.network(
                      episode.imageUrl,
                      width: 85,
                      height: 85,
                      fit: BoxFit.cover,
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          episode.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: (isDark ? AppTextStyles.font14White : AppTextStyles.font14Black).copyWith(
                            fontWeight: FontWeight.w900,
                            fontSize: 16,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          episode.description,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 12,
                            color: isDark ? Colors.white70 : Colors.grey.shade600,
                            height: 1.3,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color: AppColors.primary2.withValues(
                                  alpha: 0.1,
                                ),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Row(
                                children: [
                                  Icon(
                                    episode.contentType == ContentType.audio
                                        ? Icons.mic_rounded
                                        : episode.contentType ==
                                              ContentType.youtube
                                        ? Icons.play_circle_fill
                                        : Icons.videocam_rounded,
                                    size: 12,
                                    color: AppColors.primary2,
                                  ),
                                  const SizedBox(width: 4),
                                  Text(
                                    episode.contentType.name.toUpperCase(),
                                    style: const TextStyle(
                                      fontSize: 9,
                                      fontWeight: FontWeight.w900,
                                      color: AppColors.primary2,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    onPressed: () {
                      context.read<FavBloc>().add(
                        ToggleFavEvent(episode: episode, podcastSerisec: const []),
                      );
                    },
                    icon: const Icon(
                      Icons.favorite_rounded,
                      color: Colors.red,
                      size: 24,
                    ),
                  ),
                ],
              ),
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
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 100),
      itemCount: items.length,
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        mainAxisSpacing: 16,
        crossAxisSpacing: 16,
        childAspectRatio: 0.72,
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
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.favorite_border_rounded,
            size: 80,
            color: isDark ? Colors.grey.shade800 : Colors.grey.shade200,
          ),
          const SizedBox(height: 24),
          Text(
            AppTexts.noFavYet,
            textAlign: TextAlign.center,
            style: (isDark ? AppTextStyles.font14White : AppTextStyles.font14Black).copyWith(
              color: isDark ? Colors.white70 : Colors.grey.shade400,
              fontSize: 16,
              fontWeight: FontWeight.bold,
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
          uuid: favItem.uuid ?? "",
          title: favItem.subtitle ?? "",
          description: favItem.description ?? "",
          mediaUrl: favItem.audioUrl ?? "",
          imageUrl: favItem.imageUrl ?? "",
          rating: 0,
          source: favItem.source,
          contentType:
              (favItem.audioUrl?.contains("youtube") == true ||
                  favItem.audioUrl?.contains("youtu.be") == true)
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
