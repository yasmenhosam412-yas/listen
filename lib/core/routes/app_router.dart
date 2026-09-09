import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:liste/core/monetization/premium_paywall_screen.dart';
import 'package:liste/screens/auth/data/models/user_model.dart';
import 'package:liste/screens/auth/presentation/auth_flow_ui/forget_pass.dart';
import 'package:liste/screens/auth/presentation/auth_flow_ui/login.dart';
import 'package:liste/screens/auth/presentation/auth_flow_ui/signup.dart';
import 'package:liste/screens/auth/presentation/controller/auth_bloc.dart';
import 'package:liste/screens/listener_flow/main_screen.dart';
import 'package:liste/screens/listener_flow/user_home_tab/presentation/controller/home_bloc.dart';
import 'package:liste/screens/listener_flow/user_home_tab/presentation/screens/search_screen.dart';
import 'package:liste/screens/listener_flow/user_home_tab/presentation/screens/notifications_screen.dart';
import 'package:liste/screens/listener_flow/user_profile_tab/presentation/screens/settings_screen.dart';
import 'package:liste/screens/listener_flow/user_profile_tab/presentation/screens/start_plan.dart';
import 'package:liste/screens/on_boarding/on_boarding_screen.dart';
import 'package:liste/screens/talker_flow/podcasts_tab/presentation/pages/podcast_details.dart';
import 'package:liste/screens/talker_flow/talker_home.dart';
import 'package:lottie/lottie.dart';
import '../../screens/admin_flow/stories/presentation/controller/stories_bloc.dart';
import '../../screens/admin_flow/stories/presentation/pages/admin_stories_screen.dart';
import '../../screens/listener_flow/published_tab/presentation/manager/publish_bloc.dart';
import '../../screens/on_boarding/splash_loading.dart';
import '../../screens/talker_flow/home_tab/data/models/podcast_episode_publish.dart';
import '../services/service_locator.dart';
import '../utils/app_images.dart';
import '../utils/enums.dart';
import '../widgets/home_upgrade_alert.dart';
import '../../screens/listener_flow/user_home_tab/data/models/popular_content_model.dart';
import 'routes.dart';

class AppRouter {
  AppRouter._privateConstructor();

  static final AppRouter instance = AppRouter._privateConstructor();

  final GlobalKey<NavigatorState> navigatorKey = GlobalKey<NavigatorState>();

