import 'package:dartz/dartz.dart';
import 'package:liste/core/errors/failure.dart';
import 'package:liste/screens/admin_flow/stories/data/data_sources/stories_remote_datasource.dart';
import 'package:liste/screens/admin_flow/stories/domain/entities/story_entity.dart';
import 'package:liste/screens/admin_flow/stories/domain/repositories/stories_repo.dart';

class StoriesRepoImpl implements StoriesRepo {
  StoriesRepoImpl({required this.remoteDatasource});

  final StoriesRemoteDatasource remoteDatasource;

  @override
  Future<Either<Failure, List<StoryEntity>>> getStories() async {
    try {
      return Right(await remoteDatasource.getStories());
    } catch (e) {
      return Left(failureFromException(e));
    }
  }

  @override
  Future<Either<Failure, void>> saveStory(StoryEntity story) async {
    try {
      await remoteDatasource.saveStory(story);
      return const Right(null);
    } catch (e) {
      return Left(failureFromException(e));
    }
  }

  @override
  Future<Either<Failure, String>> generateStoryAudio(
    StoryEntity story, {
    void Function(int current, int total)? onProgress,
  }) async {
    try {
      return Right(
        await remoteDatasource.generateStoryAudio(
          story,
          onProgress: onProgress,
        ),
      );
    } catch (e) {
      return Left(failureFromException(e));
    }
  }
}
