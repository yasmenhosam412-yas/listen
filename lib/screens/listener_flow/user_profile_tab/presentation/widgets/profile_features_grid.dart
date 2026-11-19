import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:liste/core/global/sleep_timer_cubit.dart';
import 'package:liste/core/monetization/premium_access.dart';
import 'package:liste/core/routes/routes.dart';
import 'package:liste/core/services/notification_service.dart';
import 'package:liste/core/utils/app_colors.dart';
import 'package:liste/core/utils/app_texts.dart';
import 'package:liste/core/widgets/sleep_timer_sheet.dart';
import 'package:liste/screens/listener_flow/audio_books/quran_playback.dart';
import 'package:liste/screens/listener_flow/challenges/presentation/challenges_page.dart';
import 'package:liste/screens/listener_flow/clubs/club_invite.dart';
import 'package:liste/screens/listener_flow/clubs/listening_clubs.dart';
import 'package:liste/screens/listener_flow/listener_notes/listener_library_screen.dart';
import 'package:liste/screens/listener_flow/playlists/playlists_screen.dart';
import 'package:liste/screens/listener_flow/user_home_tab/data/models/popular_content_model.dart';
import 'package:liste/screens/listener_flow/user_home_tab/presentation/screens/widgets/home_page_theme.dart';
import 'package:liste/screens/listener_flow/following/following_screen.dart';
import 'package:liste/screens/listener_flow/following/following_store.dart';
import 'package:liste/screens/listener_flow/wishlist/show_wishlist_screen.dart';
import 'package:liste/screens/listener_flow/wishlist/show_wishlist_store.dart';

class ProfileFeaturesGrid extends StatelessWidget {
  const ProfileFeaturesGrid({
    super.key,
    required this.offlineCount,
    required this.categories,
    required this.onOpenDownloads,
    required this.onOpenPlan,
    required this.onPlay,
  });

