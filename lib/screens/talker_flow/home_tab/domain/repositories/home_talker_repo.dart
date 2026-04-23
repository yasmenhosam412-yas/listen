import 'package:dartz/dartz.dart';
import 'package:liste/core/errors/failure.dart';

import '../../data/models/podcast_episode_publish.dart';
import '../../data/models/podcast_model.dart';

abstract class HomeTalkerRepo {
  Future<Either<Failure, List<PodcastEpisodePublishModel>>>
  puplishPodcastEpisode(PodcastEpisodePublishModel podcastPublish);

  Future<Either<Failure, void>> createPodcast(PodcastModel podcastModel);

  Future<Either<Failure, void>> updatePodcast(PodcastModel podcastModel);

  Future<Either<Failure, PodcastModel?>> getPodcast();

  Future<Either<Failure, void>> deletePodcast();
}
