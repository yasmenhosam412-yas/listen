import 'dart:async';
import 'dart:ui' as ui;
import 'package:app_links/app_links.dart';
import 'package:audio_service/audio_service.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:liste/core/global/theme_cubit.dart';
import 'package:liste/core/routes/app_router.dart';
import 'package:liste/core/routes/routes.dart';
import 'package:liste/core/services/service_locator.dart';
import 'package:liste/core/theme/app_theme.dart';
import 'package:liste/screens/listener_flow/audio_books/presentation/controller/audiobook_bloc.dart';
import 'package:liste/screens/listener_flow/published_tab/presentation/manager/publish_bloc.dart';
import 'package:liste/screens/listener_flow/user_fav_tab/domian/usecases/get_user_favourites_usecases.dart';
import 'package:liste/screens/listener_flow/user_fav_tab/domian/usecases/toggle_fav_usecase.dart';
import 'package:liste/screens/listener_flow/user_fav_tab/presentation/controller/fav_bloc.dart';
import 'package:liste/screens/listener_flow/user_home_tab/presentation/controller/home_bloc.dart';
import 'package:liste/screens/listener_flow/user_profile_tab/presentation/controllers/profile_bloc.dart';
import 'package:liste/screens/listener_flow/user_profile_tab/presentation/controllers/profile_event.dart';
import 'package:liste/screens/talker_flow/home_tab/presentation/manager/home_talker_bloc.dart';
import 'package:liste/screens/talker_flow/podcasts_tab/presentation/manager/podcast_bloc.dart';
import 'package:liste/screens/talker_flow/podcasts_tab/presentation/manager/podcast_event.dart';
import 'package:upgrader/upgrader.dart';
import 'core/global/audio_handler.dart';
import 'core/services/notification_service.dart';
import 'firebase_options.dart';

late final PodcastAudioHandler audioHandler;

@pragma('vm:entry-point')
Future<void> _firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  debugPrint("Handling a background message: ${message.messageId}");
}

final FlutterLocalNotificationsPlugin flutterLocalNotificationsPlugin =
    FlutterLocalNotificationsPlugin();

