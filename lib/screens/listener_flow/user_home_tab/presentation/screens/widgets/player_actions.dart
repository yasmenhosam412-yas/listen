import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:liste/core/utils/app_texts.dart';
import 'package:share_plus/share_plus.dart';

import '../../../../../../core/widgets/download_button.dart';
import '../../../../../../core/widgets/sleep_timer_sheet.dart';
import '../../../../user_fav_tab/presentation/controller/fav_bloc.dart';
import '../../../../user_fav_tab/presentation/controller/fav_event.dart';
import '../../../../user_profile_tab/presentation/controllers/profile_bloc.dart';
import '../../../../user_profile_tab/presentation/controllers/profile_event.dart';
import '../../../data/models/popular_content_model.dart';

class PlayerActions extends StatelessWidget {
  final EpisodeModel displayEpisode;
  final String source;
  final String cleanedTitle;

  const PlayerActions({
    super.key,
    required this.displayEpisode,
    required this.source,
    required this.cleanedTitle,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Container(
      padding: const EdgeInsets.symmetric(vertical: 24, horizontal: 16),
      decoration: BoxDecoration(
        color: isDark ? theme.colorScheme.surface : Colors.white,
        borderRadius: BorderRadius.circular(32),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: isDark ? 0.3 : 0.03),
            blurRadius: 20,
            offset: const Offset(0, 4),
          ),
        ],
        border: isDark ? Border.all(color: theme.dividerColor) : null,
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: [
          _ActionButton(
            icon: Icons.favorite_border_rounded,
            onTap: () {
              context.read<FavBloc>().add(
                ToggleFavEvent(
                  episode: EpisodeModel(
                    uuid: displayEpisode.uuid,
                    title: displayEpisode.title,
                    description: displayEpisode.description,
                    mediaUrl: displayEpisode.mediaUrl,
                    imageUrl: displayEpisode.imageUrl,
                    source:
                        (displayEpisode.source != null &&
                            displayEpisode.source!.isNotEmpty)
                        ? displayEpisode.source
                        : source,
                    contentType: displayEpisode.contentType,
                    userId: displayEpisode.userId,
                  ),
                  podcastSerisec: [],
                ),
              );
            },
            tooltip: AppTexts.like,
          ),
          _ActionButton(
            icon: Icons.ios_share_rounded,
            onTap: () {
              if (displayEpisode.uuid.isNotEmpty) {
                final encodedAudioUrl = Uri.encodeComponent(
                  displayEpisode.mediaUrl,
                );

                final link =
                    "https://liste-2556d.web.app/index.html?uuid=${displayEpisode.uuid}&audioUrl=$encodedAudioUrl";

                Share.share(link);
              }
            },
            tooltip: AppTexts.share,
          ),
          _ActionButton(
            icon: Icons.playlist_add_rounded,
            onTap: () {
              context.read<ProfileBloc>().add(
                SaveUserPlanEvent(
                  displayEpisode,
                  uid: FirebaseAuth.instance.currentUser!.uid,
                ),
              );
            },
            tooltip: AppTexts.plan,
          ),
          _ActionButton(
            icon: Icons.bedtime_outlined,
            onTap: () => showSleepTimerSheet(context),
            tooltip: AppTexts.sleepTimerTitle,
          ),
          DownloadButton(
            fileUrl: displayEpisode.mediaUrl,
            fileName: '$cleanedTitle.mp3',
          ),
        ],
      ),
    );
  }
}

class _ActionButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;
  final String tooltip;

  const _ActionButton({
    required this.icon,
    required this.onTap,
    required this.tooltip,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(20),
          child: Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: isDark ? theme.scaffoldBackgroundColor : Colors.white,
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: isDark ? 0.3 : 0.05),
                  blurRadius: 10,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Icon(icon, size: 20, color: isDark ? Colors.white : Colors.black),
          ),
        ),
        const SizedBox(height: 6),
        Text(
          tooltip,
          style: TextStyle(
            fontSize: 10,
            color: isDark ? Colors.white70 : Colors.grey.shade600,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }
}
