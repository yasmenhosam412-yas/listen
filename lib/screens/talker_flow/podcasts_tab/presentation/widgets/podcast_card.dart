import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:liste/core/utils/app_colors.dart';
import 'package:liste/core/utils/app_text_styles.dart';
import 'package:liste/core/utils/app_texts.dart';
import 'package:liste/screens/talker_flow/home_tab/data/models/podcast_episode_publish.dart';
import 'package:liste/screens/talker_flow/podcasts_tab/presentation/manager/podcast_bloc.dart';
import 'package:liste/screens/talker_flow/podcasts_tab/presentation/manager/podcast_event.dart';

class PodcastCard extends StatelessWidget {
  final PodcastEpisodePublishModel episode;
  final VoidCallback onTap;

  const PodcastCard({
    super.key,
    required this.episode,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: isDark ? Colors.grey.shade900 : Colors.white,
          borderRadius: BorderRadius.circular(24),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: isDark ? 0.2 : 0.05),
              blurRadius: 15,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Stack(
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(18),
                  child: CachedNetworkImage(
                    imageUrl: episode.imageUrl,
                    height: 120,
                    width: double.infinity,
                    fit: BoxFit.cover,
                    placeholder: (context, url) => Container(
                      color: isDark ? Colors.grey.shade800 : Colors.grey.shade200,
                      child: const Center(child: CircularProgressIndicator()),
                    ),
                    errorWidget: (context, url, error) => Container(
                      color: isDark ? Colors.grey.shade800 : Colors.grey.shade200,
                      child: const Icon(Icons.error_outline),
                    ),
                  ),
                ),
                Positioned(
                  top: 8,
                  right: 8,
                  child: Container(
                    decoration: BoxDecoration(
                      color: Colors.black.withValues(alpha: 0.4),
                      shape: BoxShape.circle,
                    ),
                    child: IconButton(
                      constraints: const BoxConstraints(),
                      padding: const EdgeInsets.all(6),
                      icon: Icon(
                        episode.notificationsDisabled
                            ? Icons.notifications_off_rounded
                            : Icons.notifications_active_rounded,
                        color: episode.notificationsDisabled
                            ? Colors.white70
                            : AppColors.primary2,
                        size: 18,
                      ),
                      onPressed: () {
                        context.read<PodcastBloc>().add(
                              UpdatePublishEpisodeTalkerEvent(
                                episode.copyWith(
                                  notificationsDisabled: !episode.notificationsDisabled,
                                ),
                              ),
                            );
                      },
                      tooltip: episode.notificationsDisabled
                          ? AppTexts.enableNotifications
                          : AppTexts.disableNotifications,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              episode.title,
              style: (isDark
                      ? AppTextStyles.font14White
                      : AppTextStyles.font14Black)
                  .copyWith(
                fontWeight: FontWeight.w900,
                fontSize: 14,
                letterSpacing: -0.2,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            const SizedBox(height: 4),
            Text(
              episode.desc,
              style: AppTextStyles.font14Grey.copyWith(
                fontSize: 11,
                color: isDark ? Colors.white54 : Colors.grey.shade600,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            const SizedBox(height: 12),
            const Spacer(),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                _buildStat(
                  Icons.favorite_rounded,
                  episode.stats.likesCount.toString(),
                  Colors.redAccent,
                ),
                _buildStat(
                  Icons.chat_bubble_rounded,
                  episode.stats.commentsCount.toString(),
                  AppColors.primary2,
                ),
                _buildStat(
                  Icons.remove_red_eye_rounded,
                  episode.stats.listenersCount.toString(),
                  Colors.grey,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStat(IconData icon, String value, Color color) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 12, color: color.withValues(alpha: 0.8)),
        const SizedBox(width: 4),
        Text(
          value,
          style: TextStyle(
            fontSize: 10,
            fontWeight: FontWeight.w900,
            color: Colors.grey.shade500,
          ),
        ),
      ],
    );
  }
}
