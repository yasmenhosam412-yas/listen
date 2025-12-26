import 'package:dartz/dartz.dart';
import 'package:liste/core/errors/failure.dart';
import 'package:liste/core/utils/enums.dart';
import 'package:liste/screens/listener_flow/user_fav_tab/data/models/fav_model.dart';
import 'package:liste/screens/listener_flow/user_home_tab/data/datasourse/local/local_datasourse_home.dart';
import 'package:liste/screens/listener_flow/user_home_tab/data/datasourse/remote/home_datasource.dart';
import 'package:liste/screens/listener_flow/user_home_tab/data/models/search_responce.dart';
import 'package:liste/screens/listener_flow/user_home_tab/domain/entity/podcast_entity.dart';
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

  @override
  Future<Either<Failure, PopularContentModel>> getPodcastByCategory(
    List<Genre> categories,
    String lang, {
    int page = 1,
    int limitPerPage = 10,
  }) async {
    try {
      final response = await homeDataSource.getPodcastByCategory(
        categories,
        lang,
        limitPerPage: limitPerPage,
        page: page,
      );
      return Right(response);
    } catch (e) {
      return Left(ServerFailure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, LastListenEntity>> getLastListen(String uid) async {
    try {
      final result = await localDataSourceHome.getLastListen(uid);
      return Right(result);
    } catch (e) {
      return Left(AuthFailure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, void>> saveLastListen(
    String uid,
    EpisodeModel lastEpisode,
    Duration progress,
  ) async {
    try {
      final result = await localDataSourceHome.saveLastListen(
        uid,
        lastEpisode,
        progress,
      );
      return Right(result);
    } catch (e) {
      return Left(AuthFailure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, List<PodcastSeriesModel>>> getSearchPodcast(
    String query,
    String lang,
  {
    int page = 1,
    int limit = 20
  }
  ) async {
    try {
      final response = await homeDataSource.searchPodcasts(query, lang, page: page, limitPerPage: limit);
      return Right(response);
    } catch (e) {
      return Left(ServerFailure(e.toString()));
    }
  }

}
