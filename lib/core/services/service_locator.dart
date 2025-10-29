import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:dio/dio.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:get_it/get_it.dart';
import 'package:hive/hive.dart';
import 'package:liste/screens/auth/data/datasource/local/auth_local_datasource_impl.dart';
import 'package:liste/screens/auth/data/datasource/local/auth_local_datasourse.dart';
import 'package:liste/screens/auth/data/datasource/remote/auth_remote_datasource.dart';
import 'package:liste/screens/auth/data/datasource/remote/auth_remote_datasourse_impl.dart';
import 'package:liste/screens/auth/data/repositories/user_repository_impl.dart';
import 'package:liste/screens/auth/domain/repository/user_repository.dart';
import 'package:liste/screens/auth/domain/usecases/auto_login_usecase.dart';
import 'package:liste/screens/auth/domain/usecases/forget_pass_usecase.dart';
import 'package:liste/screens/auth/domain/usecases/save_userdata_local_usecase.dart';
import 'package:liste/screens/auth/domain/usecases/user_login_usecase.dart';
import 'package:liste/screens/auth/domain/usecases/user_signup_usecase.dart';
import 'package:liste/screens/auth/presentation/controller/auth_bloc.dart';
import 'package:liste/screens/listener_flow/user_fav_tab/data/datasourse/remote_data_source_impl.dart';
import 'package:liste/screens/listener_flow/user_fav_tab/data/datasourse/remote_datasourse_fav.dart';
import 'package:liste/screens/listener_flow/user_fav_tab/data/repos/fav_repo_impl.dart';
import 'package:liste/screens/listener_flow/user_fav_tab/domian/repos/fav_repo.dart';
import 'package:liste/screens/listener_flow/user_fav_tab/domian/usecases/get_user_favourites_usecases.dart';
import 'package:liste/screens/listener_flow/user_fav_tab/domian/usecases/toggle_fav_usecase.dart';
import 'package:liste/screens/listener_flow/user_fav_tab/presentation/controller/fav_bloc.dart';
import 'package:liste/screens/listener_flow/user_home_tab/data/datasourse/local/local_datasource_home_impl.dart';
import 'package:liste/screens/listener_flow/user_home_tab/data/datasourse/local/local_datasourse_home.dart';
import 'package:liste/screens/listener_flow/user_home_tab/data/datasourse/remote/home_datasource.dart';
import 'package:liste/screens/listener_flow/user_home_tab/data/datasourse/remote/home_datasource_impl.dart';
import 'package:liste/screens/listener_flow/user_home_tab/data/repositories/home_repository_impl.dart';
import 'package:liste/screens/listener_flow/user_home_tab/domain/repositiory/home_repository.dart';
import 'package:liste/screens/listener_flow/user_home_tab/domain/usecases/get_lastlisten_usecase.dart';
import 'package:liste/screens/listener_flow/user_home_tab/domain/usecases/get_podcast_search.dart';
import 'package:liste/screens/listener_flow/user_home_tab/domain/usecases/get_user_profile_usecase.dart';
import 'package:liste/screens/listener_flow/user_home_tab/domain/usecases/save_lastlisten_usecase.dart';
import 'package:liste/screens/listener_flow/user_home_tab/presentation/controller/home_bloc.dart';
import 'package:liste/screens/listener_flow/user_music_tab/data/datasourse/data_source_remote_music.dart';
import 'package:liste/screens/listener_flow/user_music_tab/data/datasourse/remote_data_source_impl.dart';
import 'package:liste/screens/listener_flow/user_music_tab/data/repositories/music_repo_impl.dart';
import 'package:liste/screens/listener_flow/user_music_tab/domain/repositiory/music_repo.dart';
import 'package:liste/screens/listener_flow/user_music_tab/domain/usecases/delete_progress_usecase.dart';
import 'package:liste/screens/listener_flow/user_music_tab/domain/usecases/get_pregresses_usecase.dart';
import 'package:liste/screens/listener_flow/user_music_tab/domain/usecases/save_progresses_usecase.dart';
import 'package:liste/screens/listener_flow/user_music_tab/presentation/controller/music_bloc.dart';
import 'package:liste/screens/listener_flow/user_profile_tab/data/datasourse/remote_profile_datasourse.dart';
import 'package:liste/screens/listener_flow/user_profile_tab/data/datasourse/remote_profile_datasourse_impl.dart';
import 'package:liste/screens/listener_flow/user_profile_tab/data/repositories/profile_repository_impl.dart';
import 'package:liste/screens/listener_flow/user_profile_tab/domain/repositiory/pofile_repository.dart';
import 'package:liste/screens/listener_flow/user_profile_tab/domain/usecases/get_completed_usecase.dart';
import 'package:liste/screens/listener_flow/user_profile_tab/domain/usecases/get_podcast_by_categories.dart';
import 'package:liste/screens/listener_flow/user_profile_tab/domain/usecases/get_user_plan_usercase.dart';
import 'package:liste/screens/listener_flow/user_profile_tab/domain/usecases/get_user_profile_usecase.dart';
import 'package:liste/screens/listener_flow/user_profile_tab/domain/usecases/save_completed_usecase.dart';
import 'package:liste/screens/listener_flow/user_profile_tab/domain/usecases/save_progress_usecase.dart';
import 'package:liste/screens/listener_flow/user_profile_tab/domain/usecases/save_user_plan_usecase.dart';
import 'package:liste/screens/listener_flow/user_profile_tab/presentation/controllers/profile_bloc.dart';

