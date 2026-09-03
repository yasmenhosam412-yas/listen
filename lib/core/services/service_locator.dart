import 'dart:convert';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:dio/dio.dart';
import 'package:dio_smart_retry/dio_smart_retry.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:get_it/get_it.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:liste/screens/auth/data/datasource/local/auth_local_datasource_impl.dart';
import 'package:liste/screens/auth/data/datasource/local/auth_local_datasourse.dart';
import 'package:liste/screens/auth/data/datasource/remote/auth_remote_datasource.dart';
import 'package:liste/screens/auth/data/datasource/remote/auth_remote_datasourse_impl.dart';
import 'package:liste/screens/auth/data/repositories/user_repository_impl.dart';
import 'package:liste/screens/auth/domain/repository/user_repository.dart';
import 'package:liste/screens/auth/domain/usecases/auto_login_usecase.dart';
import 'package:liste/screens/auth/domain/usecases/forget_pass_usecase.dart';
import 'package:liste/screens/auth/domain/usecases/get_user_type_usecase.dart';
import 'package:liste/screens/auth/domain/usecases/save_userdata_local_usecase.dart';
import 'package:liste/screens/auth/domain/usecases/user_login_usecase.dart';
import 'package:liste/screens/auth/domain/usecases/user_login_with_google_usecase.dart';
import 'package:liste/screens/auth/domain/usecases/user_signup_usecase.dart';
import 'package:liste/screens/auth/presentation/controller/auth_bloc.dart';
import 'package:liste/screens/listener_flow/offline_library/data/offline_library_store.dart';
import 'package:liste/screens/listener_flow/published_tab/presentation/manager/channel_details/episode_interaction_cache.dart';
import 'package:liste/screens/listener_flow/published_tab/data/data_sources/datasorce_published.dart';
import 'package:liste/screens/listener_flow/published_tab/data/data_sources/datasource_published_impl.dart';
import 'package:liste/screens/listener_flow/published_tab/data/repositories/published_repo_impl.dart';
import 'package:liste/screens/listener_flow/published_tab/domain/repositories/publsihed_repo.dart';
import 'package:liste/screens/listener_flow/published_tab/domain/use_cases/get_published_usecase.dart';
import 'package:liste/screens/listener_flow/published_tab/domain/use_cases/statics_usecase.dart';
import 'package:liste/screens/listener_flow/published_tab/presentation/manager/publish_bloc.dart';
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
import 'package:liste/screens/listener_flow/user_home_tab/domain/usecases/get_podcast_episodes_usecase.dart';
import 'package:liste/screens/listener_flow/user_home_tab/domain/usecases/get_podcast_search.dart';
import 'package:liste/screens/listener_flow/user_home_tab/domain/usecases/get_user_profile_usecase.dart';
import 'package:liste/screens/listener_flow/user_home_tab/domain/usecases/save_lastlisten_usecase.dart';
import 'package:liste/screens/listener_flow/user_home_tab/presentation/controller/home_bloc.dart';
import 'package:liste/screens/listener_flow/user_profile_tab/data/datasourse/remote_profile_datasourse.dart';
import 'package:liste/screens/listener_flow/user_profile_tab/data/datasourse/remote_profile_datasourse_impl.dart';
import 'package:liste/screens/listener_flow/user_profile_tab/data/repositories/profile_repository_impl.dart';
import 'package:liste/screens/listener_flow/user_profile_tab/domain/repositiory/pofile_repository.dart';
import 'package:liste/screens/listener_flow/user_profile_tab/domain/usecases/change_user_password_usecase.dart';
import 'package:liste/screens/listener_flow/user_profile_tab/domain/usecases/clear_user_progresses.dart';
import 'package:liste/screens/listener_flow/user_profile_tab/domain/usecases/delete_use_case.dart';
import 'package:liste/screens/listener_flow/user_profile_tab/domain/usecases/edit_plan_usecase.dart';
import 'package:liste/screens/listener_flow/user_profile_tab/domain/usecases/edit_user_profile_usecase.dart';
import 'package:liste/screens/listener_flow/user_profile_tab/domain/usecases/update_favourite_categories_usecase.dart';
import 'package:liste/screens/listener_flow/user_profile_tab/domain/usecases/get_completed_usecase.dart';
import 'package:liste/screens/listener_flow/user_profile_tab/domain/usecases/get_podcast_by_categories.dart';
import 'package:liste/screens/listener_flow/user_profile_tab/domain/usecases/get_podcast_episodes.dart';
import 'package:liste/screens/listener_flow/user_profile_tab/domain/usecases/get_user_plan_usercase.dart';
import 'package:liste/screens/listener_flow/user_profile_tab/domain/usecases/get_user_profile_usecase.dart';
import 'package:liste/screens/listener_flow/user_profile_tab/domain/usecases/save_completed_usecase.dart';
import 'package:liste/screens/listener_flow/user_profile_tab/domain/usecases/save_progress_usecase.dart';
import 'package:liste/screens/listener_flow/user_profile_tab/domain/usecases/save_user_plan_usecase.dart';
import 'package:liste/screens/listener_flow/user_profile_tab/presentation/controllers/profile_bloc.dart';
import 'package:liste/screens/talker_flow/home_tab/data/data_sources/data_source_home_talker.dart';
import 'package:liste/screens/talker_flow/home_tab/data/data_sources/data_source_talker_imple.dart';
import 'package:liste/screens/talker_flow/home_tab/data/repositories/home_talker_repo_impl.dart';
import 'package:liste/screens/talker_flow/home_tab/domain/repositories/home_talker_repo.dart';
import 'package:liste/screens/talker_flow/home_tab/domain/use_cases/create_podcast_usecase.dart';
import 'package:liste/screens/talker_flow/home_tab/domain/use_cases/delete_podcast_usecase.dart';
import 'package:liste/screens/talker_flow/home_tab/domain/use_cases/get_podcast_usecase.dart';
import 'package:liste/screens/talker_flow/home_tab/domain/use_cases/puplish_podast_usecase.dart';
import 'package:liste/screens/talker_flow/home_tab/domain/use_cases/update_podcast_usecase.dart';
import 'package:liste/screens/talker_flow/home_tab/presentation/manager/home_talker_bloc.dart';
import 'package:liste/screens/talker_flow/podcasts_tab/data/data_sources/talker_data_source.dart';
import 'package:liste/screens/talker_flow/podcasts_tab/data/data_sources/talker_data_source_impl.dart';
import 'package:liste/screens/talker_flow/podcasts_tab/data/repositories/podacst_repo_impl.dart';
import 'package:liste/screens/talker_flow/podcasts_tab/domain/repositories/podcast_repo.dart';
import 'package:liste/screens/talker_flow/podcasts_tab/domain/use_cases/delete_episode_usecase.dart';
import 'package:liste/screens/talker_flow/podcasts_tab/domain/use_cases/update_episode_usecase.dart';
import 'package:liste/screens/talker_flow/podcasts_tab/presentation/manager/podcast_bloc.dart';

