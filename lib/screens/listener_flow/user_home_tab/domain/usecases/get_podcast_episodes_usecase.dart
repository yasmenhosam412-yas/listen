import 'package:dartz/dartz.dart';
import 'package:liste/core/errors/failure.dart';
import 'package:liste/screens/listener_flow/user_home_tab/domain/repositiory/home_repository.dart';
import '../../data/models/popular_content_model.dart';

class GetPodcastEpisodesUseCase {
  final HomeRepository repository;

  GetPodcastEpisodesUseCase(this.repository);

  Future<Either<Failure, List<EpisodeModel>>> call(
    String uuid, {
    int page = 1,
    int limitPerPage = 25,
    bool forceRefresh = false,
  }) async {
    return await repository.getPodcastEpisodes(
      uuid,
      page: page,
      limitPerPage: limitPerPage,
      forceRefresh: forceRefresh,
    );
  }

  Future<Either<Failure, List<EpisodeModel>?>> executeCached(
    String uuid,
    int page, {
    int limitPerPage = 25,
  }) async {
    return await repository.getCachedEpisodes(
      uuid,
      page,
      limitPerPage: limitPerPage,
    );
  }
}
