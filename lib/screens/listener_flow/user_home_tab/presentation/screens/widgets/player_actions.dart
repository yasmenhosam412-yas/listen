import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:liste/core/utils/app_colors.dart';
import 'package:liste/core/utils/app_texts.dart';
import 'package:liste/core/utils/episode_share.dart';
import 'package:share_plus/share_plus.dart';

import 'package:liste/screens/listener_flow/offline_library/presentation/widgets/offline_download_button.dart';
import 'package:liste/screens/listener_flow/playlists/add_to_playlist_sheet.dart';
import 'package:liste/screens/listener_flow/user_home_tab/presentation/screens/widgets/player_premium_sheet.dart';
import 'package:liste/screens/listener_flow/user_home_tab/presentation/screens/widgets/podcast_note_sheet.dart';
import 'package:liste/screens/listener_flow/user_home_tab/presentation/screens/widgets/player_theme.dart';
import 'package:liste/screens/listener_flow/suggest_episode.dart';
import 'package:liste/screens/listener_flow/wishlist/show_wishlist_button.dart';
import 'package:liste/screens/listener_flow/wishlist/show_wishlist_store.dart';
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
  final List<EpisodeModel> queue;

  const PlayerActions({
    super.key,
    required this.displayEpisode,
    required this.source,
    required this.cleanedTitle,
    this.queue = const [],
  });

  PodcastSeriesModel? _seriesForWishlist() {
    final uuid = (displayEpisode.userId ?? '').trim();
    final name = displayEpisode.podcastName.trim().isNotEmpty
        ? displayEpisode.podcastName.trim()
        : cleanedTitle.trim();
    if (uuid.isEmpty && name.isEmpty) return null;
    return PodcastSeriesModel(
      uuid: uuid.isNotEmpty ? uuid : displayEpisode.uuid,
      name: name.isNotEmpty ? name : AppTexts.podcast,
      description: '',
      popularityRank: '0',
      imageUrl: displayEpisode.imageUrl,
      episodes: queue.isNotEmpty ? queue : [displayEpisode],
      genres: displayEpisode.categoryName.trim().isEmpty
          ? const []
          : [displayEpisode.categoryName.trim()],
      userId: uuid.isNotEmpty ? uuid : null,
    );
  }

  @override
  Widget build(BuildContext context) {
    ShowWishlistStore.instance.ensureLoaded();
    final wishlistSeries = _seriesForWishlist();
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          _ActionButton(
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
          if (wishlistSeries != null)
            ValueListenableBuilder<List<ShowWishlistItem>>(
              valueListenable: ShowWishlistStore.instance.items,
              builder: (context, _, _) {
                final saved =
                    ShowWishlistStore.instance.containsSeries(wishlistSeries);
                return _ActionButton(
                  icon: saved
                      ? Icons.bookmark_rounded
                      : Icons.bookmark_border_rounded,
                  label: saved
                      ? AppTexts.wishlistSavedAction
                      : AppTexts.wishlistSave,
                  onTap: () => toggleShowWishlist(context, wishlistSeries),
                );
              },
            ),
          _ActionButton(
            icon: Icons.ios_share_rounded,
            label: AppTexts.share,
            onTap: () {
              if (displayEpisode.uuid.isNotEmpty) {
                Share.share(
                  EpisodeShare.urlFor(displayEpisode, source: source),
                );
              }
            },
          ),
          _ActionButton(
            icon: Icons.edit_note_rounded,
            label: AppTexts.podcastNoteAction,
            onTap: () => PodcastNoteSheet.open(
              context,
              episode: displayEpisode,
              episodeTitle: cleanedTitle,
              sourceName: source,
            ),
          ),
          _ActionButton(
            icon: Icons.campaign_outlined,
            label: AppTexts.suggestToEveryone,
            onTap: () => suggestEpisodeToEveryone(context, displayEpisode),
          ),
          _ActionButton(
            icon: Icons.high_quality_rounded,
            label: AppTexts.premiumListeningTools,
            onTap: () => showPlayerPremiumSheet(
              context,
              episode: displayEpisode,
            ),
          ),
          _ActionButton(
            icon: Icons.queue_music_rounded,
            label: AppTexts.premiumPlaylists,
            onTap: () => openAddToPlaylistSheet(
              context,
              episode: displayEpisode,
            ),
          ),
          _ActionButton(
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
          _ActionButton(
            icon: Icons.nightlight_round,
            label: AppTexts.sleepTimerTitle,
            onTap: () => showSleepTimerSheet(context),
          ),
          OfflineDownloadButton(column: true, episode: displayEpisode),
        ],
      ),
    );
  }
}

class _ActionButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  const _ActionButton({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsetsDirectional.only(end: 14),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: SizedBox(
          width: 72,
          child: Column(
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: PlayerTheme.surface,
                  shape: BoxShape.circle,
                  border: Border.all(color: PlayerTheme.hairline),
                ),
                child: Icon(icon, size: 22, color: AppColors.amberTwo),
              ),
              const SizedBox(height: 8),
              Text(
                label,
                textAlign: TextAlign.center,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: PlayerTheme.inkMuted,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
