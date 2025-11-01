import 'package:dartz/dartz.dart';
import 'package:liste/core/errors/failure.dart';
import 'package:liste/screens/talker_flow/home_tab/data/models/podcast_episode_publish.dart';

abstract class PublishedRepo {
  Future<Either<Failure, List<PodcastEpisodePublishModel>>> getAllPodcasts();

  Future<Either<Failure, void>> makeStatics(
    String userId,
    String uuid,
    String field, {
    double? rating,
    String? comment,
    String? username,
    String? userID,
  });
}
