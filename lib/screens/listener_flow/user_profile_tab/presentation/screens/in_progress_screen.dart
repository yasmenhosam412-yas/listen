import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:liste/core/utils/app_colors.dart';
import 'package:liste/core/utils/app_texts.dart';
import 'package:liste/core/utils/bloc_enum.dart';
import 'package:liste/core/utils/toasts.dart';
import 'package:liste/screens/listener_flow/user_home_tab/data/models/popular_content_model.dart';
import 'package:liste/screens/listener_flow/user_home_tab/presentation/screens/widgets/home_page_theme.dart';
import 'package:shimmer/shimmer.dart';

import '../controllers/profile_bloc.dart';
import '../controllers/profile_event.dart';
import '../controllers/profile_state.dart';
import '../widgets/podacst_progress_item.dart';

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

  Future<void> _confirmClearAll() async {
    final shouldClear = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: HomePageTheme.surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(
          AppTexts.clearAllProgress,
          style: TextStyle(
            fontWeight: FontWeight.w800,
            color: HomePageTheme.inkPrimary,
          ),
        ),
        content: Text(
          AppTexts.clearProgressConfirmation,
          style: TextStyle(color: HomePageTheme.inkMuted, height: 1.35),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(
              AppTexts.cancel,
              style: TextStyle(color: HomePageTheme.inkMuted),
            ),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(
              AppTexts.delete,
              style: const TextStyle(
                color: Colors.redAccent,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );

    if (shouldClear != true || !mounted) return;
    context.read<ProfileBloc>().add(ClearProgressesEvent());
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
                  _InProgressHeader(onClear: _confirmClearAll),
                  Expanded(
                    child: BlocConsumer<ProfileBloc, ProfileState>(
                      listenWhen: (previous, current) =>
                          previous.error != current.error,
                      listener: (context, state) {
                        if (state.error != null && state.error!.isNotEmpty) {
                          Toasts.displayToast(state.error!);
                        }
                      },
                      builder: (context, state) {
                        if (state.progressState == RequestState.loading) {
                          return const _InProgressShimmerList();
                        }

                        final progressList = state.userProgressModel;
                        if (progressList == null || progressList.isEmpty) {
                          return const _InProgressEmpty();
                        }

                        return Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Padding(
                              padding: const EdgeInsets.fromLTRB(20, 4, 20, 8),
                              child: Text(
                                AppTexts.continueListening,
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                  color: HomePageTheme.inkMuted,
                                ),
                              ),
                            ),
                            Expanded(
                              child: RefreshIndicator(
                                color: AppColors.primary2,
                                onRefresh: () async {
                                  context.read<ProfileBloc>().add(
                                    GetUserProgressEvent(),
                                  );
                                },
                                child: ListView.builder(
                                  physics: const BouncingScrollPhysics(
                                    parent: AlwaysScrollableScrollPhysics(),
                                  ),
                                  padding: const EdgeInsets.only(
                                    top: 4,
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
                                      isPlaying:
                                          selectedPodcast?.uuid == podcast.uuid,
                                      onSelected: (_, __) {
                                        setState(
                                          () => selectedPodcast = podcast,
                                        );
                                        widget.onSelectNew(
                                          podcast,
                                          episode.progress,
                                        );
                                      },
                                    );
                                  },
                                ),
                              ),
                            ),
                          ],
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

class _InProgressHeader extends StatelessWidget {
  const _InProgressHeader({required this.onClear});

  final VoidCallback onClear;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(8, 4, 8, 8),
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
              AppTexts.inProgress,
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.w800,
                letterSpacing: -0.4,
                color: HomePageTheme.inkPrimary,
              ),
            ),
          ),
          Material(
            color: HomePageTheme.surface,
            borderRadius: BorderRadius.circular(12),
            child: InkWell(
              borderRadius: BorderRadius.circular(12),
              onTap: onClear,
              child: Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: HomePageTheme.hairline),
                ),
                child: Icon(
                  Icons.delete_sweep_rounded,
                  color: HomePageTheme.inkMuted,
                  size: 22,
                ),
              ),
            ),
          ),
          const SizedBox(width: 8),
        ],
      ),
    );
  }
}

class _InProgressEmpty extends StatelessWidget {
  const _InProgressEmpty();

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
                Icons.headphones_rounded,
                size: 40,
                color: AppColors.primary2,
              ),
            ),
            const SizedBox(height: 20),
            Text(
              AppTexts.noInProgressEpisodes,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: HomePageTheme.inkPrimary,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              AppTexts.continueListening,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 13,
                height: 1.35,
                color: HomePageTheme.inkMuted,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _InProgressShimmerList extends StatelessWidget {
  const _InProgressShimmerList();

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
