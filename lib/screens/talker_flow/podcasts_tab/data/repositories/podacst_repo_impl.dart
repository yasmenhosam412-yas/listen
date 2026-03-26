import 'package:dartz/dartz.dart';
import 'package:flutter/foundation.dart';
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
      final response = await talkerDataSource.getUserPublished();
      return Right(response);
    } catch (e) {
      if (kDebugMode) {
        print(e.toString());
      }
      return Left(ServerFailure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, void>> deleteEpisode(String episodeId) async {
    try {
      final response = await talkerDataSource.deleteEpisode(episodeId);
      return Right(response);
    } catch (e) {
      if (kDebugMode) {
        print(e.toString());
      }
      return Left(ServerFailure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, void>> updateEpisode(PodcastEpisodePublishModel episode) async {
    try {
      final response = await talkerDataSource.updateEpisode(episode);
      return Right(response);
    } catch (e) {
      if (kDebugMode) {
        print(e.toString());
      }
      return Left(ServerFailure(e.toString()));
    }
  }
}
