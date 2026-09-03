import 'package:dartz/dartz.dart';
import 'package:liste/core/errors/failure.dart';
import 'package:liste/screens/admin_flow/stories/domain/entities/story_entity.dart';
import 'package:liste/screens/admin_flow/stories/domain/repositories/stories_repo.dart';

class GenerateStoryAudioUsecase {
  GenerateStoryAudioUsecase({required this.storiesRepo});

  final StoriesRepo storiesRepo;

  Future<Either<Failure, String>> call(
    StoryEntity story, {
    void Function(int current, int total)? onProgress,
  }) {
    return storiesRepo.generateStoryAudio(story, onProgress: onProgress);
  }
}
