import 'package:dartz/dartz.dart';
import 'package:liste/core/errors/failure.dart';
import 'package:liste/screens/listener_flow/user_home_tab/data/models/popular_content_model.dart';
import '../repositiory/home_repository.dart';

class GetPodcastEpisodeUseCase {
  final HomeRepository repository;

  GetPodcastEpisodeUseCase(this.repository);

  Future<Either<Failure, EpisodeModel?>> call(String uuid) async {
    return await repository.getPodcastEpisode(uuid);
  }
}
