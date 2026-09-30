import 'dart:async';
import 'dart:ui' as ui;
import 'package:app_links/app_links.dart';
import 'package:audio_service/audio_service.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:firebase_analytics/firebase_analytics.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:liste/core/coach/coach_cubit.dart';
import 'package:liste/core/global/sleep_timer_cubit.dart';
import 'package:liste/core/global/playback_speed_cubit.dart';
import 'package:liste/core/global/premium_player_cubit.dart';
import 'package:liste/core/global/theme_cubit.dart';
import 'package:liste/core/monetization/premium_cubit.dart';
import 'package:liste/core/monetization/premium_state.dart';
import 'package:liste/core/routes/app_router.dart';
import 'package:liste/core/routes/routes.dart';
import 'package:liste/core/services/service_locator.dart';
import 'package:liste/core/utils/app_brand.dart';
import 'package:liste/core/theme/app_theme.dart';
import 'package:liste/screens/listener_flow/published_tab/presentation/widgets/video_overlay.dart';
import 'package:liste/screens/listener_flow/user_home_tab/presentation/screens/widgets/home_page_theme.dart';
import 'package:liste/screens/listener_flow/user_home_tab/presentation/screens/widgets/player_theme.dart';
import 'package:liste/screens/listener_flow/offline_library/data/offline_library_store.dart';
import 'package:liste/screens/listener_flow/offline_library/presentation/offline_library_cubit.dart';
import 'package:liste/screens/listener_flow/published_tab/presentation/manager/publish_bloc.dart';
import 'package:liste/screens/listener_flow/user_fav_tab/domian/usecases/get_user_favourites_usecases.dart';
import 'package:liste/screens/listener_flow/user_fav_tab/domian/usecases/toggle_fav_usecase.dart';
import 'package:liste/screens/listener_flow/user_fav_tab/presentation/controller/fav_bloc.dart';
import 'package:liste/screens/listener_flow/user_home_tab/presentation/controller/home_bloc.dart';
import 'package:liste/screens/listener_flow/user_profile_tab/presentation/controllers/profile_bloc.dart';
import 'package:liste/screens/listener_flow/user_profile_tab/presentation/controllers/profile_event.dart';
import 'package:liste/screens/talker_flow/home_tab/presentation/manager/home_talker_bloc.dart';
import 'package:liste/screens/talker_flow/podcasts_tab/presentation/manager/podcast_bloc.dart';
import 'package:visibility_detector/visibility_detector.dart';
import 'core/global/audio_handler.dart';
import 'core/services/notification_service.dart';
import 'core/services/supabase_bootstrap.dart';
import 'firebase_options.dart';

late final PodcastAudioHandler audioHandler;

const int _firestoreCacheBytes = 40 * 1024 * 1024;

@pragma('vm:entry-point')
Future<void> _firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  try {
    await NotificationService.saveInboxFromRemoteMessage(message);
  } catch (_) {}
}

Future<String> _savedLanguageCode() async {
  final prefs = await SharedPreferences.getInstance();
  final raw = (prefs.getString('locale') ?? '').toLowerCase();
  return raw.startsWith('ar') ? 'ar' : 'en';
}

Future<void> _initAudioService() async {
  final channelName = AppBrand.nameFor(await _savedLanguageCode());
  audioHandler = await AudioService.init(
    builder: () => PodcastAudioHandler(),
    config: AudioServiceConfig(
      androidNotificationChannelId: 'com.yasmen.liste.channel.audio',
      androidNotificationChannelName: channelName,
      androidNotificationOngoing: true,
      androidStopForegroundOnPause: true,
      androidNotificationIcon: 'mipmap/logo',
    ),
  );
}

