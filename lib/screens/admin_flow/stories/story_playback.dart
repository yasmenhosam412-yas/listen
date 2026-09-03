import 'package:liste/core/utils/app_texts.dart';
import 'package:liste/core/utils/enums.dart';
import 'package:liste/screens/admin_flow/stories/domain/entities/story_entity.dart';
import 'package:liste/screens/listener_flow/user_home_tab/data/models/popular_content_model.dart';

extension StoryPlaybackX on StoryEntity {
  EpisodeModel toEpisode() {
    return EpisodeModel(
      uuid: 'story_$id',
      title: title.trim().isEmpty ? AppTexts.storyAudioAdmin : title.trim(),
      description: text,
      mediaUrl: audioUrl?.trim() ?? '',
      imageUrl: '',
      contentType: ContentType.audio,
      source: 'story',
      categoryName: AppTexts.storyAudioAdmin,
    );
  }
}