import 'package:liste/core/services/elevenlabs_service.dart';
import 'package:liste/screens/admin_flow/stories/data/data_sources/stories_remote_datasource.dart';
import 'package:liste/screens/admin_flow/stories/data/data_sources/stories_remote_datasource_impl.dart';
import 'package:liste/screens/admin_flow/stories/data/repositories/stories_repo_impl.dart';
import 'package:liste/screens/admin_flow/stories/domain/repositories/stories_repo.dart';
import 'package:liste/screens/admin_flow/stories/domain/usecases/generate_story_audio_usecase.dart';
import 'package:liste/screens/admin_flow/stories/domain/usecases/get_stories_usecase.dart';
import 'package:liste/screens/admin_flow/stories/domain/usecases/save_story_usecase.dart';
import 'package:liste/screens/admin_flow/stories/presentation/controller/stories_bloc.dart';

import '../../screens/listener_flow/user_home_tab/domain/usecases/clear_search_history_usecase.dart';
import '../../screens/listener_flow/user_home_tab/domain/usecases/get_podcast_by_category.dart';
import '../../screens/listener_flow/user_home_tab/domain/usecases/get_podcast_by_genres.dart';
import '../../screens/listener_flow/user_home_tab/domain/usecases/get_podcast_deep_usecase.dart';
import '../../screens/listener_flow/user_home_tab/domain/usecases/get_podcast_episode_usecase.dart';
import '../../screens/listener_flow/user_home_tab/domain/usecases/get_search_history_usecase.dart';
import '../../screens/listener_flow/user_home_tab/domain/usecases/remove_search_query_usecase.dart';
import '../../screens/listener_flow/user_home_tab/domain/usecases/save_search_history_usecase.dart';
import '../../screens/listener_flow/user_profile_tab/domain/usecases/get_user_progress.dart';
import '../../screens/talker_flow/podcasts_tab/domain/use_cases/get_user_published_usecase.dart';

final sl = GetIt.instance;
const bool _enableNetworkUsageLogs = false;

class ServiceLocator {
  static const String _podcastCacheBox = 'podcast_cache';
  static const int _maxPodcastCacheEntries = 60;

