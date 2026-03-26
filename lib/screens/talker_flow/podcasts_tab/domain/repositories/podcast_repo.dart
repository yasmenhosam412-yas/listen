import 'package:dartz/dartz.dart';
import 'package:liste/core/errors/failure.dart';
import 'package:liste/screens/talker_flow/home_tab/data/models/podcast_episode_publish.dart';

abstract class PodcastRepo{
  Future<Either<Failure,List<PodcastEpisodePublishModel>>> getPodcastEpisodes();
  Future<Either<Failure,void>> deleteEpisode(String episodeId);
  Future<Either<Failure,void>> updateEpisode(PodcastEpisodePublishModel episode);
}