  late final GoRouter router = GoRouter(
    navigatorKey: navigatorKey,
    initialLocation: (FirebaseAuth.instance.currentUser != null)
        ? Routes.splash
        : Routes.onbording,
    errorBuilder: (context, state) =>
        Scaffold(body: Center(child: Lottie.asset(AppImages.pleaseWait))),
    routes: [
      GoRoute(
        path: '/redirect.html',
        builder: (context, state) =>
            Scaffold(body: Center(child: Lottie.asset(AppImages.pleaseWait))),
      ),
      GoRoute(
        path: Routes.splash,
        name: Routes.splash,
        pageBuilder: (context, state) => CustomTransitionPage(
          key: state.pageKey,
          child: BlocProvider(
            create: (context) => sl<AuthBloc>(),
            child: const SplashScreen(),
          ),
          transitionsBuilder: (context, animation, secondaryAnimation, child) =>
              FadeTransition(opacity: animation, child: child),
        ),
      ),
      GoRoute(
        path: Routes.onbording,
        name: Routes.onbording,
        pageBuilder: (context, state) => CustomTransitionPage(
          key: state.pageKey,
          child: const OnBoardingScreen(),
          transitionsBuilder: (context, animation, secondaryAnimation, child) =>
              FadeTransition(opacity: animation, child: child),
        ),
      ),
      GoRoute(
        path: Routes.login,
        name: Routes.login,
        pageBuilder: (context, state) =>
            _slideTransition(state, child: Login()),
      ),
      GoRoute(
        path: Routes.signup,
        name: Routes.signup,
        pageBuilder: (context, state) => _slideTransition(
          state,
          child: BlocProvider(
            create: (BuildContext context) => sl<AuthBloc>(),
            child: Signup(),
          ),
        ),
      ),
      GoRoute(
        path: Routes.forgetPass,
        name: Routes.forgetPass,
        pageBuilder: (context, state) =>
            _slideTransition(state, child: ForgetPass()),
      ),
      GoRoute(
        path: Routes.listenerHome,
        name: Routes.listenerHome,
        pageBuilder: (context, state) {
          final cat = state.extra is List<String>
              ? state.extra as List<String>
              : <String>[];
          final episodeId = state.queryParameters['episodeId'];
          final type = state.queryParameters['type'];
          final channelId = state.queryParameters['channelId'] ??
              state.queryParameters['podcastId'];
          final articleId = state.queryParameters['articleId'];
          final open = state.queryParameters['open'];
          final clubId = state.queryParameters['clubId'];
          // Include deep-link ids so tapping an inbox item rebuilds
          // MainScreen. Keep [state.pageKey] in the key so a leftover
          // push of this route cannot collide with the existing page.
          final deepKey = [
            episodeId ?? '',
            type ?? '',
            channelId ?? '',
            articleId ?? '',
            open ?? '',
            clubId ?? '',
            state.queryParameters['nav'] ?? '',
          ].join('|');

          return _slideTransition(
            state,
            pageKey: ValueKey('${state.pageKey}|listenerHome|$deepKey'),
            child: MultiBlocProvider(
              providers: [
                BlocProvider<HomeBloc>(
                  create: (context) => HomeBloc(
                    getUserProfileUseCase: sl(),
                    getPodcastByGenres: sl(),
                    getLastListenUseCase: sl(),
                    saveLastListenUseCase: sl(),
                    getPodcastSearch: sl(),
                    getPodcastEpisodesUseCase: sl(),
                    getPodcastEpisodeUseCase: sl(),
                    getPodcastDeepUsecase: sl(),
                    saveSearchHistoryUseCase: sl(),
                    getSearchHistoryUseCase: sl(),
                    clearSearchHistoryUseCase: sl(),
                    removeSearchQueryUseCase: sl(),
                  ),
                ),
                BlocProvider(create: (context) => PublishBloc(sl(), sl())),
              ],
              child: HomeUpgradeAlert(
                child: MainScreenListener(
                  categories: cat,
                  episodeId: episodeId,
                  type: type,
                  channelId: channelId,
                  articleId: articleId,
                  open: open,
                  clubId: clubId,
                ),
              ),
            ),
          );
        },
      ),
      GoRoute(
        path: Routes.startPlan,
        name: Routes.startPlan,
        pageBuilder: (context, state) {
          final extra = state.extra;
          if (extra is! Map) {
            return _slideTransition(
              state,
              child: AppRouter._invalidNavigationPage(
                context,
                'Missing plan data. Please go back and try again.',
              ),
            );
          }
          final plan = Map<String, dynamic>.from(extra);
          final targetRaw = plan['target'];
          final int target = targetRaw is int
              ? targetRaw
              : (int.tryParse('$targetRaw') ?? 0);
          final goalType = plan['type'];
          if (target <= 0 || goalType is! GoalType) {
            return _slideTransition(
              state,
              child: AppRouter._invalidNavigationPage(
                context,
                'Invalid plan. Please go back and try again.',
              ),
            );
          }
          final cats = AppRouter._castGenreList(plan['cats']);
          return _slideTransition(
            state,
            child: StartPlan(
              cats: cats,
              goalType: goalType,
              target: target,
            ),
          );
        },
      ),
      GoRoute(
        path: Routes.talkerHome,
        name: Routes.talkerHome,
        pageBuilder: (context, state) {
          final writerMode = state.queryParameters['mode'] == 'writer';
          return _slideTransition(
            state,
            child: HomeUpgradeAlert(
              child: TalkerHome(startAsWriter: writerMode),
            ),
          );
        },
      ),
      GoRoute(
        path: Routes.podcastDetails,
        name: Routes.podcastDetails,
        pageBuilder: (context, state) {
          final extra = state.extra;
          if (extra is! PodcastEpisodePublishModel) {
            return _slideTransition(
              state,
              child: AppRouter._invalidNavigationPage(
                context,
                'Episode could not be opened.',
              ),
            );
          }
          return _slideTransition(
            state,
            child: PodcastDetails(podcastDetailsModel: extra),
          );
        },
      ),
      GoRoute(
        path: Routes.search,
        name: Routes.search,
        pageBuilder: (context, state) {
          final extra = state.extra;
          if (extra is! Map<String, dynamic>) {
            return _slideTransition(
              state,
              child: AppRouter._invalidNavigationPage(
                context,
                'Search could not be opened.',
              ),
            );
          }
          final lang = extra['lang'];
          final onSelectNew = extra['new'];
          final initialQuery = extra['initialQuery'] as String?;
          if (lang is! String || onSelectNew == null) {
            return _slideTransition(
              state,
              child: AppRouter._invalidNavigationPage(
                context,
                'Search arguments are invalid.',
              ),
            );
          }
          return _slideTransition(
            state,
            child: BlocProvider(
              create: (context) => HomeBloc(
                getPodcastByGenres: sl(),
                getUserProfileUseCase: sl(),
                getLastListenUseCase: sl(),
                saveLastListenUseCase: sl(),
                getPodcastSearch: sl(),
                getPodcastEpisodesUseCase: sl(),
                getPodcastEpisodeUseCase: sl(),
                getPodcastDeepUsecase: sl(),
                saveSearchHistoryUseCase: sl(),
                getSearchHistoryUseCase: sl(),
                clearSearchHistoryUseCase: sl(),
                removeSearchQueryUseCase: sl(),
              ),
              child: SearchScreen(
                onSelectNew:
                    onSelectNew
                        as void Function(
                          EpisodeModel,
                          Duration,
                          List<EpisodeModel>,
                        ),
                lang: lang,
                initialQuery: initialQuery,
              ),
            ),
          );
        },
      ),
      GoRoute(
        path: Routes.notifications,
        name: Routes.notifications,
        pageBuilder: (context, state) {
          return _slideTransition(state, child: const NotificationsScreen());
        },
      ),
      GoRoute(
        path: Routes.settings,
        name: Routes.settings,
        pageBuilder: (context, state) {
          final extra = state.extra;
          if (extra is! UserModel) {
            return _slideTransition(
              state,
              child: AppRouter._invalidNavigationPage(
                context,
                'Settings require a signed-in profile.',
              ),
            );
          }
          return _slideTransition(
            state,
            child: SettingsScreen(userModel: extra),
          );
        },
      ),
      GoRoute(
        path: Routes.premium,
        name: Routes.premium,
        pageBuilder: (context, state) =>
            _slideTransition(state, child: const PremiumPaywallScreen()),
      ),
      GoRoute(
        path: Routes.adminStories,
        name: Routes.adminStories,
        pageBuilder: (context, state) => _slideTransition(
          state,
          child: BlocProvider(
            create: (context) =>
                sl<StoriesBloc>()..add(const LoadStoriesEvent()),
            child: const AdminStoriesScreen(),
          ),
        ),
      ),
    ],
  );

  static List<Genre> _castGenreList(Object? value) {
    if (value is List<Genre>) return value;
    if (value is List) {
      return value.whereType<Genre>().toList();
    }
    return const [];
  }

  static Widget _invalidNavigationPage(BuildContext context, String message) {
    return Scaffold(
      appBar: AppBar(title: const Text('Listen')),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(message, textAlign: TextAlign.center),
              const SizedBox(height: 16),
              TextButton(
                onPressed: () {
                  if (context.canPop()) {
                    context.pop();
                  }
                },
                child: const Text('Go back'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  static CustomTransitionPage _slideTransition(
    GoRouterState state, {
    required Widget child,
    LocalKey? pageKey,
  }) {
    return CustomTransitionPage(
      key: pageKey ?? state.pageKey,
      child: child,
      transitionsBuilder: (context, animation, secondaryAnimation, child) {
        return FadeTransition(
          opacity: animation,
          child: ScaleTransition(
            scale: Tween<double>(begin: 0.95, end: 1.0).animate(
              CurvedAnimation(parent: animation, curve: Curves.easeOut),
            ),
            child: child,
          ),
        );
      },
    );
  }
}
