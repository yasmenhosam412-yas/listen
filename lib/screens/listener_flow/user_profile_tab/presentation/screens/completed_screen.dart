import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:liste/core/utils/app_text_styles.dart';
import 'package:liste/core/utils/app_texts.dart';
import 'package:liste/core/utils/bloc_enum.dart';
import '../../../user_fav_tab/presentation/controller/fav_bloc.dart';
import '../../../user_fav_tab/presentation/controller/fav_state.dart';
import '../controllers/profile_bloc.dart';
import '../controllers/profile_event.dart';
import '../controllers/profile_state.dart';
import '../widgets/podacst_progress_item.dart';
import '../widgets/shimmer_one.dart';
import 'package:liste/screens/listener_flow/user_home_tab/data/models/popular_content_model.dart';

class CompletedScreen extends StatefulWidget {
  final Function(EpisodeModel episode, int duration) onSelectNew;

  const CompletedScreen({super.key, required this.onSelectNew});

  @override
  State<CompletedScreen> createState() => _CompletedScreenState();
}

class _CompletedScreenState extends State<CompletedScreen> {
  EpisodeModel? selectedPodcast;

  @override
  void initState() {
    super.initState();
    context.read<ProfileBloc>().add(GetUserCompletedEvent());
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: AppBar(
        toolbarHeight: 100,
        surfaceTintColor: Colors.transparent,
        backgroundColor: theme.appBarTheme.backgroundColor,
        centerTitle: true,
        title: Text(
          AppTexts.completed, 
          style: (isDark ? AppTextStyles.font14White : AppTextStyles.font16Black).copyWith(fontSize: 18, fontWeight: FontWeight.bold),
        ),
        leading: Padding(
          padding: const EdgeInsets.all(8.0),
          child: GestureDetector(
            onTap: () => Navigator.pop(context),
            child: CircleAvatar(
              backgroundColor: isDark ? Colors.grey.shade800 : Colors.grey,
              child: const Icon(Icons.clear, color: Colors.white),
            ),
          ),
        ),
      ),
      body: BlocBuilder<ProfileBloc, ProfileState>(
        builder: (context, state) {
          if (state.progressState == RequestState.loading) {
            return ListView.builder(
              itemCount: 5,
              itemBuilder: (_, __) => const PodcastProgressShimmerItem(),
            );
          }

          final progressList = state.userCompltedModel;
          if (progressList == null || progressList.isEmpty) {
            return Center(
              child: Text(
                AppTexts.noCompletedEpisodes,
                style: (isDark ? AppTextStyles.font14White : AppTextStyles.font16Black),
              ),
            );
          }

          return BlocBuilder<FavBloc, FavState>(
            builder: (context, favState) {
              return Padding(
                padding: const EdgeInsets.all(8.0),
                child: GridView.builder(
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 1,
                    childAspectRatio: 1.18,
                    mainAxisSpacing: 8,
                  ),
                  itemCount: progressList.length,
                  itemBuilder: (_, index) {
                    final episode = progressList[index];
                    final podcast = EpisodeModel(
                      uuid: episode.uuid,
                      title: episode.title.replaceAll(
                        RegExp(r'<[^>]*>|&[^;]+;'),
                        ' ',
                      ),
                      mediaUrl: episode.audioUrl,
                      imageUrl: episode.imageUrl,
                      description: "",
                    );
                    return PodcastProgressItem(
                      podcast: podcast,
                      progress: episode.progress,
                      onSelected: (_, __) =>
                          widget.onSelectNew(podcast, episode.progress),
                      isPlaying: selectedPodcast?.uuid == podcast.uuid,
                    );
                  },
                ),
              );
            },
          );
        },
      ),
    );
  }
}
