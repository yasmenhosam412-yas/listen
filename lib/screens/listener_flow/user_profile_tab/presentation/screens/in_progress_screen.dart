import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:liste/core/utils/app_text_styles.dart';
import 'package:liste/core/utils/app_texts.dart';
import 'package:liste/core/utils/bloc_enum.dart';
import 'package:liste/core/utils/toasts.dart';
import '../../../user_fav_tab/presentation/controller/fav_bloc.dart';
import '../../../user_fav_tab/presentation/controller/fav_state.dart';
import '../controllers/profile_bloc.dart';
import '../controllers/profile_event.dart';
import '../controllers/profile_state.dart';
import '../widgets/podacst_progress_item.dart';
import '../widgets/shimmer_one.dart';
import 'package:liste/screens/listener_flow/user_home_tab/data/models/popular_content_model.dart';

class InProgressScreen extends StatefulWidget {
  final Function(EpisodeModel episode, int duration) onSelectNew;

  const InProgressScreen({super.key, required this.onSelectNew});

  @override
  State<InProgressScreen> createState() => _InProgressScreenState();
}

class _InProgressScreenState extends State<InProgressScreen> {
  EpisodeModel? selectedPodcast;

  @override
  void initState() {
    super.initState();
    context.read<ProfileBloc>().add(GetUserProgressEvent());
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: AppBar(
        surfaceTintColor: Colors.transparent,
        toolbarHeight: 100,
        backgroundColor: theme.appBarTheme.backgroundColor,
        centerTitle: true,
        title: Text(
          AppTexts.inProgress, 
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
        actions: [
          IconButton(
            onPressed: () {
              showDialog(
                context: context,
                builder: (context) {
                  return AlertDialog(
                    backgroundColor: theme.dialogTheme.backgroundColor,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                    title: Text(
                      AppTexts.clearAllProgress,
                      style: TextStyle(fontWeight: FontWeight.bold, color: isDark ? Colors.white : Colors.black),
                    ),
                    content: Text(
                      AppTexts.clearProgressConfirmation,
                      style: TextStyle(color: isDark ? Colors.white70 : Colors.black54),
                    ),
                    actions: [
                      TextButton(
                        onPressed: () {
                          Navigator.pop(context);
                        },
                        child: Text(AppTexts.cancel, style: (isDark ? AppTextStyles.font14White : AppTextStyles.font16Black)),
                      ),
                      BlocConsumer<ProfileBloc, ProfileState>(
                        listener: (context, state) {
                          if (state.clearState == RequestState.loaded) {
                            Navigator.pop(context);
                          }
                          if(state.error != null){
                            Toasts.displayToast(state.error ?? "");
                          }
                        },
                        builder: (context, state) {
                          return ElevatedButton(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.red,
                            ),
                            onPressed: () {
                              context.read<ProfileBloc>().add(
                                ClearProgressesEvent(),
                              );
                              Navigator.pop(context);
                            },
                            child: Text(
                              AppTexts.delete,
                              style: AppTextStyles.font16Black.copyWith(
                                color: Colors.white,
                              ),
                            ),
                          );
                        },
                      ),
                    ],
                  );
                },
              );
            },
            icon: Icon(Icons.cleaning_services, color: isDark ? Colors.white : Colors.black),
          ),
        ],
      ),
      body: BlocBuilder<ProfileBloc, ProfileState>(
        builder: (context, state) {
          if (state.progressState == RequestState.loading) {
            return ListView.builder(
              itemCount: 5,
              itemBuilder: (_, __) => const PodcastProgressShimmerItem(),
            );
          }

          final progressList = state.userProgressModel;
          if (progressList == null || progressList.isEmpty) {
            return Center(
              child: Text(
                AppTexts.noInProgressEpisodes,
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
