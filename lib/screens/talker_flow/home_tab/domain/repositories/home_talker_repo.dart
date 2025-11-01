import 'package:dartz/dartz.dart';
import 'package:liste/core/errors/failure.dart';
import 'package:liste/screens/talker_flow/home_tab/domain/entities/podcast_publish_entity.dart';

import '../../data/models/podcast_episode_publish.dart';

abstract class HomeTalkerRepo {
  Future<Either<Failure,List<PodcastEpisodePublishModel>>> puplishPodcastEpisode(PodcastEpisodePublishModel podcastPublish);
}
