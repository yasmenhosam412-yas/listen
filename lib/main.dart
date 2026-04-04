import 'dart:async';
import 'package:app_links/app_links.dart';
import 'package:audio_service/audio_service.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:liste/core/routes/app_router.dart';
import 'package:liste/core/routes/routes.dart';
import 'package:liste/core/services/service_locator.dart';
import 'package:liste/core/utils/app_colors.dart';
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
import 'package:quran_library/quran.dart';
import 'core/global/audio_handler.dart';
import 'firebase_options.dart';

late final PodcastAudioHandler audioHandler;

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);

  await EasyLocalization.ensureInitialized();
  await ServiceLocator().init();

  QuranLibrary().init();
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
            create: (context) => HomeTalkerBloc(sl(), sl(), sl(), sl()),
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
              getPodcastSearch: sl(), getPodcastEpisodesUseCase: sl(),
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

      if (uri.scheme == 'lovatoon') {
        if (uri.host.isNotEmpty && uri.host != 'uuid') {
          uuid = uri.host;
        } else if (uri.pathSegments.isNotEmpty) {
          uuid = uri.pathSegments.last;
        }
      } else if (uri.scheme == 'liste' && uri.host == 'episode') {
        uuid = uri.pathSegments.isNotEmpty
            ? uri.pathSegments.last
            : uri.queryParameters['uuid'];
      } else if (uri.host == 'liste-2556d.web.app') {
        uuid = uri.queryParameters['uuid'];
      }

      if (uuid != null && uuid.isNotEmpty) {
        debugPrint("Extracted UUID for navigation: $uuid");

        Future.delayed(const Duration(milliseconds: 1000), () {
          if (!mounted) return;

          try {
            final router = AppRouter.instance.router;
            if (FirebaseAuth.instance.currentUser != null) {
              debugPrint(
                "Deep link navigation: User logged in, going to listenerHome with episodeId=$uuid",
              );
              router.go("${Routes.listenerHome}?episodeId=$uuid");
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
    return MaterialApp.router(
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        scaffoldBackgroundColor: Colors.white,
        textSelectionTheme: TextSelectionThemeData(
          cursorColor: AppColors.primary2,
          selectionColor: AppColors.primary2.withValues(alpha: 0.3),
          selectionHandleColor: AppColors.primary2,
        ),
      ),
      routerConfig: AppRouter.instance.router,
      localizationsDelegates: context.localizationDelegates,
      supportedLocales: context.supportedLocales,
      locale: context.locale,
    );
  }
}
