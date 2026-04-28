import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import '../../../../../core/utils/app_colors.dart';
import '../../../../../core/utils/app_text_styles.dart';
import '../../../../../core/utils/app_texts.dart';
import '../../../user_home_tab/data/models/popular_content_model.dart';
import '../../../user_home_tab/data/models/user_progress_model.dart';
import '../controllers/profile_state.dart';

class UserPlanList extends StatelessWidget {
  final ProfileState state;
  final Function(EpisodeModel episode, Duration duration, List<EpisodeModel> episodes) onEpisodeSelected;
  final Function(EpisodeModel? episode) onDeleteTap;

  const UserPlanList({
    super.key,
    required this.state,
    required this.onEpisodeSelected,
    required this.onDeleteTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return ListView.separated(
      shrinkWrap: true,
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 50),
      physics: const NeverScrollableScrollPhysics(),
      itemCount: state.userPlan?.length ?? 0,
      separatorBuilder: (_, __) => const SizedBox(height: 16),
      itemBuilder: (context, index) {
        final episode = state.userPlan?[index];
        final progress = state.userProgressModel?.firstWhere(
          (p) => p.uuid == episode?.uuid,
          orElse: () => UserProgressModel(
            uid: "",
            audioUrl: "",
            uuid: "",
            progress: 0,
            imageUrl: "",
            title: "",
          ),
        );

        return Container(
          decoration: BoxDecoration(
            color: theme.colorScheme.surface,
            borderRadius: BorderRadius.circular(20),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: isDark ? 0.2 : 0.03),
                blurRadius: 15,
                offset: const Offset(0, 5),
              ),
            ],
            border: isDark ? Border.all(color: theme.dividerColor) : null,
          ),
          child: Column(
            children: [
              ListTile(
                contentPadding: const EdgeInsets.fromLTRB(16, 12, 8, 12),
                leading: Container(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(12),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.1),
                        blurRadius: 8,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: CachedNetworkImage(
                      imageUrl: episode?.imageUrl ?? '',
                      width: 64,
                      height: 64,
                      fit: BoxFit.cover,
                      errorWidget: (_, __, ___) => Container(
                        color: isDark ? Colors.grey.shade900 : Colors.grey.shade100,
                        child: const Icon(Icons.mic, color: Colors.grey),
                      ),
                    ),
                  ),
                ),
                title: Text(
                  episode?.title.replaceAll(RegExp(r'<[^>]*>|&[^;]+;'), ' ') ??
                      "",
                  style: (isDark ? AppTextStyles.font14White : AppTextStyles.font16Black).copyWith(
                    fontWeight: FontWeight.bold,
                    fontSize: 15,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                subtitle: Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.play_arrow_rounded,
                        color: AppColors.primary2,
                        size: 16,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        AppTexts.continueListening,
                        style: (isDark ? AppTextStyles.font14White : AppTextStyles.font14Black).copyWith(
                          color: isDark ? AppColors.primary : AppColors.primary2,
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
                trailing: IconButton(
                  icon: const Icon(
                    Icons.remove_circle_outline_rounded,
                    color: Colors.redAccent,
                    size: 22,
                  ),
                  onPressed: () => onDeleteTap(episode),
                ),
                onTap: () => onEpisodeSelected(
                  episode ??
                      EpisodeModel(
                        uuid: "",
                        title: '',
                        description: '',
                        mediaUrl: '',
                        imageUrl: '',
                      ),
                  Duration.zero,
                  state.userPlan ?? [],
                ),
              ),
              if (progress != null && progress.progress > 0)
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(10),
                    child: LinearProgressIndicator(
                      value: 0.4,
                      // We don't have total duration here, using placeholder or could estimate
                      backgroundColor: isDark ? Colors.grey.shade800 : Colors.grey.shade100,
                      valueColor: const AlwaysStoppedAnimation<Color>(
                        AppColors.primary2,
                      ),
                      minHeight: 4,
                    ),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}
