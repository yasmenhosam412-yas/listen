import 'package:dartz/dartz.dart';
import 'package:liste/core/errors/failure.dart';
import 'package:liste/core/utils/enums.dart';
import 'package:liste/screens/listener_flow/user_home_tab/data/datasourse/local/local_datasourse_home.dart';
import 'package:liste/screens/listener_flow/user_home_tab/data/datasourse/remote/home_datasource.dart';
import 'package:liste/screens/listener_flow/user_home_tab/data/models/popular_content_model.dart';
import 'package:liste/screens/listener_flow/user_home_tab/domain/entity/last_listen.dart';
import 'package:liste/screens/listener_flow/user_home_tab/domain/entity/user_catgeories.dart';
import 'package:liste/screens/listener_flow/user_home_tab/domain/repositiory/home_repository.dart';

class HomeRepositoryImpl extends HomeRepository {
  final HomeDataSource remoteDataSource;
  final LocalDataSourceHome localDataSourceHome;

  HomeRepositoryImpl({
    required this.remoteDataSource,
    required this.localDataSourceHome,
  });

  @override
  Future<Either<Failure, UserCategoriesEntity>> getUserProfile(
    String uid,
  ) async {
    try {
      final result = await remoteDataSource.getUserProfileCategories(uid);
      return Right(result);
    } on ServerFailure catch (failure) {
      return Left(ServerFailure(failure.message));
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
      final result = await remoteDataSource.getPodcastByCategory(
        categories,
        lang,
        page: page,
        limitPerPage: limitPerPage,
      );
      return Right(result);
    } on ServerFailure catch (failure) {
      return Left(ServerFailure(failure.message));
    } catch (e) {
      return Left(ServerFailure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, List<PodcastSeriesModel>>> getSearchPodcast(
    String query,
    String lang,
  ) async {
    try {
      final result = await remoteDataSource.searchPodcasts(query, lang);
      return Right(result);
    } on ServerFailure catch (failure) {
      return Left(ServerFailure(failure.message));
    } catch (e) {
      return Left(ServerFailure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, List<EpisodeModel>>> getPodcastEpisodes(
    String uuid, {
    int page = 1,
    int limitPerPage = 25,
  }) async {
    try {
      final result = await remoteDataSource.getPodcastEpisodes(
        uuid,
        page: page,
        limitPerPage: limitPerPage,
      );
      return Right(result);
    } on ServerFailure catch (failure) {
      return Left(ServerFailure(failure.message));
    } catch (e) {
      return Left(ServerFailure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, EpisodeModel?>> getPodcastEpisode(String uuid) async {
    try {
      final result = await remoteDataSource.getPodcastEpisode(uuid);
      return Right(result);
    } on ServerFailure catch (failure) {
      return Left(ServerFailure(failure.message));
    } catch (e) {
      return Left(ServerFailure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, void>> saveLastListen(
    String uid,
    EpisodeModel lastEpisode,
    Duration progress,
  ) async {
    try {
      await remoteDataSource.saveLastListen(uid, lastEpisode, progress);
      return const Right(null);
    } on ServerFailure catch (failure) {
      return Left(ServerFailure(failure.message));
    } catch (e) {
      return Left(ServerFailure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, LastListenEntity>> getLastListen(String uid) async {
    try {
      final remoteData = await remoteDataSource.getLastListen(uid);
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

        await localDataSourceHome.saveLastListen(uid, episode, progress);
        return Right(entity);
      }

      final result = await localDataSourceHome.getLastListen(uid);
      return Right(result);
    } catch (e) {
      try {
        final localResult = await localDataSourceHome.getLastListen(uid);
        return Right(localResult);
      } catch (innerException) {
        return Left(ServerFailure(e.toString()));
      }
    }
  }

  @override
  Future<Either<Failure, EpisodeModel?>> getPodcastDeep(
    String uid,
    String type,
    String channelId,
  ) async {
    try {
      final right = await remoteDataSource.getPodcastDeep(uid, type, channelId);
      return Right(right);
    } on ServerFailure catch (failure) {
      return Left(ServerFailure(failure.message));
    } catch (e) {
      return Left(ServerFailure(e.toString()));
    }
  }
}
