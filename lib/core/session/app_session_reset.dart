import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:hive/hive.dart';
import 'package:liste/core/coach/coach_cubit.dart';
import 'package:liste/core/global/listening_streak_store.dart';
import 'package:liste/core/global/podcast_cache_manager.dart';
import 'package:liste/core/global/rss_cache_manager.dart';
import 'package:liste/core/global/sleep_timer_cubit.dart';
import 'package:liste/core/monetization/premium_cubit.dart';
import 'package:liste/core/services/notification_service.dart';
import 'package:liste/core/services/service_locator.dart';
import 'package:liste/main.dart';
import 'package:liste/screens/auth/presentation/controller/auth_bloc.dart';
import 'package:liste/screens/auth/presentation/controller/auth_event.dart';
import 'package:liste/screens/listener_flow/offline_library/data/offline_library_store.dart';
import 'package:liste/screens/listener_flow/offline_library/presentation/offline_library_cubit.dart';
import 'package:liste/screens/listener_flow/published_tab/presentation/manager/channel_details/episode_interaction_cache.dart';
import 'package:liste/screens/listener_flow/following/following_store.dart';
import 'package:liste/screens/listener_flow/wishlist/show_wishlist_store.dart';
import 'package:liste/screens/listener_flow/published_tab/presentation/manager/publish_bloc.dart';
import 'package:liste/screens/listener_flow/published_tab/presentation/manager/publish_event.dart';
import 'package:liste/screens/listener_flow/user_fav_tab/presentation/controller/fav_bloc.dart';
import 'package:liste/screens/listener_flow/user_fav_tab/presentation/controller/fav_event.dart';
import 'package:liste/screens/listener_flow/user_home_tab/data/datasourse/local/local_datasource_home_impl.dart';
import 'package:liste/screens/listener_flow/user_home_tab/presentation/controller/home_bloc.dart';
import 'package:liste/screens/listener_flow/user_home_tab/presentation/controller/home_event.dart';
import 'package:liste/screens/listener_flow/user_profile_tab/presentation/controllers/profile_bloc.dart';
import 'package:liste/screens/listener_flow/user_profile_tab/presentation/controllers/profile_event.dart';
import 'package:liste/screens/talker_flow/home_tab/presentation/manager/home_talker_bloc.dart';
import 'package:liste/screens/talker_flow/podcasts_tab/presentation/manager/podcast_bloc.dart';
import 'package:liste/screens/talker_flow/podcasts_tab/presentation/manager/podcast_event.dart';

class AppSessionReset {
  static Future<void> logout(BuildContext context) async {
    SleepTimerCubit? sleepTimer;
    OfflineLibraryCubit? offlineLibrary;
    try {
      sleepTimer = context.read<SleepTimerCubit>();
    } catch (_) {}
    try {
      offlineLibrary = context.read<OfflineLibraryCubit>();
    } catch (_) {}

    sleepTimer?.cancel();
    try {
      await audioHandler.clearPlaybackSession();
    } catch (_) {}
    try {
      await offlineLibrary?.clearAll();
    } catch (_) {}

    if (!context.mounted) return;
    dispatchBlocResets(context);
    await clearLocalCaches();
    await signOutAuthProviders();
  }

  static void dispatchBlocResets(BuildContext context) {
    void tryAdd(void Function() fn) {
      try {
        fn();
      } catch (_) {}
    }

    tryAdd(() => context.read<PremiumCubit>().onLogout());
    tryAdd(() => context.read<CoachCubit>().clear());
    tryAdd(() => context.read<AuthBloc>().add(ResetAuthEvent()));
    tryAdd(() => context.read<HomeBloc>().add(ResetHomeEvent()));
    tryAdd(() => context.read<ProfileBloc>().add(ResetProfileEvent()));
    tryAdd(() => context.read<FavBloc>().add(ResetFavEvent()));
    tryAdd(() => context.read<HomeTalkerBloc>().add(ResetHomeTalkerEvent()));
    tryAdd(() => context.read<PodcastBloc>().add(ResetPodcastTalkerEvent()));
    tryAdd(() => context.read<PublishBloc>().add(ResetPublishEvent()));
  }

  /// Clears Firebase + Google sessions. Skipping Google sign-out leaves a stale
  /// Credential Manager relationship that surfaces as `[16] Account reauth failed`.
  static Future<void> signOutAuthProviders() async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid != null) {
      try {
        await NotificationService().unsubscribeFromUserInbox(uid);
        await NotificationService().unsubscribeFromTalker(uid);
      } catch (_) {}
    }
    try {
      await FirebaseAuth.instance.signOut();
    } catch (_) {}
    try {
      await sl<GoogleSignIn>().disconnect();
    } catch (_) {}
    try {
      await sl<GoogleSignIn>().signOut();
    } catch (_) {}
  }

  static Future<void> clearLocalCaches() async {
    await sl<FlutterSecureStorage>().deleteAll();
    await PodcastProgressStore().clearAll();
    await NotificationService.clearListenerNotificationSession();
    await ListeningStreakStore().clear();
    await RssCacheManager().clearAll();
    try {
      await LocalDataSourseHomeImpl.clearAllLastListenPrefs();
    } catch (_) {}
    try {
      await sl<OfflineLibraryStore>().clearAll();
    } catch (_) {}
    try {
      await Hive.box('podcast_cache').clear();
    } catch (_) {}
    try {
      await EpisodeInteractionCache.instance.clear();
    } catch (_) {}
    try {
      ShowWishlistStore.instance.resetMemory();
    } catch (_) {}
    try {
      FollowingStore.instance.resetMemory();
    } catch (_) {}
  }
}
