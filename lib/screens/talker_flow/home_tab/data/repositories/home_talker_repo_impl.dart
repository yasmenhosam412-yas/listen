import 'package:dartz/dartz.dart';
import 'package:liste/core/errors/failure.dart';
import 'package:liste/screens/talker_flow/home_tab/data/data_sources/data_source_home_talker.dart';
import 'package:liste/screens/talker_flow/home_tab/domain/repositories/home_talker_repo.dart';

import '../models/podcast_episode_publish.dart';

class HomeTalkerRepoImpl extends HomeTalkerRepo {
  final DataSourceHomeTalker dataSourceHomeTalker;

  HomeTalkerRepoImpl({required this.dataSourceHomeTalker});

  @override
  Future<Either<Failure, List<PodcastEpisodePublishModel>>> puplishPodcastEpisode(
    PodcastEpisodePublishModel podcastPublish,
  ) async {
    try {
      final response = await dataSourceHomeTalker.publishEpisode(
        podcastPublish,
      );
      return Right(response);
    } catch (e) {
      return Left(ServerFailure(e.toString()));
    }
  }
}
