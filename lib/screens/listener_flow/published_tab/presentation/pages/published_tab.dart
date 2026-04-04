import 'dart:async';

import 'package:audio_service/audio_service.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:liste/core/global/podcast_cache_manager.dart';
import 'package:liste/core/utils/bloc_enum.dart';
import 'package:liste/core/utils/enums.dart';
import 'package:liste/core/utils/paddings.dart';
import 'package:liste/core/widgets/custom_elevated_button.dart';
import 'package:liste/screens/listener_flow/published_tab/presentation/manager/publish_event.dart';
import 'package:liste/screens/listener_flow/user_home_tab/data/models/popular_content_model.dart';
import 'package:liste/screens/listener_flow/user_home_tab/presentation/screens/widgets/grid_shimmer.dart';
import 'package:liste/screens/listener_flow/user_home_tab/presentation/screens/widgets/podcast_content.dart';

import '../../../../../core/utils/app_colors.dart';
import '../../../../../core/utils/app_text_styles.dart';
import '../../../../../core/utils/app_texts.dart';
import '../../../../../main.dart';
import '../../../user_fav_tab/presentation/controller/fav_bloc.dart';
import '../../../user_fav_tab/presentation/controller/fav_state.dart';
import '../manager/publish_bloc.dart';
import '../manager/publish_state.dart';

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

            final Map<String, List<EpisodeModel>> representativeEpisodesByCategory = {};
            final Map<String, List<EpisodeModel>> seriesEpisodesMap = {};

            for (var item in state.publishedPodcasts) {
              final firstEpisode = item.episodes.isNotEmpty ? item.episodes.first : null;
              final representative = EpisodeModel(
                uuid: item.uuid,
                title: item.name,
                description: item.description,
                audioUrl: firstEpisode?.audioUrl ?? "",
                imageUrl: item.imageUrl,
                userId: firstEpisode?.userId ?? item.uuid,
                rating: item.avgRating,
              );

              seriesEpisodesMap[item.uuid] = item.episodes;
              
              for (var ep in item.episodes) {
                seriesEpisodesMap[ep.uuid] = item.episodes;
              }

              final categories = item.genres.where((g) => g.isNotEmpty).toList();
              if (categories.isEmpty) {
                categories.add(ListeningCategory.podcasts.name);
              }

              for (var category in categories) {
                representativeEpisodesByCategory
                    .putIfAbsent(category, () => [])
                    .add(representative);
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
                    itemCount: representativeEpisodesByCategory.length,
                    itemBuilder: (context, index) {
                      final categoryKey = representativeEpisodesByCategory.keys
                          .elementAt(index);
                      final episodes =
                          representativeEpisodesByCategory[categoryKey]!;
                      final displayName = _getCategoryDisplayName(categoryKey);

                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            displayName,
                            style: AppTextStyles.font16Black.copyWith(
                              fontWeight: FontWeight.bold,
                              fontSize: 18,
                            ),
                          ),
                          const SizedBox(height: 12),
                          PodcastContentSingle(
                            episodes: episodes,
                            onSelected: (podcast) {
                              if (podcast.audioUrl.isNotEmpty) {
                                _onPodcastSelected(
                                  podcast,
                                  seriesEpisodesMap[podcast.uuid] ?? [],
                                );
                              }
                            },
                            favUUIDS: favState.favListUUIDS,
                            getAllEpisodesFor: (e) =>
                                seriesEpisodesMap[e.uuid] ?? [],
                            isPublished: true, podcastSeriesModel: null,
                          ),
                          const SizedBox(height: 24),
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

  Future<void> _onPodcastSelected(
    EpisodeModel podcast,
    List<EpisodeModel> episodes,
  ) async {
    final mediaItem = audioHandler.mediaItem.value;
    if (mediaItem?.extras?['uuid'] == podcast.uuid) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: AppColors.primary,
          content: Text(AppTexts.alreadyPlaying),
          duration: const Duration(seconds: 2),
        ),
      );
      return;
    }

    final progress = await PodcastProgressStore().getProgress(podcast.uuid);
    
    await audioHandler.updateMediaItem(
      MediaItem(
        id: podcast.audioUrl,
        title: podcast.title,
        artUri: Uri.parse(podcast.imageUrl),
        displayDescription: podcast.description,
        extras: {
          'uuid': podcast.uuid,
          'userId': podcast.userId,
          'progress': progress?.inSeconds ?? 0,
        },
      ),
    );
    
    audioHandler.play();
    widget.onSelectNew(podcast, progress ?? Duration.zero, episodes);
  }
}