  Future<void> init() async {
    await Hive.initFlutter();

    final podcastBox = await _openPodcastCacheBox();
    await _prunePodcastCacheIfNeeded(podcastBox);
    final flagsBox = await _openNamedBox(EpisodeInteractionCache.boxName);
    await EpisodeInteractionCache.instance.attachBox(flagsBox);

    sl.registerLazySingleton<Box>(() => podcastBox);
    sl.registerLazySingleton<OfflineLibraryStore>(OfflineLibraryStore.new);

    sl.registerLazySingleton(() => FirebaseAuth.instance);
    sl.registerLazySingleton(() => FirebaseFirestore.instance);

    // Web client ID (client_type: 3) is required so authenticate() returns an
    // idToken that Firebase Auth can accept.
    const googleServerClientId =
        '844840467225-9hvaodmf1smno18ufcho8sctob3s7ok2.apps.googleusercontent.com';
    final googleSignIn = GoogleSignIn.instance;
    await googleSignIn.initialize(serverClientId: googleServerClientId);
    sl.registerLazySingleton<GoogleSignIn>(() => googleSignIn);

    // 🔵 Performance: Configure Dio with timeouts and Smart Retry
    final dio = Dio(
      BaseOptions(
        connectTimeout: const Duration(seconds: 10),
        receiveTimeout: const Duration(seconds: 15),
        sendTimeout: const Duration(seconds: 10),
      ),
    );

    dio.interceptors.add(
      RetryInterceptor(
        dio: dio,
        logPrint: print,
        retries: 2,
        retryDelays: const [Duration(seconds: 2), Duration(seconds: 5)],
        retryableExtraStatuses: {429}, // Taddy API Rate Limit
      ),
    );
    if (kDebugMode && _enableNetworkUsageLogs) {
      dio.interceptors.add(_NetworkUsageInterceptor());
    }

    sl.registerLazySingleton(() => dio);

    sl.registerLazySingleton(() => FlutterSecureStorage());
    sl.registerLazySingleton<AuthRemoteDataSource>(
      () => AuthRemoteDataSourceImpl(
        auth: sl(),
        firestore: sl(),
        googleSignIn: sl(),
      ),
    );

    sl.registerLazySingleton<AuthLocalDataSource>(
      () => AuthLocalDataSourceImpl(flutterSecureStorage: sl()),
    );
    sl.registerLazySingleton<HomeDataSource>(
      () => HomeDataSourceImpl(sl(), auth: sl(), firestore: sl()),
    );
    sl.registerLazySingleton<LocalDataSourceHome>(
      () => LocalDataSourseHomeImpl(sl()),
    );

    sl.registerLazySingleton<RemoteDataSourceFav>(
      () => RemoteDataSourceFavImpl(auth: sl(), dio: sl(), firestore: sl()),
    );
    sl.registerLazySingleton<RemoteProfileDataSourse>(
      () => RemoteProfileDataSourceImpl(firebaseFirestore: sl(), dio: sl()),
    );
    sl.registerLazySingleton<DataSourceHomeTalker>(
      () => DataSourceTalkerImpl(firebaseAuth: sl(), firebaseFirestore: sl()),
    );
    sl.registerLazySingleton<DataSourcePublished>(
      () => DataSourcePublishImpl(firebaseFirestore: sl()),
    );

    sl.registerLazySingleton<TalkerDataSource>(
      () => TalkerDataSourceImpl(firebaseAuth: sl(), firebaseFirestore: sl()),
    );

    sl.registerLazySingleton<UserRepository>(
      () => UserRepositoryImpl(remoteDataSource: sl(), localDataSource: sl()),
    );
    sl.registerLazySingleton<HomeRepository>(
      () =>
          HomeRepositoryImpl(remoteDataSource: sl(), localDataSourceHome: sl()),
    );
    sl.registerLazySingleton<ProfileRepository>(
      () => ProfileRepoImpl(remoteProfileDataSourse: sl()),
    );
    sl.registerLazySingleton<FavRepo>(
      () => FavRepoImpl(remoteDataSourceFav: sl()),
    );
    sl.registerLazySingleton<HomeTalkerRepo>(
      () => HomeTalkerRepoImpl(dataSourceHomeTalker: sl()),
    );
    sl.registerLazySingleton<PodcastRepo>(
      () => PodcastRepoImpl(talkerDataSource: sl()),
    );
    sl.registerLazySingleton<PublishedRepo>(
      () => PublishedRepoImpl(dataSourcePublished: sl()),
    );

    sl.registerLazySingleton(() => ToggleFavUseCase(favRepo: sl()));
    sl.registerLazySingleton(() => UserSignupUseCase(userRepository: sl()));
    sl.registerLazySingleton(() => UserLoginUseCase(userRepository: sl()));
    sl.registerLazySingleton(
      () => UserLoginWithGoogleUseCase(userRepository: sl()),
    );
    sl.registerLazySingleton(() => UserForgetPassUseCase(userRepository: sl()));
    sl.registerLazySingleton(() => AutoLoginUseCase(userRepository: sl()));
    sl.registerLazySingleton(() => GetUserTypeUseCase(userRepository: sl()));
    sl.registerLazySingleton(() => GetPodcastEpisodesUseCase(sl()));
    sl.registerLazySingleton(
      () => SaveUserDatalocalUseCase(userRepository: sl()),
    );
    sl.registerLazySingleton(
      () => GetUserProfileCategoriesUseCase(homeRepository: sl()),
    );
    sl.registerLazySingleton(() => GetPodcastEpisodes(profileRepository: sl()));
    sl.registerLazySingleton(() => GetUserFavouriteUseCase(favRepo: sl()));
    sl.registerLazySingleton(() => GetPodcastByCategory(homeRepository: sl()));
    sl.registerLazySingleton(() => GetPodcastByGenres(homeRepository: sl()));
    sl.registerLazySingleton(() => GetLastListenUseCase(homeRepository: sl()));
    sl.registerLazySingleton(() => SaveLastListenUseCase(homeRepository: sl()));
    sl.registerLazySingleton(() => GetPodcastSearch(homeRepository: sl()));
    sl.registerLazySingleton(
      () => SaveUserPlanUseCase(profileRepository: sl()),
    );
    sl.registerLazySingleton(() => GetPodcastEpisodeUseCase(sl()));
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
    sl.registerLazySingleton(
      () => EditUserProfileUseCase(profileRepository: sl()),
    );
    sl.registerLazySingleton(
      () => UpdateFavouriteCategoriesUseCase(profileRepository: sl()),
    );
    sl.registerLazySingleton(
      () => ChangeUserPasswordUseCase(profileRepository: sl()),
    );
    sl.registerLazySingleton(() => GetUserPlanUseCase(profileRepository: sl()));
    sl.registerLazySingleton(() => EditPlanUseCase(profileRepository: sl()));
    sl.registerLazySingleton(() => GetUserProgress(profileRepository: sl()));
    sl.registerLazySingleton(() => PublishPodcastUseCase(homeTalkerRepo: sl()));
    sl.registerLazySingleton(() => CreatePodcastUsecase(homeTalkerRepo: sl()));
    sl.registerLazySingleton(() => UpdatePodcastUsecase(homeTalkerRepo: sl()));
    sl.registerLazySingleton(() => GetPodcastUsecase(homeTalkerRepo: sl()));
    sl.registerLazySingleton(() => DeletePodcastUsecase(homeTalkerRepo: sl()));
    sl.registerLazySingleton(() => GetUserPublishedUseCase(podcastRepo: sl()));
    sl.registerLazySingleton(() => GetAllPublishedUseCase(publishedRepo: sl()));
    sl.registerLazySingleton(() => StaticsUSeCase(publishedRepo: sl()));
    sl.registerLazySingleton(() => DeleteEpisodeUsecase(podcastRepo: sl()));
    sl.registerLazySingleton(() => UpdateEpisodeUseCase(repository: sl()));
    sl.registerLazySingleton(() => DeleteUseCase(profileRepository: sl()));
    sl.registerLazySingleton(
      () => ClearUserProgresses(profileRepository: sl()),
    );

    sl.registerLazySingleton(() => GetPodcastDeepUsecase(homeRepository: sl()));
    sl.registerLazySingleton(
      () => SaveSearchHistoryUseCase(homeRepository: sl()),
    );
    sl.registerLazySingleton(
      () => GetSearchHistoryUseCase(homeRepository: sl()),
    );
    sl.registerLazySingleton(
      () => ClearSearchHistoryUseCase(homeRepository: sl()),
    );
    sl.registerLazySingleton(
      () => RemoveSearchQueryUseCase(homeRepository: sl()),
    );

    sl.registerFactory(
      () => AuthBloc(
        userSignupUseCase: sl(),
        userLoginUseCase: sl(),
        userLoginWithGoogleUseCase: sl(),
        userForgetPassUseCase: sl(),
        autoLoginUseCase: sl(),
        saveUserDatalocalUseCase: sl(),
        getUserTypeUseCase: sl(),
      ),
    );
    sl.registerFactory(
      () => HomeBloc(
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
    );

    sl.registerFactory(
      () => ProfileBloc(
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
      ),
    );
    sl.registerFactory(() => FavBloc(sl(), sl()));
    sl.registerFactory(() => HomeTalkerBloc(sl(), sl(), sl(), sl(), sl()));
    sl.registerFactory(() => PodcastBloc(sl(), sl(), sl()));
    sl.registerFactory(() => PublishBloc(sl(), sl()));

    sl.registerLazySingleton(() => ElevenLabsService(auth: sl()));
    sl.registerLazySingleton<StoriesRemoteDatasource>(
      () => StoriesRemoteDatasourceImpl(elevenLabsService: sl()),
    );
    sl.registerLazySingleton<StoriesRepo>(
      () => StoriesRepoImpl(remoteDatasource: sl()),
    );
    sl.registerLazySingleton(() => GetStoriesUsecase(storiesRepo: sl()));
    sl.registerLazySingleton(() => SaveStoryUsecase(storiesRepo: sl()));
    sl.registerLazySingleton(
      () => GenerateStoryAudioUsecase(storiesRepo: sl()),
    );
    sl.registerFactory(
      () => StoriesBloc(
        getStoriesUsecase: sl(),
        saveStoryUsecase: sl(),
        generateStoryAudioUsecase: sl(),
      ),
    );
  }

  /// Recovers from a corrupted Hive file (common reason users must clear app data).
  Future<Box> _openPodcastCacheBox() => _openNamedBox(_podcastCacheBox);

  Future<Box> _openNamedBox(String name) async {
    try {
      return await Hive.openBox(name);
    } catch (e, st) {
      if (kDebugMode) {
        debugPrint('Hive open failed ($name), recreating box: $e\n$st');
      }
      try {
        await Hive.deleteBoxFromDisk(name);
      } catch (_) {}
      return Hive.openBox(name);
    }
  }

  /// Prevents unbounded Hive growth from slowing cold starts.
  Future<void> _prunePodcastCacheIfNeeded(Box box) async {
    try {
      if (box.length <= _maxPodcastCacheEntries) return;
      if (kDebugMode) {
        debugPrint(
          'Pruning podcast_cache (${box.length} > $_maxPodcastCacheEntries)',
        );
      }
      await box.clear();
    } catch (e) {
      if (kDebugMode) debugPrint('Hive prune failed: $e');
    }
  }
}

class _NetworkUsageInterceptor extends Interceptor {
  static int _totalUploadBytes = 0;
  static int _totalDownloadBytes = 0;

