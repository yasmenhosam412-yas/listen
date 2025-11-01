import 'package:dartz/dartz.dart';
import 'package:liste/screens/talker_flow/podcasts_tab/domain/repositories/podcast_repo.dart';

import '../../../../../core/errors/failure.dart';
import '../../../home_tab/data/models/podcast_episode_publish.dart';

class GetUserPublishedUseCase{
  final PodcastRepo podcastRepo;

  GetUserPublishedUseCase({required this.podcastRepo});

  Future<Either<Failure,List<PodcastEpisodePublishModel>>> call(){
    return podcastRepo.getPodcastEpisodes();
  }

}