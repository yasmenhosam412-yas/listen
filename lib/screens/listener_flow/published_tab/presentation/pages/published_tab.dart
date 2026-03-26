import 'dart:async';

import 'package:easy_localization/easy_localization.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:liste/core/utils/bloc_enum.dart';
import 'package:liste/core/utils/enums.dart';
import 'package:liste/core/utils/paddings.dart';
import 'package:liste/core/widgets/custom_elevated_button.dart';
import 'package:liste/screens/listener_flow/published_tab/presentation/manager/publish_event.dart';
import 'package:liste/screens/listener_flow/user_home_tab/data/models/popular_content_model.dart';
import 'package:liste/screens/listener_flow/user_home_tab/presentation/screens/widgets/grid_shimmer.dart';
import 'package:liste/screens/listener_flow/user_home_tab/presentation/screens/widgets/podcast_content.dart';

import '../../../../../core/global/audio_player.dart';
import '../../../../../core/utils/app_colors.dart';
import '../../../../../core/utils/app_text_styles.dart';
import '../../../../../core/utils/app_texts.dart';
import '../../../user_fav_tab/presentation/controller/fav_bloc.dart';
import '../../../user_fav_tab/presentation/controller/fav_state.dart';
import '../../../user_home_tab/presentation/controller/home_bloc.dart';
import '../../../user_home_tab/presentation/controller/home_event.dart';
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
  bool isPlaying = false;
  Timer? _progressSaveTimer;

  EpisodeModel? selectedPodcast;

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
    context.locale;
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

            final Map<String, List<EpisodeModel>>
            representativeEpisodesByCategory = {};
            final Map<String, List<EpisodeModel>> seriesEpisodesMap = {};

            for (var item in state.publishedPodcasts) {
              final firstEpisode = item.episodes.isNotEmpty
                  ? item.episodes.first
                  : null;
              final representative = EpisodeModel(
                uuid: firstEpisode?.uuid ?? item.uuid,
                title: item.name,
                description: item.description,
                audioUrl: firstEpisode?.audioUrl ?? "",
                imageUrl: item.imageUrl,
                userId: firstEpisode?.userId ?? item.uuid,
                rating: item.avgRating,
              );

              seriesEpisodesMap[representative.uuid] = item.episodes;

              final categories = item.genres
                  .where((g) => g.isNotEmpty)
                  .toList();
              if (categories.isEmpty)
                categories.add(ListeningCategory.podcasts.name);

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
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 12,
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
                                context.read<PublishBloc>().add(
                                  StaticsEvent(
                                    userId: podcast.userId ?? "",
                                    uuid: podcast.uuid,
                                    field: "viewers",
                                  ),
                                );
                              }
                            },
                            favUUIDS: favState.favListUUIDS,
                            getAllEpisodesFor: (e) =>
                                seriesEpisodesMap[e.uuid] ?? [e],
                            isPublished: true,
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
    _progressSaveTimer?.cancel();
    final homeBloc = context.read<HomeBloc>();

    if (selectedPodcast == podcast) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).hideCurrentSnackBar();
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
    } else {
      await GlobalAudioPlayer.instance.setUrl(podcast.audioUrl);
      setState(() {
        selectedPodcast = podcast;
        isPlaying = true;
      });
      widget.onSelectNew(podcast, Duration.zero, episodes);
    }

    final userId = FirebaseAuth.instance.currentUser?.uid ?? '';
    if (userId.isNotEmpty) {
      final position = await GlobalAudioPlayer.instance.getPosition();
      homeBloc.add(
        SaveLastListenEvent(
          episodeModel: podcast,
          uid: userId,
          progress: position,
        ),
      );
    }
  }
}
