import 'package:dartz/dartz.dart';
import 'package:liste/core/errors/failure.dart';
import 'package:liste/screens/talker_flow/home_tab/data/data_sources/data_source_home_talker.dart';
import 'package:liste/screens/talker_flow/home_tab/data/models/podcast_model.dart';
import 'package:liste/screens/talker_flow/home_tab/domain/repositories/home_talker_repo.dart';

import '../models/podcast_episode_publish.dart';

class HomeTalkerRepoImpl extends HomeTalkerRepo {
  final DataSourceHomeTalker dataSourceHomeTalker;

  HomeTalkerRepoImpl({required this.dataSourceHomeTalker});

  @override
  Future<Either<Failure, List<PodcastEpisodePublishModel>>>
  puplishPodcastEpisode(PodcastEpisodePublishModel podcastPublish) async {
    try {
      final response = await dataSourceHomeTalker.publishEpisode(
        podcastPublish,
      );
      return Right(response);
    } catch (e) {
      return Left(ServerFailure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, void>> createPodcast(PodcastModel podcastModel) async {
    try {
      final response = await dataSourceHomeTalker.createPodcast(podcastModel);
      return Right(response);
    } catch (e) {
      return Left(ServerFailure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, void>> updatePodcast(PodcastModel podcastModel) async {
    try {
      final response = await dataSourceHomeTalker.updatePodcast(podcastModel);
      return Right(response);
    } catch (e) {
      return Left(ServerFailure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, PodcastModel?>> getPodcast() async {
    try {
      final response = await dataSourceHomeTalker.getPodcast();
      return Right(response);
    } catch (e) {
      return Left(ServerFailure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, void>> deletePodcast() async {
    try {
      final response = await dataSourceHomeTalker.deletePodcast();
      return Right(response);
    } catch (e) {
      return Left(ServerFailure(e.toString()));
    }
  }
}
