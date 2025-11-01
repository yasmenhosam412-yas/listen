import 'package:dartz/dartz.dart';
import 'package:liste/core/errors/failure.dart';
import 'package:liste/screens/talker_flow/home_tab/domain/entities/podcast_publish_entity.dart';
import 'package:liste/screens/talker_flow/home_tab/domain/repositories/home_talker_repo.dart';

import '../../data/models/podcast_episode_publish.dart';

class PublishPodcastUseCase{
  final HomeTalkerRepo homeTalkerRepo;

  PublishPodcastUseCase({required this.homeTalkerRepo});

  Future<Either<Failure,List<PodcastEpisodePublishModel>>> call(PodcastEpisodePublishModel podcastData){
    return homeTalkerRepo.puplishPodcastEpisode(podcastData);
  }
}