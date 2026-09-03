import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:liste/core/utils/app_colors.dart';
import 'package:liste/core/utils/app_texts.dart';
import 'package:share_plus/share_plus.dart';

import '../home_page_utils.dart';
import 'package:liste/screens/listener_flow/offline_library/presentation/widgets/offline_download_button.dart';
import 'package:liste/screens/listener_flow/user_home_tab/presentation/screens/widgets/podcast_note_sheet.dart';
import 'package:liste/screens/listener_flow/suggest_episode.dart';
import '../../../../../../core/widgets/sleep_timer_sheet.dart';
import '../../../../user_fav_tab/presentation/controller/fav_bloc.dart';
import '../../../../user_fav_tab/presentation/controller/fav_event.dart';
import '../../../../user_profile_tab/presentation/controllers/profile_bloc.dart';
import '../../../../user_profile_tab/presentation/controllers/profile_event.dart';
import '../../../data/models/popular_content_model.dart';
import 'player_theme.dart';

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
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          _ActionChip(
            icon: Icons.favorite_border_rounded,
            label: AppTexts.like,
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
          ),
          const SizedBox(width: 10),
          _ActionChip(
            icon: Icons.ios_share_rounded,
            label: AppTexts.share,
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
          ),
          const SizedBox(width: 10),
          if (!isQuranEpisode(displayEpisode)) ...[
            _ActionChip(
              icon: Icons.edit_note_rounded,
              label: AppTexts.podcastNoteAction,
              onTap: () => PodcastNoteSheet.open(
                context,
                episode: displayEpisode,
                episodeTitle: cleanedTitle,
                sourceName: source,
              ),
            ),
            const SizedBox(width: 10),
          ],
          _ActionChip(
            icon: Icons.campaign_outlined,
            label: AppTexts.suggestToEveryone,
            onTap: () => suggestEpisodeToEveryone(context, displayEpisode),
          ),
          const SizedBox(width: 10),
          _ActionChip(
            icon: Icons.playlist_add_rounded,
            label: AppTexts.plan,
            onTap: () {
              context.read<ProfileBloc>().add(
                SaveUserPlanEvent(
                  displayEpisode,
                  uid: FirebaseAuth.instance.currentUser!.uid,
                ),
              );
            },
          ),
          const SizedBox(width: 10),
          _ActionChip(
            icon: Icons.nightlight_round,
            label: AppTexts.sleepTimerTitle,
            onTap: () => showSleepTimerSheet(context),
          ),
          const SizedBox(width: 10),
          OfflineDownloadButton(chip: true, episode: displayEpisode),
        ],
      ),
    );
  }
}

class _ActionChip extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  const _ActionChip({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: PlayerTheme.surface,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: PlayerTheme.hairline),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 18, color: AppColors.primary2),
              const SizedBox(width: 8),
              Text(
                label,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: PlayerTheme.ink,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
