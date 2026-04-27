import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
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
import '../../screens/listener_flow/published_tab/presentation/manager/publish_bloc.dart';
import '../../screens/on_boarding/splash_loading.dart';
import '../../screens/talker_flow/home_tab/data/models/podcast_episode_publish.dart';
import '../services/service_locator.dart';
import '../utils/app_images.dart';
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
            create: (context) => AuthBloc(sl(), sl(), sl(), sl(), sl(), sl()),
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
            create: (BuildContext context) =>
                AuthBloc(sl(), sl(), sl(), sl(), sl(), sl()),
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
          final channelId = state.queryParameters['channelId'];

          return _slideTransition(
            state,
            child: MultiBlocProvider(
              providers: [
                BlocProvider<HomeBloc>(
                  create: (context) => HomeBloc(
                    getUserProfileUseCase: sl(),
                    getPodcastPopularByCat: sl(),
                    getLastListenUseCase: sl(),
                    saveLastListenUseCase: sl(),
                    getPodcastSearch: sl(),
                    getPodcastEpisodesUseCase: sl(),
                    getPodcastEpisodeUseCase: sl(),
                    getPodcastDeepUsecase: sl(), saveSearchHistoryUseCase: sl(), getSearchHistoryUseCase: sl(), clearSearchHistoryUseCase: sl(), removeSearchQueryUseCase: sl(),
                  ),
                ),
                BlocProvider(create: (context) => PublishBloc(sl(), sl())),
              ],
              child: MainScreenListener(
                categories: cat,
                episodeId: episodeId,
                type: type,
                channelId: channelId,
              ),
            ),
          );
        },
      ),
      GoRoute(
        path: Routes.startPlan,
        name: Routes.startPlan,
        pageBuilder: (context, state) {
          final plan = state.extra as Map<String, dynamic>;
          return _slideTransition(
            state,
            child: StartPlan(
              cats: plan['cats']!,
              goalType: plan['type'],
              target: plan['target'],
            ),
          );
        },
      ),
      GoRoute(
        path: Routes.talkerHome,
        name: Routes.talkerHome,
        pageBuilder: (context, state) {
          return _slideTransition(state, child: TalkerHome());
        },
      ),
      GoRoute(
        path: Routes.podcastDetails,
        name: Routes.podcastDetails,
        pageBuilder: (context, state) {
          final podcastDetails = state.extra as PodcastEpisodePublishModel;
          return _slideTransition(
            state,
            child: PodcastDetails(podcastDetailsModel: podcastDetails),
          );
        },
      ),
      GoRoute(
        path: Routes.search,
        name: Routes.search,
        pageBuilder: (context, state) {
          final args = state.extra as Map<String, dynamic>;
          return _slideTransition(
            state,
            child: BlocProvider(
              create: (context) => HomeBloc(
                getPodcastPopularByCat: sl(),
                getUserProfileUseCase: sl(),
                getLastListenUseCase: sl(),
                saveLastListenUseCase: sl(),
                getPodcastSearch: sl(),
                getPodcastEpisodesUseCase: sl(),
                getPodcastEpisodeUseCase: sl(),
                getPodcastDeepUsecase: sl(), saveSearchHistoryUseCase: sl(), getSearchHistoryUseCase: sl(), clearSearchHistoryUseCase: sl(), removeSearchQueryUseCase: sl(),
              ),
              child: SearchScreen(onSelectNew: args['new'], lang: args['lang']),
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
          final args = state.extra as UserModel;
          return _slideTransition(
            state,
            child: SettingsScreen(userModel: args),
          );
        },
      ),
    ],
  );

  static CustomTransitionPage _slideTransition(
    GoRouterState state, {
    required Widget child,
  }) {
    return CustomTransitionPage(
      key: state.pageKey,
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
