import 'package:dartz/dartz.dart';
import 'package:liste/core/errors/failure.dart';
import 'package:liste/screens/admin_flow/stories/domain/entities/story_entity.dart';

abstract class StoriesRepo {
  Future<Either<Failure, List<StoryEntity>>> getStories();

  Future<Either<Failure, void>> saveStory(StoryEntity story);

  Future<Either<Failure, String>> generateStoryAudio(
    StoryEntity story, {
    void Function(int current, int total)? onProgress,
  });
}
