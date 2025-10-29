import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:liste/core/utils/app_images.dart';
import 'package:liste/core/utils/bloc_enum.dart';
import 'package:liste/screens/listener_flow/user_fav_tab/presentation/controller/fav_bloc.dart';
import 'package:liste/screens/listener_flow/user_fav_tab/presentation/controller/fav_event.dart';
import 'package:liste/screens/listener_flow/user_fav_tab/presentation/controller/fav_state.dart';
import 'package:liste/screens/listener_flow/user_home_tab/data/models/popular_content_model.dart';
import 'package:liste/screens/listener_flow/user_home_tab/presentation/screens/widgets/grid_shimmer.dart';
import '../../../../../core/global/audio_player.dart';
import '../../../../../core/global/podcast_cache_manager.dart';
import '../../../../../core/utils/app_colors.dart';
import '../../../../../core/utils/app_text_styles.dart';
import '../../../../../core/utils/app_texts.dart';
import '../../../user_home_tab/presentation/controller/home_bloc.dart';
import '../../../user_home_tab/presentation/controller/home_event.dart';
import '../../../user_home_tab/presentation/screens/podcast_item.dart';

class FavScreen extends StatefulWidget {
  final Function(EpisodeModel episode,int progress) onSelectNew;

  const FavScreen({super.key, required this.onSelectNew});

  @override
  State<FavScreen> createState() => _FavScreenState();
}

class _FavScreenState extends State<FavScreen> {
  bool isPlaying = false;
  Timer? _progressSaveTimer;

  EpisodeModel? selectedPodcast;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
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
            return Padding(
              padding: const EdgeInsets.all(8.0),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Image.asset(AppImages.double_tab, width: 150, height: 150),
                  Center(
                    child: Text(
                      "No favorites yet. Double Click on Any Podcast to add it to favorites",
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

          return Padding(
            padding: const EdgeInsets.all(10.0),
            child: GridView.builder(
              itemCount: state.favListEoisodes.length,
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                mainAxisSpacing: 10,
                crossAxisSpacing: 10,
                childAspectRatio: 0.8,
              ),
              itemBuilder: (context, index) {
                final favItem = state.favListEoisodes[index];
                final episode = EpisodeModel(
                  uuid: favItem.uuid,
                  title: favItem.subtitle,
                  description: favItem.subtitle,
                  audioUrl: favItem.audioUrl,
                  imageUrl: favItem.imageUrl,
                );
                return PodcastGridItem(
                  podcast: episode,
                  allEpisodes: favItem.podcastSeries,
                  onSelected: _onPodcastSelected,
                  podcastSelected: episode,
                  favUUIDS: state.favListUUIDS,
                );
              },
            ),
          );
        },
      ),
    );
  }

  Future<void> _onPodcastSelected(EpisodeModel podcast) async {
    _progressSaveTimer?.cancel();
    final cache = PodcastCacheManager();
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
      final savedProgress = await cache.getProgress(podcast.uuid);

      if (savedProgress != null) {
        await GlobalAudioPlayer.instance.seek(savedProgress);
      }

      GlobalAudioPlayer.instance.play();
      setState(() {
        selectedPodcast = podcast;
        isPlaying = true;
      });

      widget.onSelectNew(podcast,0);

      _startProgressTimer(podcast, cache);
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

  void _startProgressTimer(EpisodeModel podcast, PodcastCacheManager cache) {
    _progressSaveTimer?.cancel();
    _progressSaveTimer = Timer.periodic(const Duration(seconds: 5), (
      timer,
    ) async {
      final position = await GlobalAudioPlayer.instance.getPosition();
      await cache.saveProgress(podcast.uuid, position);
    });
  }
}
