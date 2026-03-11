import 'package:dartz/dartz.dart';
import 'package:liste/core/errors/failure.dart';
import 'package:liste/core/utils/enums.dart';
import 'package:liste/screens/listener_flow/user_home_tab/data/datasourse/local/local_datasourse_home.dart';
import 'package:liste/screens/listener_flow/user_home_tab/data/datasourse/remote/home_datasource.dart';
import 'package:liste/screens/listener_flow/user_home_tab/domain/entity/user_catgeories.dart';
import 'package:liste/screens/listener_flow/user_home_tab/domain/repositiory/home_repository.dart';

import '../../domain/entity/last_listen.dart';
import '../models/popular_content_model.dart';

class HomeRepositoryImpl extends HomeRepository {
  final HomeDataSource homeDataSource;
  final LocalDataSourceHome localDataSourceHome;

  HomeRepositoryImpl({
    required this.homeDataSource,
    required this.localDataSourceHome,
  });

  @override
  Future<Either<Failure, UserCategoriesEntity>> getUserProfile(
    String uid,
  ) async {
    try {
      final response = await homeDataSource.getUserProfileCategories(uid);
      return Right(response);
    } catch (e) {
      return Left(ServerFailure(e.toString()));
    }
  }

  // @override
  // Future<Either<Failure, PopularContentModel>> getPodcastByCategory(
  //   List<Genre> categories,
  //   String lang, {
  //   int page = 1,
  //   int limitPerPage = 10,
  // }) async {
  //   try {
  //     final response = await homeDataSource.getPodcastByCategory(
  //       categories,
  //       lang,
  //       limitPerPage: limitPerPage,
  //       page: page,
  //     );
  //     return Right(response);
  //   } catch (e) {
  //     return Left(ServerFailure(e.toString()));
  //   }
  // }

  @override
  Future<Either<Failure, LastListenEntity>> getLastListen(String uid) async {
    try {
      // Try to get from remote first to ensure it's synced across devices
      final remoteData = await homeDataSource.getLastListen(uid);
      if (remoteData != null) {
        final episode = EpisodeModel.fromJson(
          Map<String, dynamic>.from(remoteData['episode']),
        );
        final progress = Duration(milliseconds: remoteData['progress'] ?? 0);

        final entity = LastListenEntity(
          uid: uid,
          episodeModel: episode,
          position: progress,
        );

        // Sync to local
        await localDataSourceHome.saveLastListen(uid, episode, progress);
        return Right(entity);
      }

      final result = await localDataSourceHome.getLastListen(uid);
      return Right(result);
    } catch (e) {
      // Fallback to local if remote fails
      try {
        final localResult = await localDataSourceHome.getLastListen(uid);
        return Right(localResult);
      } catch (innerException) {
        return Left(AuthFailure(e.toString()));
      }
    }
  }

  @override
  Future<Either<Failure, void>> saveLastListen(
    String uid,
    EpisodeModel lastEpisode,
    Duration progress,
  ) async {
    try {
      // Save to both
      await localDataSourceHome.saveLastListen(uid, lastEpisode, progress);
      await homeDataSource.saveLastListen(uid, lastEpisode, progress);
      return const Right(null);
    } catch (e) {
      return Left(AuthFailure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, List<PodcastSeriesModel>>> getSearchPodcast(
    String query,
    String lang, {
    int page = 1,
    int limit = 20,
  }) async {
    try {
      final response = await homeDataSource.searchPodcasts(
        query,
        lang,
        page: page,
        limitPerPage: limit,
      );
      return Right(response);
    } catch (e) {
      return Left(ServerFailure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, PopularContentModel>> getPodcastByCategory(
    List<Genre> categories,
    String lang, {
    int page = 1,
    int limitPerPage = 10,
  }) async {
    try {
      final cacheKey = "popular_${lang}_$page";

      final cached = await localDataSourceHome.getCachedPodcasts(cacheKey);

      if (cached != null) {
        return Right(cached);
      }

      final result = await homeDataSource.getPodcastByCategory(
        categories,
        lang,
        page: page,
        limitPerPage: limitPerPage,
      );

      await localDataSourceHome.cachePodcasts(cacheKey, result);

      return Right(result);
    } catch (e) {
      return Left(ServerFailure(e.toString()));
    }
  }
}
