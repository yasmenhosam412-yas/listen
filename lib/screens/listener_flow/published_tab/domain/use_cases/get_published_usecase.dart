import 'package:dartz/dartz.dart';
import 'package:liste/core/errors/failure.dart';
import 'package:liste/screens/listener_flow/published_tab/domain/repositories/publsihed_repo.dart';
import 'package:liste/screens/talker_flow/home_tab/data/models/podcast_episode_publish.dart';

class GetAllPublishedUseCase {
  final PublishedRepo publishedRepo;

  GetAllPublishedUseCase({required this.publishedRepo});

  Future<Either<Failure, List<PodcastEpisodePublishModel>>> call() async {
    return publishedRepo.getAllPodcasts();
  }
}
