import 'package:dartz/dartz.dart';
import 'package:liste/core/errors/failure.dart';
import 'package:liste/screens/listener_flow/user_home_tab/data/models/popular_content_model.dart';

abstract class PublishedRepo {
  Future<Either<Failure, List<PodcastSeriesModel>>> getAllPodcasts({String? currentUserId});

  Future<Either<Failure, void>> makeStatics(
    String userId,
    String uuid,
    String field, {
    double? rating,
    String? comment,
    String? username,
    String? userID,
    EpisodeModel? episode,
  });
}
