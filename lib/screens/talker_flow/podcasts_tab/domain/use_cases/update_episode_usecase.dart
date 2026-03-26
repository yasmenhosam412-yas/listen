import 'package:dartz/dartz.dart';
import 'package:liste/core/errors/failure.dart';
import 'package:liste/screens/talker_flow/home_tab/data/models/podcast_episode_publish.dart';
import 'package:liste/screens/talker_flow/podcasts_tab/domain/repositories/podcast_repo.dart';

class UpdateEpisodeUseCase {
  final PodcastRepo repository;

  UpdateEpisodeUseCase({required this.repository});

  Future<Either<Failure, void>> call(PodcastEpisodePublishModel episode) async {
    return await repository.updateEpisode(episode);
  }
}