import '../../screens/listener_flow/user_home_tab/domain/usecases/getPodcastByCategory.dart';
import '../../screens/listener_flow/user_profile_tab/domain/usecases/get_user_progress.dart';

final sl = GetIt.instance;

class ServiceLocator {
  Future<void> init() async {
    sl.registerLazySingleton(() => FirebaseAuth.instance);
    sl.registerLazySingleton(() => FirebaseFirestore.instance);
    sl.registerLazySingleton(() => Dio());
    sl.registerLazySingleton(() => FlutterSecureStorage());
    sl.registerLazySingleton<AuthRemoteDataSource>(
      () => AuthRemoteDataSourceImpl(auth: sl(), firestore: sl()),
    );
    sl.registerLazySingleton<AuthLocalDataSource>(
      () => AuthLocalDataSourceImpl(flutterSecureStorage: sl()),
    );
    sl.registerLazySingleton<HomeDataSource>(
      () => HomeDataSourceImpl(auth: sl(), firestore: sl(), sl()),
    );
    sl.registerLazySingleton<LocalDataSourceHome>(
      () => LocalDataSourseHomeImpl(firestore: sl()),
    );
    sl.registerLazySingleton<RemoteProfileDataSourse>(
      () => RemoteProfileDataSourseImple(firebaseFirestore: sl(), dio: sl()),
    );
    sl.registerLazySingleton<RemoteDataSourceFav>(
      () => RemoteDataSourceFavImpl(auth: sl(), dio: sl(), firestore: sl()),
    );

    final progressBox = Hive.isBoxOpen('audioProgress')
        ? Hive.box('audioProgress')
        : await Hive.openBox('audioProgress');

    sl.registerLazySingleton<MusicRemoteDataSource>(
      () => MusicDataSourceImpl(progressBox: progressBox),
    );

    sl.registerLazySingleton<UserRepository>(
      () => UserRepositoryImpl(remoteDataSource: sl(), localDataSource: sl()),
    );
    sl.registerLazySingleton<HomeRepository>(
      () => HomeRepositoryImpl(homeDataSource: sl(), localDataSourceHome: sl()),
    );
    sl.registerLazySingleton<ProfileRepository>(
      () => ProfileRepoImpl(remoteProfileDataSourse: sl()),
    );
    sl.registerLazySingleton<MusicRepository>(
      () => MusicRepoImpl(musicRemoteDataSource: sl()),
    );
    sl.registerLazySingleton<FavRepo>(
      () => FavRepoImpl(remoteDataSourceFav: sl()),
    );

    sl.registerLazySingleton(() => ToggleFavUseCase(favRepo: sl()));
    sl.registerLazySingleton(() => UserSignupUseCase(userRepository: sl()));
    sl.registerLazySingleton(() => UserLoginUseCase(userRepository: sl()));
    sl.registerLazySingleton(() => UserForgetPassUseCase(userRepository: sl()));
    sl.registerLazySingleton(() => AutoLoginUseCase(userRepository: sl()));
    sl.registerLazySingleton(
      () => SaveUserDatalocalUseCase(userRepository: sl()),
    );
    sl.registerLazySingleton(
      () => GetUserProfileCategoriesUseCase(homeRepository: sl()),
    );
    sl.registerLazySingleton(() => GetUserFavouriteUseCase(favRepo: sl()));
    sl.registerLazySingleton(() => GetPadcastByCatgeory(homeRepository: sl()));
    sl.registerLazySingleton(() => GetLastListenUseCase(homeRepository: sl()));
    sl.registerLazySingleton(() => SaveLastListenUseCase(homeRepository: sl()));
    sl.registerLazySingleton(() => GetPodcastSearch(homeRepository: sl()));
    sl.registerLazySingleton(
      () => SaveUserPlanUseCase(profileRepository: sl()),
    );
    sl.registerLazySingleton(
      () => GetPodcastByCategories(profileRepository: sl()),
    );
    sl.registerLazySingleton(
      () => GetUserProfileUseCase(profileRepositort: sl()),
    );
    sl.registerLazySingleton(
      () => SaveCompletedUseCase(profileRepository: sl()),
    );
    sl.registerLazySingleton(
      () => GetCompletedUseCase(profileRepository: sl()),
    );
    sl.registerLazySingleton(
      () => SaveUserProgressUseCase(profileRepository: sl()),
    );
    sl.registerLazySingleton(() => GetUserPlanUseCase(profileRepository: sl()));
    sl.registerLazySingleton(() => GetUserProgress(profileRepository: sl()));
    sl.registerLazySingleton(
      () => SaveProgressesUrlUseCase(musicRepositroy: sl()),
    );
    sl.registerLazySingleton(() => GetProgressUseCase(musicRepository: sl()));
    sl.registerLazySingleton(
      () => DeleteProgressUseCase(musicRepository: sl()),
    );

    sl.registerFactory(() => AuthBloc(sl(), sl(), sl(), sl(), sl()));
    sl.registerFactory(
      () => HomeBloc(
        getUserProfileUseCase: sl(),
        getPodcastPopularByCat: sl(),
        saveLastListenUseCase: sl(),
        getLastListenUseCase: sl(),
        getPodcastSearch: sl(),
      ),
    );

    sl.registerFactory(
      () => ProfileBloc(sl(), sl(), sl(), sl(), sl(), sl(), sl(), sl()),
    );
    sl.registerFactory(() => MusicBloc(sl(), sl(), sl()));
    sl.registerFactory(() => FavBloc(sl(), sl()));
  }
}