Future<void> _initDeferredServices() async {
  try {
    await FirebaseMessaging.instance
        .setForegroundNotificationPresentationOptions(
          alert: true,
          badge: true,
          sound: true,
        );
  } catch (e) {
    if (kDebugMode) debugPrint('FCM presentation options failed: $e');
  }

  try {
    await NotificationService().init();
  } catch (e) {
    if (kDebugMode) debugPrint('NotificationService.init failed: $e');
  }

  // Ads paused while the app is fully free.
  // try {
  //   await AdsService.instance.init();
  // } catch (e) {
  //   if (kDebugMode) debugPrint('AdsService.init failed: $e');
  // }
}

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  VisibilityDetectorController.instance.updateInterval = const Duration(
    milliseconds: 120,
  );

  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);

  try {
    await FirebaseAnalytics.instance.logAppOpen();
  } catch (e) {
    if (kDebugMode) debugPrint('FirebaseAnalytics.logAppOpen failed: $e');
  }

  await initSupabaseIfConfigured();

  FirebaseFirestore.instance.settings = const Settings(
    persistenceEnabled: true,
    cacheSizeBytes: _firestoreCacheBytes,
  );

  FirebaseMessaging.onBackgroundMessage(_firebaseMessagingBackgroundHandler);

  await Future.wait<void>([
    EasyLocalization.ensureInitialized(),
    ServiceLocator().init(),
    _initAudioService(),
  ]);

  unawaited(
    SystemChrome.setPreferredOrientations([
      DeviceOrientation.portraitUp,
      DeviceOrientation.portraitDown,
    ]),
  );

  runApp(
    EasyLocalization(
      supportedLocales: const [Locale('en'), Locale('ar')],
      path: 'assets/lang',
      fallbackLocale: const Locale('en'),
      useOnlyLangCode: true,
      useFallbackTranslations: true,
      saveLocale: true,
      child: MultiBlocProvider(
        providers: [
          BlocProvider(create: (context) => ThemeCubit()),
          BlocProvider(create: (context) => CoachCubit()),
          BlocProvider(create: (context) => SleepTimerCubit()),
          BlocProvider(create: (context) => PlaybackSpeedCubit()),
          BlocProvider(create: (context) => PremiumPlayerCubit()),
          BlocProvider(create: (context) => PremiumCubit()..init()),
          BlocProvider(
            create: (context) =>
                FavBloc(sl<GetUserFavouriteUseCase>(), sl<ToggleFavUseCase>()),
          ),
          BlocProvider(
            create: (context) => OfflineLibraryCubit(sl<OfflineLibraryStore>()),
          ),
          BlocProvider(
            create: (context) =>
                ProfileBloc(
                  sl(),
                  sl(),
                  sl(),
                  sl(),
                  sl(),
                  sl(),
                  sl(),
                  sl(),
                  sl(),
                  sl(),
                  sl(),
                  sl(),
                  sl(),
                  sl(),
                  sl(),
                )..add(() {
                  final uid = FirebaseAuth.instance.currentUser?.uid ?? '';
                  if (uid.isEmpty) {
                    return const GetUserCompletedEvent();
                  }
                  return LoadListenerProfileEvent(uid: uid);
                }()),
          ),
          BlocProvider(
            create: (context) => HomeTalkerBloc(sl(), sl(), sl(), sl(), sl()),
          ),
          BlocProvider(create: (context) => PodcastBloc(sl(), sl(), sl())),
          BlocProvider(create: (context) => PublishBloc(sl(), sl())),
          BlocProvider(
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
          ),
        ],
        child: const MainApp(),
      ),
    ),
  );

  unawaited(_initDeferredServices());
}

class MainApp extends StatefulWidget {
  const MainApp({super.key});

  @override
  State<MainApp> createState() => _MainAppState();
}

class _MainAppState extends State<MainApp> {
  final AppLinks _appLinks = AppLinks();
  StreamSubscription? _sub;
  String? _syncedNativeLocale;

  @override
  void initState() {
    super.initState();
    _initDeepLinks();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final code = context.locale.languageCode;
    if (_syncedNativeLocale == code) return;
    _syncedNativeLocale = code;
    AppBrand.applyNativeLocale(context.locale);
  }

  Future<void> _initDeepLinks() async {
    try {
      final initialLink = await _appLinks.getInitialLinkString();
      if (initialLink != null) _handleLink(initialLink);
      _sub = _appLinks.uriLinkStream.listen(
        (uri) => _handleLink(uri.toString()),
      );
    } catch (e) {
      debugPrint("Deep link error: $e");
    }
  }

  void _handleLink(String link) {
    try {
      final uri = Uri.parse(link);
      final clubId = (uri.queryParameters['clubId'] ?? '').trim();
      final open = (uri.queryParameters['open'] ?? '').trim();
      final isClubLink =
          clubId.isNotEmpty ||
          open == 'clubs' ||
          (uri.scheme == 'liste' && uri.host == 'club');

      if (isClubLink) {
        var id = clubId;
        if (id.isEmpty && uri.pathSegments.isNotEmpty) {
          id = uri.pathSegments.last;
        }
        Future.delayed(const Duration(milliseconds: 500), () {
          if (!mounted) return;
          if (FirebaseAuth.instance.currentUser != null) {
            final query = id.isEmpty
                ? '${Routes.listenerHome}?open=clubs'
                : '${Routes.listenerHome}?open=clubs&clubId=$id';
            AppRouter.instance.router.go(query);
          } else {
            AppRouter.instance.router.go(Routes.login);
          }
        });
        return;
      }

      String? uuid;
      final type = uri.queryParameters['type'] ?? "";
      final channelId = uri.queryParameters['channelId'] ?? "";

      if (uri.host.contains('liste-2556d') ||
          (uri.scheme == 'liste' && uri.host == 'episode')) {
        uuid = uri.queryParameters['uuid'] ?? uri.pathSegments.last;
      } else if (uri.scheme == 'lovatoon') {
        uuid = (uri.host != 'uuid') ? uri.host : uri.pathSegments.last;
      }

      if (uuid != null && uuid.isNotEmpty) {
        Future.delayed(const Duration(milliseconds: 500), () {
          if (!mounted) return;
          if (FirebaseAuth.instance.currentUser != null) {
            AppRouter.instance.router.go(
              "${Routes.listenerHome}?episodeId=$uuid&type=$type&channelId=$channelId",
            );
          } else {
            AppRouter.instance.router.go(Routes.login);
          }
        });
      }
    } catch (e) {
      debugPrint("Error parsing deep link: $e");
    }
  }

