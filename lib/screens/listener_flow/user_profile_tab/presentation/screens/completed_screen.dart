import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:liste/core/utils/app_colors.dart';
import 'package:liste/core/utils/app_texts.dart';
import 'package:liste/core/utils/bloc_enum.dart';
import 'package:liste/screens/listener_flow/user_home_tab/data/models/popular_content_model.dart';
import 'package:liste/screens/listener_flow/user_home_tab/presentation/screens/widgets/home_page_theme.dart';
import 'package:shimmer/shimmer.dart';

import '../controllers/profile_bloc.dart';
import '../controllers/profile_event.dart';
import '../controllers/profile_state.dart';
import '../widgets/podacst_progress_item.dart';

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
    context.read<ProfileBloc>().add(const GetUserCompletedEvent());
  }

  @override
  Widget build(BuildContext context) {
    return Theme(
      data: HomePageTheme.pageTheme(context),
      child: Scaffold(
        backgroundColor: HomePageTheme.canvas,
        body: Stack(
          children: [
            Positioned(
              top: -90,
              right: -50,
              child: IgnorePointer(
                child: Container(
                  width: 220,
                  height: 220,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: RadialGradient(
                      colors: [
                        AppColors.primary.withValues(
                          alpha: HomePageTheme.isDark ? 0.2 : 0.14,
                        ),
                        Colors.transparent,
                      ],
                    ),
                  ),
                ),
              ),
            ),
            SafeArea(
              top: false,
              bottom: true,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const _CompletedHeader(),
                  Expanded(
                    child: BlocBuilder<ProfileBloc, ProfileState>(
                      buildWhen: (previous, current) =>
                          previous.completedState != current.completedState ||
                          previous.userCompltedModel !=
                              current.userCompltedModel,
                      builder: (context, state) {
                        if (state.completedState == RequestState.loading) {
                          return const _CompletedShimmerList();
                        }

                        final progressList = state.userCompltedModel;
                        if (progressList == null || progressList.isEmpty) {
                          return const _CompletedEmpty();
                        }

                        return RefreshIndicator(
                          color: AppColors.primary2,
                          onRefresh: () async {
                            context.read<ProfileBloc>().add(
                              const GetUserCompletedEvent(),
                            );
                          },
                          child: ListView.builder(
                            physics: const BouncingScrollPhysics(
                              parent: AlwaysScrollableScrollPhysics(),
                            ),
                            padding: const EdgeInsets.only(
                              top: 8,
                              bottom: 28,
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
                                description: '',
                              );
                              return PodcastProgressItem(
                                podcast: podcast,
                                progress: episode.progress,
                                completed: true,
                                isPlaying:
                                    selectedPodcast?.uuid == podcast.uuid,
                                onSelected: (_, __) {
                                  setState(() => selectedPodcast = podcast);
                                  widget.onSelectNew(
                                    podcast,
                                    episode.progress,
                                  );
                                },
                              );
                            },
                          ),
                        );
                      },
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CompletedHeader extends StatelessWidget {
  const _CompletedHeader();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(8, 4, 16, 8),
      child: Row(
        children: [
          IconButton(
            onPressed: () => Navigator.pop(context),
            icon: Icon(
              Icons.arrow_back_rounded,
              color: HomePageTheme.inkPrimary,
            ),
          ),
          const SizedBox(width: 4),
          Expanded(
            child: Text(
              AppTexts.completed,
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.w800,
                letterSpacing: -0.4,
                color: HomePageTheme.inkPrimary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _CompletedEmpty extends StatelessWidget {
  const _CompletedEmpty();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 88,
              height: 88,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: LinearGradient(
                  colors: [
                    AppColors.primary.withValues(alpha: 0.18),
                    AppColors.primary2.withValues(alpha: 0.1),
                  ],
                ),
              ),
              child: const Icon(
                Icons.check_circle_outline_rounded,
                size: 40,
                color: AppColors.primary2,
              ),
            ),
            const SizedBox(height: 20),
            Text(
              AppTexts.noCompletedEpisodes,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: HomePageTheme.inkPrimary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CompletedShimmerList extends StatelessWidget {
  const _CompletedShimmerList();

  @override
  Widget build(BuildContext context) {
    final base = HomePageTheme.isDark
        ? const Color(0xFF1E293B)
        : const Color(0xFFE2E8F0);
    final highlight = HomePageTheme.isDark
        ? const Color(0xFF334155)
        : const Color(0xFFF8FAFC);

    return ListView.builder(
      padding: const EdgeInsets.symmetric(vertical: 8),
      itemCount: 6,
      itemBuilder: (_, __) {
        return Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
          child: Shimmer.fromColors(
            baseColor: base,
            highlightColor: highlight,
            child: Container(
              height: 96,
              decoration: BoxDecoration(
                color: HomePageTheme.surface,
                borderRadius: BorderRadius.circular(18),
              ),
            ),
          ),
        );
      },
    );
  }
}
