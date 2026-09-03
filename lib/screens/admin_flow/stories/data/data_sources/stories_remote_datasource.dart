import 'package:liste/core/services/elevenlabs_service.dart';
import 'package:liste/screens/admin_flow/stories/data/models/story_model.dart';
import 'package:liste/screens/admin_flow/stories/domain/entities/story_entity.dart';

abstract class StoriesRemoteDatasource {
  Future<List<StoryModel>> getStories();

  Future<void> saveStory(StoryEntity story);

  Future<String> generateStoryAudio(
    StoryEntity story, {
    StoryAudioProgress? onProgress,
  });
}
