import 'package:dartz/dartz.dart';
import 'package:liste/core/errors/failure.dart';
import 'package:liste/screens/listener_flow/published_tab/data/data_sources/datasorce_published.dart';
import 'package:liste/screens/listener_flow/published_tab/domain/repositories/publsihed_repo.dart';
import 'package:liste/screens/listener_flow/user_home_tab/data/models/popular_content_model.dart';

class PublishedRepoImpl extends PublishedRepo {
  final DataSourcePublished dataSourcePublished;

  PublishedRepoImpl({required this.dataSourcePublished});

  @override
  Future<Either<Failure, List<PodcastSeriesModel>>> getAllPodcasts({String? currentUserId}) async {
    try {
      final response = await dataSourcePublished.getAllPublished(currentUserId: currentUserId);
      return Right(response);
    } catch (e) {
      return Left(ServerFailure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, void>> makeStatics(
    String userId,
    String uuid,
    String field, {
    double? rating,
    String? comment,
    String? username,
    String? userID,
    EpisodeModel? episode,
  }) async {
    try {
      final response = await dataSourcePublished.makeStatics(
        userId,
        uuid,
        field,
        comment: comment,
        rating: rating,
        username: username,
        userID: userID,
        episode: episode,
      );
      return Right(response);
    } catch (e) {
      return Left(ServerFailure(e.toString()));
    }
  }
}
