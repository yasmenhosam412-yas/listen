import 'package:easy_localization/easy_localization.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:liste/core/routes/app_router.dart';
import 'package:liste/core/services/service_locator.dart';
import 'package:liste/core/utils/app_colors.dart';
import 'package:liste/screens/listener_flow/published_tab/presentation/manager/publish_bloc.dart';
import 'package:liste/screens/listener_flow/user_fav_tab/domian/usecases/get_user_favourites_usecases.dart';
import 'package:liste/screens/listener_flow/user_fav_tab/domian/usecases/toggle_fav_usecase.dart';
import 'package:liste/screens/listener_flow/user_fav_tab/presentation/controller/fav_bloc.dart';
import 'package:liste/screens/listener_flow/user_fav_tab/presentation/controller/fav_event.dart';
import 'package:liste/screens/listener_flow/user_profile_tab/domain/usecases/get_completed_usecase.dart';
import 'package:liste/screens/listener_flow/user_profile_tab/presentation/controllers/profile_bloc.dart';
import 'package:liste/screens/listener_flow/user_profile_tab/presentation/controllers/profile_event.dart';
import 'package:liste/screens/talker_flow/home_tab/presentation/manager/home_talker_bloc.dart';
import 'package:liste/screens/talker_flow/podcasts_tab/presentation/manager/podcast_bloc.dart';
import 'package:liste/screens/talker_flow/podcasts_tab/presentation/manager/podcast_event.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp();
  await EasyLocalization.ensureInitialized();
  ServiceLocator().init();

  SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
    DeviceOrientation.portraitDown,
  ]);

  runApp(
    EasyLocalization(
      supportedLocales: const [Locale('en'), Locale('ar')],
      path: 'assets/lang',
      saveLocale: true,
      startLocale: Locale("en"),
      fallbackLocale: const Locale('en'),
      child: MultiBlocProvider(
        providers: [
          BlocProvider(
            create: (context) =>
                FavBloc(sl<GetUserFavouriteUseCase>(), sl<ToggleFavUseCase>())
                  ..add(GetAllFav()),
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
            )..add(GetUserCompletedEvent()),
          ),
          BlocProvider(create: (context) => HomeTalkerBloc(sl())),
          BlocProvider(
            create: (context) =>
                PodcastBloc(sl())..add(GetPublishEpisodeTalkerEvent()),
          ),
          BlocProvider(create: (context) => PublishBloc(sl(), sl())),
        ],
        child: MainApp(),
      ),
    ),
  );
}

class MainApp extends StatelessWidget {
  const MainApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        scaffoldBackgroundColor: Colors.white,
        textSelectionTheme: TextSelectionThemeData(
          cursorColor: AppColors.primary2,
          selectionColor: AppColors.primary2.withOpacity(0.3),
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
