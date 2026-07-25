import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:liste/core/utils/app_colors.dart';
import 'package:liste/core/utils/app_texts.dart';
import 'package:liste/screens/listener_flow/user_home_tab/presentation/screens/widgets/home_page_theme.dart';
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
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: Ink(
          decoration: BoxDecoration(
            color: HomePageTheme.surface,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: HomePageTheme.hairline),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(
                  alpha: HomePageTheme.isDark ? 0.25 : 0.05,
                ),
                blurRadius: 14,
                offset: const Offset(0, 5),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: ClipRRect(
                  borderRadius: const BorderRadius.vertical(
                    top: Radius.circular(19),
                  ),
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      episode.imageUrl.trim().isEmpty
                          ? ColoredBox(
                              color: HomePageTheme.canvas,
                              child: const Icon(
                                Icons.podcasts_rounded,
                                color: AppColors.primary2,
                                size: 40,
                              ),
                            )
                          : CachedNetworkImage(
                              imageUrl: episode.imageUrl,
                              fit: BoxFit.cover,
                              placeholder: (context, url) => ColoredBox(
                                color: HomePageTheme.canvas,
                                child: const Center(
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: AppColors.primary2,
                                  ),
                                ),
                              ),
                              errorWidget: (context, url, error) => ColoredBox(
                                color: HomePageTheme.canvas,
                                child: const Icon(Icons.error_outline),
                              ),
                            ),
                      Positioned(
                        left: 0,
                        right: 0,
                        bottom: 0,
                        height: 48,
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              begin: Alignment.topCenter,
                              end: Alignment.bottomCenter,
                              colors: [
                                Colors.transparent,
                                Colors.black.withValues(alpha: 0.45),
                              ],
                            ),
                          ),
                        ),
                      ),
                      Positioned(
                        top: 8,
                        right: 8,
                        child: Material(
                          color: Colors.black.withValues(alpha: 0.4),
                          shape: const CircleBorder(),
                          child: IconButton(
                            constraints: const BoxConstraints(),
                            padding: const EdgeInsets.all(6),
                            icon: Icon(
                              episode.notificationsDisabled
                                  ? Icons.notifications_off_rounded
                                  : Icons.notifications_active_rounded,
                              color: episode.notificationsDisabled
                                  ? Colors.white70
                                  : Colors.white,
                              size: 18,
                            ),
                            onPressed: () {
                              context.read<PodcastBloc>().add(
                                UpdatePublishEpisodeTalkerEvent(
                                  episode.copyWith(
                                    notificationsDisabled:
                                        !episode.notificationsDisabled,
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
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(10, 10, 10, 10),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      episode.title,
                      style: TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 13,
                        color: HomePageTheme.inkPrimary,
                        height: 1.2,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      episode.desc,
                      style: TextStyle(
                        fontSize: 11,
                        color: HomePageTheme.inkMuted,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 10),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        _Stat(
                          Icons.favorite_rounded,
                          episode.stats.likesCount.toString(),
                          Colors.redAccent,
                        ),
                        _Stat(
                          Icons.chat_bubble_rounded,
                          episode.stats.commentsCount.toString(),
                          AppColors.primary2,
                        ),
                        _Stat(
                          Icons.remove_red_eye_rounded,
                          episode.stats.listenersCount.toString(),
                          HomePageTheme.inkMuted,
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat(this.icon, this.value, this.color);

  final IconData icon;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 12, color: color.withValues(alpha: 0.85)),
        const SizedBox(width: 3),
        Text(
          value,
          style: TextStyle(
            fontSize: 10,
            fontWeight: FontWeight.w800,
            color: HomePageTheme.inkMuted,
          ),
        ),
      ],
    );
  }
}
