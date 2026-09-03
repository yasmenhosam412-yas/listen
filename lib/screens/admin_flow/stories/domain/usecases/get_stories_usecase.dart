import 'package:dartz/dartz.dart';
import 'package:liste/core/errors/failure.dart';
import 'package:liste/screens/admin_flow/stories/domain/entities/story_entity.dart';
import 'package:liste/screens/admin_flow/stories/domain/repositories/stories_repo.dart';

class GetStoriesUsecase {
  GetStoriesUsecase({required this.storiesRepo});

  final StoriesRepo storiesRepo;

  Future<Either<Failure, List<StoryEntity>>> call() {
    return storiesRepo.getStories();
  }
}
