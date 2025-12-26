import 'package:dartz/dartz.dart';
import 'package:liste/core/errors/failure.dart';
import 'package:liste/core/utils/enums.dart';
import 'package:liste/screens/listener_flow/user_fav_tab/data/models/fav_model.dart';
import 'package:liste/screens/listener_flow/user_home_tab/data/models/search_responce.dart';
import 'package:liste/screens/listener_flow/user_home_tab/domain/entity/user_catgeories.dart';

import '../../data/models/popular_content_model.dart';
import '../entity/last_listen.dart';

abstract class HomeRepository {
  Future<Either<Failure, UserCategoriesEntity>> getUserProfile(String uid);

  Future<Either<Failure, PopularContentModel>> getPodcastByCategory(
    List<Genre> categories,
    String lang, {
    int page = 1,
    int limitPerPage = 10,
  });

  Future<Either<Failure, List<PodcastSeriesModel>>> getSearchPodcast(
    String query,
    String lang,
  );

  Future<Either<Failure, void>> saveLastListen(
    String uid,
    EpisodeModel lastEpisode,
    Duration progress,
  );

  Future<Either<Failure, LastListenEntity>> getLastListen(String uid);

}