  final int offlineCount;
  final List<String> categories;
  final VoidCallback onOpenDownloads;
  final VoidCallback onOpenPlan;
  final void Function(
    EpisodeModel episode,
    Duration progress,
    List<EpisodeModel> episodes,
  )
  onPlay;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          AppTexts.profileFeatures,
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w800,
            letterSpacing: -0.3,
            color: HomePageTheme.inkPrimary,
          ),
        ),
        const SizedBox(height: 12),
        ValueListenableBuilder<int>(
          valueListenable: NotificationService.unreadCountNotifier,
          builder: (context, unread, _) {
            return ValueListenableBuilder<List<ShowWishlistItem>>(
              valueListenable: FollowingStore.instance.items,
              builder: (context, following, _) {
                return ValueListenableBuilder<List<ShowWishlistItem>>(
                  valueListenable: ShowWishlistStore.instance.items,
                  builder: (context, wishlist, _) {
                    return BlocBuilder<SleepTimerCubit, SleepTimerState>(
                      builder: (context, timer) {
                        FollowingStore.instance.ensureLoaded();
                        ShowWishlistStore.instance.ensureLoaded();
                        final tiles = <_FeatureTileData>[
                          _FeatureTileData(
                            icon: Icons.workspace_premium_rounded,
                            color: AppColors.amberTwo,
                            title: AppTexts.premiumTitle,
                            subtitle: PremiumAccess.isPremium(context)
                                ? AppTexts.premiumActiveSubtitle
                                : AppTexts.premiumCardSubtitle,
                            onTap: () => PremiumAccess.openPaywall(context),
                          ),
                          _FeatureTileData(
                            icon: Icons.person_rounded,
                            color: const Color(0xFF0D9488),
                            title: AppTexts.followingTitle,
                            subtitle: following.isEmpty
                                ? AppTexts.followingTile
                                : AppTexts.followingCount(following.length),
                            onTap: () => openFollowingListScreen(
                              context,
                              onPlay: onPlay,
                            ),
                          ),
                          _FeatureTileData(
                            icon: Icons.bookmarks_rounded,
                            color: const Color(0xFF457B9D),
                            title: AppTexts.wishlistTitle,
                            subtitle: wishlist.isEmpty
                                ? AppTexts.wishlistTile
                                : AppTexts.wishlistCount(wishlist.length),
                            onTap: () => openShowWishlistScreen(
                              context,
                              onPlay: onPlay,
                            ),
                          ),
                          _FeatureTileData(
                            icon: Icons.queue_music_rounded,
                            color: const Color(0xFF2A9D8F),
                            title: AppTexts.premiumPlaylists,
                            subtitle: AppTexts.premiumPlaylistsTile,
                            onTap: () =>
                                openPlaylistsScreen(context, onPlay: onPlay),
                          ),
                      _FeatureTileData(
                        icon: Icons.edit_note_rounded,
                        color: const Color(0xFF118AB2),
                        title: AppTexts.premiumListenerNotes,
                        subtitle: AppTexts.premiumNotesTile,
                        onTap: () =>
                            openListenerNotesLibrary(context, onPlay: onPlay),
                      ),
                      _FeatureTileData(
                        icon: Icons.bookmark_rounded,
                        color: const Color(0xFFEF476F),
                        title: AppTexts.premiumMoments,
                        subtitle: AppTexts.premiumMomentsTile,
                        onTap: () =>
                            openSavedMomentsLibrary(context, onPlay: onPlay),
                      ),
                      _FeatureTileData(
                        icon: Icons.groups_rounded,
                        color: const Color(0xFF7B2CBF),
                        title: AppTexts.premiumClubs,
                        subtitle: AppTexts.premiumClubsTile,
                        onTap: () =>
                            openListeningClubs(context, onPlay: onPlay),
                      ),
                      _FeatureTileData(
                        icon: Icons.sports_kabaddi_rounded,
                        color: const Color(0xFFE85D04),
                        title: AppTexts.challengeDuel,
                        subtitle: AppTexts.challengeTileSubtitle,
                        onTap: () => openChallengesPage(context),
                      ),
                      _FeatureTileData(
                        icon: Icons.downloading_rounded,
                        color: AppColors.primary,
                        title: AppTexts.offlineLibrary,
                        subtitle: offlineCount == 0
                            ? AppTexts.offlineLibraryEmptySubtitle
                            : AppTexts.offlineEpisodesSaved(offlineCount),
                        onTap: onOpenDownloads,
                      ),
                      _FeatureTileData(
                        icon: Icons.notifications_none_rounded,
                        color: const Color(0xFFE53935),
                        title: AppTexts.allNotifications,
                        subtitle: unread > 0
                            ? AppTexts.notificationsInboxHint(unread)
                            : AppTexts.noNotificationsYet,
                        badge: unread,
                        onTap: () => context.pushNamed(Routes.notifications),
                      ),
                      _FeatureTileData(
                        icon: Icons.bedtime_rounded,
                        color: const Color(0xFF5C6BC0),
                        title: AppTexts.sleepTimerTitle,
                        subtitle: timer.isActive
                            ? AppTexts.sleepTimerActive
                            : AppTexts.sleepTimerSubtitle,
                        onTap: () => showSleepTimerSheet(context),
                      ),
                      _FeatureTileData(
                        icon: Icons.mic_none_rounded,
                        color: AppColors.amberTwo,
                        title: AppTexts.switchToCreator,
                        subtitle: AppTexts.shareYourStory,
                        onTap: () =>
                            context.go(Routes.talkerHome, extra: categories),
                      ),
                      _FeatureTileData(
                        icon: Icons.group_add_rounded,
                        color: const Color(0xFF7B2CBF),
                        title: AppTexts.clubInvite,
                        subtitle: AppTexts.clubInviteTile,
                        onTap: () => openClubInviteSheet(context),
                      ),
                      _FeatureTileData(
                        icon: Icons.menu_book_rounded,
                        color: const Color(0xFF2A9D8F),
                        title: AppTexts.dailyReciter,
                        subtitle: dailyQuranPick(
                          isPremium: PremiumAccess.unlocksNonCore(context),
                        ).subtitle(context),
                        onTap: () {
                          HapticFeedback.lightImpact();
                          playDailyQuran(
                            isPremium: PremiumAccess.unlocksNonCore(context),
                            onPlay: onPlay,
                          );
                        },
                      ),
                      // _FeatureTileData(
                      //   icon: Icons.star_rounded,
                      //   color: AppColors.amberTwo,
                      //   title: AppTexts.rateAppTitle,
                      //   subtitle: AppTexts.rateAppSubtitle,
                      //   onTap: () async {
                      //     HapticFeedback.lightImpact();

                      //     final success = await requestListeStoreReview();

                      //     if (!success) {
                      //       Toasts.displayToast(
                      //         AppTexts.rateAppOpenFailed,
                      //         backGround: Colors.orange,
                      //       );
                      //     }
                      //   },
                      // ),
                    ];

                        return Column(
                          children: [
                            for (var i = 0; i < tiles.length; i += 2) ...[
                              if (i > 0) const SizedBox(height: 10),
                              Row(
                                children: [
                                  Expanded(child: _FeatureTile(data: tiles[i])),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: i + 1 < tiles.length
                                        ? _FeatureTile(data: tiles[i + 1])
                                        : const SizedBox.shrink(),
                                  ),
                                ],
                              ),
                            ],
                          ],
                        );
                      },
                    );
                  },
                );
              },
            );
          },
        ),
      ],
    );
  }
}

class _FeatureTileData {
  const _FeatureTileData({
    required this.icon,
    required this.color,
    required this.title,
    required this.subtitle,
    required this.onTap,
    this.badge = 0,
  });

  final IconData icon;
  final Color color;
  final String title;
  final String subtitle;
  final VoidCallback onTap;
  final int badge;
}

class _FeatureTile extends StatelessWidget {
  const _FeatureTile({required this.data});

  final _FeatureTileData data;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: HomePageTheme.surface,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        onTap: data.onTap,
        borderRadius: BorderRadius.circular(18),
        child: Ink(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: HomePageTheme.hairline),
            boxShadow: HomePageTheme.cardShadow,
          ),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(14, 14, 12, 14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      width: 38,
                      height: 38,
                      decoration: BoxDecoration(
                        color: data.color.withValues(alpha: 0.16),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Icon(data.icon, color: data.color, size: 20),
                    ),
                    const Spacer(),
                    if (data.badge > 0)
                      Container(
                        constraints: const BoxConstraints(minWidth: 20),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFFE53935),
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text(
                          data.badge > 99 ? '99+' : '${data.badge}',
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 10,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      )
                    else
                      Icon(
                        Icons.chevron_right_rounded,
                        size: 18,
                        color: HomePageTheme.inkPrimary.withValues(alpha: 0.28),
                      ),
                  ],
                ),
                const SizedBox(height: 12),
                Text(
                  data.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                    color: HomePageTheme.inkPrimary,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  data.subtitle,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 11,
                    height: 1.3,
                    fontWeight: FontWeight.w500,
                    color: HomePageTheme.inkPrimary.withValues(alpha: 0.5),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