const AndroidNotificationChannel channel = AndroidNotificationChannel(
  'high_importance_channel',
  'High Importance Notifications',
  description: 'This channel is used for important notifications.',
  importance: Importance.high,
);

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  await NotificationService().init();

  FirebaseMessaging.onBackgroundMessage(_firebaseMessagingBackgroundHandler);

  await flutterLocalNotificationsPlugin
      .resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin
      >()
      ?.createNotificationChannel(channel);

  await FirebaseMessaging.instance.setForegroundNotificationPresentationOptions(
    alert: true,
    badge: true,
    sound: true,
  );

  await EasyLocalization.ensureInitialized();
  await ServiceLocator().init();

  SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
    DeviceOrientation.portraitDown,
  ]);

  audioHandler = await AudioService.init(
    builder: () => PodcastAudioHandler(),
    config: const AudioServiceConfig(
      androidNotificationChannelId: 'com.yasmen.liste.channel.audio',
      androidNotificationChannelName: 'Podcast Player',
      androidNotificationOngoing: true,
      androidStopForegroundOnPause: true,
      androidNotificationIcon: 'mipmap/logo',
    ),
  );

  runApp(
    EasyLocalization(
      supportedLocales: const [Locale('en'), Locale('ar')],
      path: 'assets/lang',
      saveLocale: true,
      child: MultiBlocProvider(
        providers: [
          BlocProvider(create: (context) => ThemeCubit()),
          BlocProvider(
            create: (context) =>
                FavBloc(sl<GetUserFavouriteUseCase>(), sl<ToggleFavUseCase>()),
          ),
          BlocProvider(
            create: (context) => ProfileBloc(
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
            )..add(GetUserCompletedEvent()),
          ),
          BlocProvider(
            create: (context) => HomeTalkerBloc(sl(), sl(), sl(), sl(), sl()),
          ),
          BlocProvider(
            create: (context) =>
                PodcastBloc(sl(), sl(), sl())
                  ..add(GetPublishEpisodeTalkerEvent()),
          ),
          BlocProvider(create: (context) => PublishBloc(sl(), sl())),
          BlocProvider(create: (context) => AudiobookBloc(sl())),
          BlocProvider(
            create: (context) => HomeBloc(
              getPodcastPopularByCat: sl(),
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
}

class MainApp extends StatefulWidget {
  const MainApp({super.key});

  @override
  State<MainApp> createState() => _MainAppState();
}

class _MainAppState extends State<MainApp> {
  final AppLinks _appLinks = AppLinks();
  StreamSubscription? _sub;

  @override
  void initState() {
    super.initState();
    _initDeepLinks();
    _initFirebaseMessaging();
  }

  Future<void> _initFirebaseMessaging() async {
    FirebaseMessaging messaging = FirebaseMessaging.instance;

    NotificationSettings settings = await messaging.requestPermission(
      alert: true,
      badge: true,
      sound: true,
    );

    if (settings.authorizationStatus == AuthorizationStatus.authorized) {
      debugPrint('User granted permission');
    }

    try {
      String? token = await messaging.getToken();
      debugPrint("FCM Token: $token");
    } catch (e) {
      debugPrint("FCM Token Error: $e");
    }

    FirebaseMessaging.onMessage.listen((RemoteMessage message) {
      RemoteNotification? notification = message.notification;
      AndroidNotification? android = message.notification?.android;

      if (notification != null && android != null && !kIsWeb) {
        flutterLocalNotificationsPlugin.show(
          title: notification.title,
          body: notification.body,
          notificationDetails: NotificationDetails(
            android: AndroidNotificationDetails(
              channel.id,
              channel.name,
              channelDescription: channel.description,
              icon: 'mipmap/logo',
            ),
          ),
          id: notification.hashCode,
        );
      }
    });

    FirebaseMessaging.onMessageOpenedApp.listen((RemoteMessage message) {
      debugPrint("Message clicked!");
      _handleNotificationClick(message);
    });

    RemoteMessage? initialMessage = await FirebaseMessaging.instance
        .getInitialMessage();
    if (initialMessage != null) {
      _handleNotificationClick(initialMessage);
    }
  }

  void _handleNotificationClick(RemoteMessage message) {
    final episodeId = message.data['episodeId'] ?? message.data['uuid'];
    if (episodeId != null) {
      final type = message.data['type'] ?? "";
      final channelId = message.data['channelId'] ?? "";
      AppRouter.instance.router.go(
        "${Routes.listenerHome}?episodeId=$episodeId&type=$type&channelId=$channelId",
      );
    }
  }

  Future<void> _initDeepLinks() async {
    try {
      final initialLink = await _appLinks.getInitialLinkString();
      if (initialLink != null) {
        debugPrint("Initial Link Found: $initialLink");
        _handleLink(initialLink);
      }

      _sub = _appLinks.uriLinkStream.listen((uri) {
        debugPrint("Incoming Stream Link: $uri");
        _handleLink(uri.toString());
      });
    } on PlatformException {
      debugPrint("Failed to get deep link");
    }
  }

  void _handleLink(String link) {
    debugPrint("Processing Link: $link");
    try {
      final uri = Uri.parse(link);
      String? uuid;
      final type = uri.queryParameters['type'] ?? "";
      final channelId = uri.queryParameters['channelId'] ?? "";

      if (uri.host.contains('liste-2556d')) {
        uuid = uri.queryParameters['uuid'];
      } else if (uri.scheme == 'lovatoon') {
        if (uri.host.isNotEmpty && uri.host != 'uuid') {
          uuid = uri.host;
        } else if (uri.pathSegments.isNotEmpty) {
          uuid = uri.pathSegments.last;
        }
      } else if (uri.scheme == 'liste' && uri.host == 'episode') {
        uuid = uri.pathSegments.isNotEmpty
            ? uri.pathSegments.last
            : uri.queryParameters['uuid'];
      }

      if (uuid != null && uuid.isNotEmpty) {
        debugPrint("Extracted UUID for navigation: $uuid");

        Future.delayed(const Duration(milliseconds: 500), () {
          if (!mounted) return;

          try {
            final router = AppRouter.instance.router;
            if (FirebaseAuth.instance.currentUser != null) {
              debugPrint(
                "Deep link navigation: User logged in, going to listenerHome with episodeId=$uuid&type=$type&channelId=$channelId",
              );
              router.go(
                "${Routes.listenerHome}?episodeId=$uuid&type=$type&channelId=$channelId",
              );
            } else {
              debugPrint(
                "Deep link navigation: User not logged in, going to login",
              );
              router.go(Routes.login);
            }
          } catch (e) {
            debugPrint("Navigation error in deep link: $e");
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
          debugShowCheckedModeBanner: false,
          theme: AppTheme.lightTheme,
          darkTheme: AppTheme.darkTheme,
          themeMode: themeMode,
          routerConfig: AppRouter.instance.router,
          localizationsDelegates: context.localizationDelegates,
          supportedLocales: context.supportedLocales,
          locale: context.locale,
          builder: (context, child) {
            final isArabic = context.locale.languageCode == 'ar';
            return Directionality(
              textDirection:
                  isArabic ? ui.TextDirection.rtl : ui.TextDirection.ltr,
              child: UpgradeAlert(
                navigatorKey: AppRouter.instance.navigatorKey,
                barrierDismissible: false,
                showIgnore: false,
                showLater: false,
                showReleaseNotes: true,
                dialogStyle: UpgradeDialogStyle.material,
                upgrader: Upgrader(
                  durationUntilAlertAgain: const Duration(hours: 24),
                  debugDisplayAlways: false,
                  debugDisplayOnce: false,
                  storeController: UpgraderStoreController(
                    onAndroid: () => UpgraderPlayStore(),
                  ),
                ),
                child: child ?? const SizedBox.shrink(),
              ),
            );
          },
        );
      },
    );
  }
}
