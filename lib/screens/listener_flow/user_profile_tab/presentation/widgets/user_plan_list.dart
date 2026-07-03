import 'package:flutter/material.dart';
import 'package:liste/core/utils/app_colors.dart';
import 'package:liste/core/utils/app_texts.dart';
import 'package:liste/core/utils/network_image_url_optimizer.dart';
import 'package:liste/core/widgets/compact_cached_image.dart';
import 'package:liste/screens/listener_flow/user_home_tab/presentation/screens/widgets/home_page_theme.dart';
import '../../../user_home_tab/data/models/popular_content_model.dart';
import '../../../user_home_tab/data/models/user_progress_model.dart';
import '../controllers/profile_state.dart';

class UserPlanList extends StatelessWidget {
  final ProfileState state;
  final Function(
    EpisodeModel episode,
    Duration duration,
    List<EpisodeModel> episodes,
  )
  onEpisodeSelected;
  final Function(EpisodeModel? episode) onDeleteTap;

  const UserPlanList({
    super.key,
    required this.state,
    required this.onEpisodeSelected,
    required this.onDeleteTap,
  });

  @override
  Widget build(BuildContext context) {
    return ListView.separated(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: state.userPlan?.length ?? 0,
      separatorBuilder: (_, __) => const SizedBox(height: 10),
      itemBuilder: (context, index) {
        final episode = state.userPlan?[index];
        final progress = state.userProgressModel?.firstWhere(
          (p) => p.uuid == episode?.uuid,
          orElse: () => UserProgressModel(
            uid: '',
            audioUrl: '',
            uuid: '',
            progress: 0,
            imageUrl: '',
            title: '',
          ),
        );

        return Material(
          color: HomePageTheme.surface,
          borderRadius: BorderRadius.circular(16),
          child: InkWell(
            onTap: () => onEpisodeSelected(
              episode ??
                  EpisodeModel(
                    uuid: '',
                    title: '',
                    description: '',
                    mediaUrl: '',
                    imageUrl: '',
                  ),
              Duration.zero,
              state.userPlan ?? [],
            ),
            borderRadius: BorderRadius.circular(16),
            child: Ink(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: HomePageTheme.hairline),
                boxShadow: HomePageTheme.cardShadow,
              ),
              child: Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(12, 12, 4, 12),
                    child: Row(
                      children: [
                        ClipRRect(
                          borderRadius: BorderRadius.circular(12),
                          child: SizedBox(
                            width: 56,
                            height: 56,
                            child: (episode?.imageUrl ?? '').trim().isEmpty
                                ? const ColoredBox(
                                    color: Color(0xFFE8F0F8),
                                    child: Icon(
                                      Icons.podcasts_rounded,
                                      color: AppColors.primary2,
                                    ),
                                  )
                                : CompactCachedImage(
                                    imageUrl: episode!.imageUrl,
                                    width: 56,
                                    height: 56,
                                    preset: NetworkImagePreset.thumb,
                                    errorWidget: (_) => const ColoredBox(
                                      color: Color(0xFFE8F0F8),
                                      child: Icon(
                                        Icons.podcasts_rounded,
                                        color: AppColors.primary2,
                                      ),
                                    ),
                                  ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                episode?.title.replaceAll(
                                      RegExp(r'<[^>]*>|&[^;]+;'),
                                      ' ',
                                    ) ??
                                    '',
                                style: const TextStyle(
                                  fontWeight: FontWeight.w700,
                                  fontSize: 14,
                                  color: HomePageTheme.inkPrimary,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                              const SizedBox(height: 4),
                              Row(
                                children: [
                                  const Icon(
                                    Icons.play_arrow_rounded,
                                    color: AppColors.primary2,
                                    size: 16,
                                  ),
                                  const SizedBox(width: 2),
                                  Text(
                                    AppTexts.continueListening,
                                    style: TextStyle(
                                      color: AppColors.primary2.withValues(alpha: 0.9),
                                      fontSize: 12,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                        IconButton(
                          icon: const Icon(
                            Icons.close_rounded,
                            color: Color(0xFFE53935),
                            size: 20,
                          ),
                          onPressed: () => onDeleteTap(episode),
                        ),
                      ],
                    ),
                  ),
                  if (progress != null && progress.progress > 0)
                    Padding(
                      padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(4),
                        child: LinearProgressIndicator(
                          value: 0.4,
                          backgroundColor: HomePageTheme.canvas,
                          valueColor: const AlwaysStoppedAnimation<Color>(
                            AppColors.primary2,
                          ),
                          minHeight: 4,
                        ),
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
}
