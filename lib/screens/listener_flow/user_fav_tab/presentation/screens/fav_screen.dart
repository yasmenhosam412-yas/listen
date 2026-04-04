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
import '../../../../../core/utils/app_colors.dart';
import '../../../../../core/utils/app_text_styles.dart';
import '../../../../../core/utils/app_texts.dart';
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

class _FavScreenState extends State<FavScreen> {
  EpisodeModel? selectedPodcast;

  @override
  void initState() {
    super.initState();
    context.read<FavBloc>().add(GetAllFav());
  }

  @override
  Widget build(BuildContext context) {
    context.locale;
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

          return Padding(
            padding: EdgeInsets.fromLTRB(
              10,
              10,
              10,
              100 + MediaQuery.of(context).padding.bottom,
            ),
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
                
                final podcastSeriesModel = PodcastSeriesModel(
                  uuid: favItem.uuid,
                  name: favItem.subtitle,
                  description: favItem.description,
                  imageUrl: favItem.imageUrl,
                  episodes: favItem.podcastSeries,
                  genres: const [],
                  popularityRank: '0',
                );

                final episode = EpisodeModel(
                  uuid: favItem.uuid,
                  title: favItem.subtitle,
                  description: favItem.description,
                  audioUrl: favItem.audioUrl,
                  imageUrl: favItem.imageUrl,
                  rating: podcastSeriesModel.avgRating,
                );

                return PodcastGridItem(
                  podcast: episode,
                  allEpisodes: favItem.podcastSeries,
                  podcastSeriesUuid: favItem.uuid,
                  onSelected: (podcast) {
                    _onPodcastSelected(podcast, favItem.podcastSeries);
                  },
                  podcastSelected: selectedPodcast ?? episode,
                  favUUIDS: state.favListUUIDS,
                  podcastSeriesModel: podcastSeriesModel,
                );
              },
            ),
          );
        },
      ),
    );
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
