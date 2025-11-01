import 'package:dartz/dartz.dart';
import 'package:liste/core/errors/failure.dart';
import 'package:liste/screens/talker_flow/home_tab/data/models/podcast_episode_publish.dart';
import 'package:liste/screens/talker_flow/podcasts_tab/data/data_sources/talker_data_source.dart';
import 'package:liste/screens/talker_flow/podcasts_tab/domain/repositories/podcast_repo.dart';

class PodcastRepoImpl extends PodcastRepo {
  final TalkerDataSource talkerDataSource;

  PodcastRepoImpl({required this.talkerDataSource});

  @override
  Future<Either<Failure, List<PodcastEpisodePublishModel>>>
  getPodcastEpisodes() async {
    try {
      final reponce = await talkerDataSource.getUserPublished();
      return Right(reponce);
    } catch (e) {
      print(e.toString());
      return Left(ServerFailure(e.toString()));
    }
  }
}