  int _estimateRequestBytes(RequestOptions options) {
    var bytes = 0;
    final data = options.data;
    if (data == null) return bytes;
    if (data is String) return utf8.encode(data).length;
    if (data is List<int>) return data.length;
    try {
      return utf8.encode(jsonEncode(data)).length;
    } catch (_) {
      return 0;
    }
  }

  int _estimateResponseBytes(Response<dynamic> response) {
    final headerLength = int.tryParse(
      response.headers.value(Headers.contentLengthHeader) ?? '',
    );
    if (headerLength != null && headerLength >= 0) return headerLength;

    final data = response.data;
    if (data == null) return 0;
    if (data is String) return utf8.encode(data).length;
    if (data is List<int>) return data.length;
    try {
      return utf8.encode(jsonEncode(data)).length;
    } catch (_) {
      return 0;
    }
  }

  String _toKb(int bytes) => (bytes / 1024).toStringAsFixed(1);

  @override
  void onResponse(Response response, ResponseInterceptorHandler handler) {
    final up = _estimateRequestBytes(response.requestOptions);
    final down = _estimateResponseBytes(response);
    _totalUploadBytes += up;
    _totalDownloadBytes += down;

    debugPrint(
      '[NET] ${response.requestOptions.method} ${response.requestOptions.uri}'
      ' | up=${_toKb(up)}KB down=${_toKb(down)}KB'
      ' | totalUp=${_toKb(_totalUploadBytes)}KB totalDown=${_toKb(_totalDownloadBytes)}KB',
    );
    super.onResponse(response, handler);
  }

  @override
  void onError(DioException err, ErrorInterceptorHandler handler) {
    final up = _estimateRequestBytes(err.requestOptions);
    _totalUploadBytes += up;
    debugPrint(
      '[NET][ERR] ${err.requestOptions.method} ${err.requestOptions.uri}'
      ' | status=${err.response?.statusCode}'
      ' | up=${_toKb(up)}KB'
      ' | totalUp=${_toKb(_totalUploadBytes)}KB totalDown=${_toKb(_totalDownloadBytes)}KB',
    );
    super.onError(err, handler);
  }
}