  @override
  void dispose() {
    _sub?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<ThemeCubit, ThemeMode>(
      builder: (context, themeMode) {
        return MaterialApp.router(
          title: AppBrand.english,
          onGenerateTitle: (context) => 'app_name'.tr(context: context),
          debugShowCheckedModeBanner: false,
          theme: AppTheme.lightTheme,
          darkTheme: AppTheme.darkTheme,
          themeMode: themeMode,
          routerConfig: AppRouter.instance.router,
          localizationsDelegates: context.localizationDelegates,
          supportedLocales: context.supportedLocales,
          locale: context.locale,
          builder: (context, child) {
            final brightness = Theme.of(context).brightness;
            HomePageTheme.isDark = brightness == Brightness.dark;
            PlayerTheme.isDark = brightness == Brightness.dark;
            final isArabic = context.locale.languageCode == 'ar';
            SystemChrome.setApplicationSwitcherDescription(
              ApplicationSwitcherDescription(
                label: 'app_name'.tr(context: context),
                primaryColor: Theme.of(context).colorScheme.primary.toARGB32(),
              ),
            );
            return BlocListener<PremiumCubit, PremiumState>(
              listenWhen: (prev, next) => prev.isPremium != next.isPremium,
              listener: (context, state) {
                if (!state.isPremium) {
                  context.read<PremiumPlayerCubit>().clearForFreeUser();
                }
              },
              child: BlocListener<PremiumPlayerCubit, PremiumPlayerState>(
                listener: (context, state) {
                  final premium = context.read<PremiumCubit>().state.isPremium;
                  audioHandler.setSkipSilenceEnabled(
                    premium && state.skipSilence,
                  );
                  audioHandler.setNormalizeVolume(
                    premium && state.normalizeVolume,
                  );
                  audioHandler.setCrossfadeEnabled(premium && state.crossfade);
                },
                child: BlocListener<PlaybackSpeedCubit, PlaybackSpeedState>(
                  listener: (_, state) => audioHandler.setSpeed(state.speed),
                  child: Directionality(
                    textDirection: isArabic
                        ? ui.TextDirection.rtl
                        : ui.TextDirection.ltr,
                    child: _VideoOverlayBackBinder(
                      child: Stack(
                        fit: StackFit.expand,
                        children: [
                          child ?? const SizedBox.shrink(),
                          const VideoOverlayHost(),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }
}

class _VideoOverlayBackBinder extends StatefulWidget {
  const _VideoOverlayBackBinder({required this.child});

  final Widget child;

  @override
  State<_VideoOverlayBackBinder> createState() =>
      _VideoOverlayBackBinderState();
}

class _VideoOverlayBackBinderState extends State<_VideoOverlayBackBinder> {
  ChildBackButtonDispatcher? _dispatcher;
  var _callbackAttached = false;

  @override
  void initState() {
    super.initState();
    VideoOverlay.backBlocked.addListener(_syncDispatcher);
    WidgetsBinding.instance.addPostFrameCallback((_) => _syncDispatcher());
  }

  @override
  void dispose() {
    VideoOverlay.backBlocked.removeListener(_syncDispatcher);
    _detachCallback();
    _forgetDispatcher();
    super.dispose();
  }

  void _detachCallback() {
    if (!_callbackAttached) return;
    _dispatcher?.removeCallback(VideoOverlay.handleRootBack);
    _callbackAttached = false;
  }

  void _forgetDispatcher() {
    final dispatcher = _dispatcher;
    if (dispatcher == null) return;
    dispatcher.parent.forget(dispatcher);
  }

  void _syncDispatcher() {
    final navContext = AppRouter.instance.navigatorKey.currentContext;
    if (navContext == null || !navContext.mounted) return;
    final parent = Router.maybeOf(navContext)?.backButtonDispatcher;
    if (parent == null) return;

    _dispatcher ??= parent.createChildBackButtonDispatcher();
    if (VideoOverlay.backBlocked.value) {
      _dispatcher!.takePriority();
      if (!_callbackAttached) {
        _dispatcher!.addCallback(VideoOverlay.handleRootBack);
        _callbackAttached = true;
      }
    } else {
      _detachCallback();
      _forgetDispatcher();
    }
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
