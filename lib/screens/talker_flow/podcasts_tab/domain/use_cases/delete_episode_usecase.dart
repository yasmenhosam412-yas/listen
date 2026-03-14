import 'package:dartz/dartz.dart';
import 'package:liste/core/errors/failure.dart';
import 'package:liste/screens/talker_flow/podcasts_tab/domain/repositories/podcast_repo.dart';

class DeleteEpisodeUsecase {
  final PodcastRepo podcastRepo;

  DeleteEpisodeUsecase({required this.podcastRepo});

  Future<Either<Failure, void>> call(String episodeId) async {
    return podcastRepo.deleteEpisode(episodeId);
  }
}