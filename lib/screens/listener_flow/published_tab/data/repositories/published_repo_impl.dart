import 'package:dartz/dartz.dart';
import 'package:liste/core/errors/failure.dart';
import 'package:liste/screens/listener_flow/published_tab/data/data_sources/datasorce_published.dart';
import 'package:liste/screens/listener_flow/published_tab/domain/repositories/publsihed_repo.dart';
import 'package:liste/screens/talker_flow/home_tab/data/models/podcast_episode_publish.dart';

class PublishedRepoImpl extends PublishedRepo {
  final DataSourcePublished dataSourcePublished;

  PublishedRepoImpl({required this.dataSourcePublished});

  @override
  Future<Either<Failure, List<PodcastEpisodePublishModel>>>
  getAllPodcasts() async {
    try {
      final response = await dataSourcePublished.getAllPublished();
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
      );
      return Right(response);
    } catch (e) {
      return Left(ServerFailure(e.toString()));
    }
  }
}
