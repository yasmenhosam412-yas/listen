import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:liste/core/coach/widgets/coach_reflection_sheet.dart';
import 'package:liste/core/utils/app_colors.dart';
import 'package:liste/core/utils/app_texts.dart';
import 'package:liste/core/utils/toasts.dart';
import 'package:liste/screens/listener_flow/share/episode_share_card.dart';

import 'package:liste/screens/listener_flow/offline_library/presentation/widgets/offline_download_button.dart';
import 'package:liste/screens/listener_flow/playlists/add_to_playlist_sheet.dart';
import 'package:liste/screens/listener_flow/published_tab/presentation/manager/channel_details/channel_episode_mutations.dart';
import 'package:liste/screens/listener_flow/published_tab/presentation/manager/channel_details/episode_interaction_cache.dart';
import 'package:liste/screens/listener_flow/published_tab/presentation/manager/publish_bloc.dart';
import 'package:liste/screens/listener_flow/published_tab/presentation/manager/publish_event.dart';
import 'package:liste/screens/listener_flow/published_tab/presentation/utils/published_listen_statics.dart';
import 'package:liste/screens/listener_flow/published_tab/presentation/widgets/comments_bottom_sheet.dart';
import 'package:liste/screens/listener_flow/user_home_tab/presentation/screens/widgets/player_premium_sheet.dart';
import 'package:liste/screens/listener_flow/user_home_tab/presentation/screens/widgets/podcast_note_sheet.dart';
import 'package:liste/screens/listener_flow/user_home_tab/presentation/screens/widgets/player_theme.dart';
import 'package:liste/screens/listener_flow/suggest_episode.dart';
import 'package:liste/screens/listener_flow/wishlist/show_wishlist_button.dart';
import 'package:liste/screens/listener_flow/wishlist/show_wishlist_store.dart';
import 'package:liste/screens/talker_flow/podcasts_tab/data/models/review_model.dart';
import '../../../../../../core/widgets/sleep_timer_sheet.dart';
import '../../../../user_fav_tab/presentation/controller/fav_bloc.dart';
import '../../../../user_fav_tab/presentation/controller/fav_event.dart';
import '../../../../user_profile_tab/presentation/controllers/profile_bloc.dart';
import '../../../../user_profile_tab/presentation/controllers/profile_event.dart';
import '../../../data/models/popular_content_model.dart';

class PlayerActions extends StatefulWidget {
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

  @override
  State<PlayerActions> createState() => _PlayerActionsState();
}

class _PlayerActionsState extends State<PlayerActions> {
  EpisodeModel? _publishedInteraction;

  EpisodeModel get displayEpisode => widget.displayEpisode;
  String get source => widget.source;
  String get cleanedTitle => widget.cleanedTitle;
  List<EpisodeModel> get queue => widget.queue;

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

  EpisodeModel _publishedEpisode() {
    if (_publishedInteraction != null &&
        _publishedInteraction!.uuid == displayEpisode.uuid) {
      return _publishedInteraction!;
    }
    final publisherId = (displayEpisode.userId ?? '').trim();
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (publisherId.isEmpty || uid == null) return displayEpisode;
    return EpisodeInteractionCache.instance.apply(
      displayEpisode,
      publisherId,
      uid,
    );
  }

  void _togglePublishedLike() {
    if (!showsPublishedSocialActions(displayEpisode)) return;
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) {
      Toasts.displayToast(AppTexts.pleaseLoginFirst);
      return;
    }
    final publisherId = (displayEpisode.userId ?? '').trim();
    if (publisherId.isEmpty) return;

    final episode = _publishedEpisode();
    final wasLiked = episode.isLiked;
    final updated = withLikeToggled(episode);
    HapticFeedback.lightImpact();
    setState(() => _publishedInteraction = updated);
    EpisodeInteractionCache.instance.write(updated, publisherId, uid);

    final username =
        context.read<ProfileBloc>().state.userModel?.username ?? 'User';
    context.read<PublishBloc>().add(
      StaticsEvent(
        userId: publisherId,
        uuid: episode.uuid,
        field: wasLiked ? 'unlike' : 'like',
        username: username,
        userID: uid,
        episode: episode,
      ),
    );
    Toasts.displayToast(wasLiked ? AppTexts.likeRemoved : AppTexts.likeSent);
  }

  Future<void> _openPublishedComments() async {
    if (!showsPublishedSocialActions(displayEpisode)) return;
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) {
      Toasts.displayToast(AppTexts.pleaseLoginFirst);
      return;
    }
    final publisherId = (displayEpisode.userId ?? '').trim();
    if (publisherId.isEmpty) return;

    final episode = _publishedEpisode();
    HapticFeedback.selectionClick();
    final result = await showModalBottomSheet<ReviewModel?>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => CommentsBottomSheet(
        uuid: episode.uuid,
        userId: publisherId,
        reviews: episode.reviews ?? const <ReviewModel>[],
        episode: episode,
        responderName: episode.podcastName.trim().isNotEmpty
            ? episode.podcastName.trim()
            : null,
      ),
    );
    if (!mounted || result == null) return;
    final updated = withCommentResult(episode, result);
    setState(() => _publishedInteraction = updated);
    EpisodeInteractionCache.instance.write(updated, publisherId, uid);
  }

  @override
  Widget build(BuildContext context) {
    ShowWishlistStore.instance.ensureLoaded();
    final wishlistSeries = _seriesForWishlist();
    final published = showsPublishedSocialActions(displayEpisode);
    final publishedEpisode = published ? _publishedEpisode() : displayEpisode;

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          _ActionButton(
            icon: Icons.favorite_border_rounded,
            label: AppTexts.favourites,
            onTap: () {
              final fav = context.read<FavBloc>();
              final wasFav = fav.state.favListUUIDS.contains(displayEpisode.uuid);
              fav.add(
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
              Toasts.displayToast(
                wasFav ? AppTexts.removeFromFav : AppTexts.addToFav,
              );
            },
          ),
          if (published) ...[
            _ActionButton(
              icon: publishedEpisode.isLiked
                  ? Icons.thumb_up_rounded
                  : Icons.thumb_up_outlined,
              label: AppTexts.like,
              color: publishedEpisode.isLiked ? AppColors.primary2 : null,
              onTap: _togglePublishedLike,
            ),
            _ActionButton(
              icon: Icons.mode_comment_outlined,
              label: AppTexts.comments,
              onTap: _openPublishedComments,
            ),
          ],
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
                showEpisodeShareCard(
                  context: context,
                  episode: displayEpisode,
                  source: source,
                );
              }
            },
          ),
          _ActionButton(
            icon: Icons.school_rounded,
            label: AppTexts.coachWriteUnderstanding,
            onTap: () => CoachReflectionSheet.open(
              context,
              episode: displayEpisode,
              episodeTitle: cleanedTitle,
              sourceName: source,
            ),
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
              final uid = FirebaseAuth.instance.currentUser?.uid;
              if (uid == null || uid.isEmpty) {
                Toasts.displayToast(AppTexts.pleaseLoginFirst);
                return;
              }
              context.read<ProfileBloc>().add(
                SaveUserPlanEvent(displayEpisode, uid: uid),
              );
              Toasts.displayToast(AppTexts.addedToPlan);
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
  final Color? color;

  const _ActionButton({
    required this.icon,
    required this.label,
    required this.onTap,
    this.color,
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
                child: Icon(
                  icon,
                  size: 22,
                  color: color ?? AppColors.amberTwo,
                ),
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
