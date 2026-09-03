import 'package:liste/core/errors/failure.dart';
import 'package:liste/core/services/elevenlabs_service.dart';
import 'package:liste/core/services/supabase_bootstrap.dart';
import 'package:liste/screens/admin_flow/stories/data/data_sources/stories_remote_datasource.dart';
import 'package:liste/screens/admin_flow/stories/data/models/story_model.dart';
import 'package:liste/screens/admin_flow/stories/domain/entities/story_entity.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class StoriesRemoteDatasourceImpl implements StoriesRemoteDatasource {
  StoriesRemoteDatasourceImpl({required this.elevenLabsService});

  final ElevenLabsService elevenLabsService;

  @override
  Future<List<StoryModel>> getStories() async {
    if (!isSupabaseReady) {
      throw const ServerFailure('Supabase is not configured');
    }
    final response = await Supabase.instance.client
        .from('stories')
        .select()
        .order('updated_at', ascending: false);
    return (response as List)
        .whereType<Map>()
        .map((row) => StoryModel.fromJson(Map<String, dynamic>.from(row)))
        .toList();
  }

  @override
  Future<void> saveStory(StoryEntity story) {
    return elevenLabsService.saveStory(
      storyId: story.id,
      text: story.text,
      voiceId: story.voiceId,
      title: story.title,
    );
  }

  @override
  Future<String> generateStoryAudio(
    StoryEntity story, {
    StoryAudioProgress? onProgress,
  }) {
    return elevenLabsService.generateStoryAudio(
      storyId: story.id,
      text: story.text,
      voiceId: story.voiceId,
      title: story.title,
      onProgress: onProgress,
    );
  }
}
