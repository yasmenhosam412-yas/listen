import 'package:liste/screens/admin_flow/stories/domain/entities/story_entity.dart';

class StoryModel extends StoryEntity {
  const StoryModel({
    required super.id,
    required super.title,
    required super.text,
    required super.voiceId,
    super.audioUrl,
    super.audioDuration,
    super.updatedAt,
  });

  factory StoryModel.fromJson(Map<String, dynamic> json) {
    return StoryModel(
      id: (json['id'] ?? '').toString(),
      title: (json['title'] ?? '').toString(),
      text: (json['text'] ?? '').toString(),
      voiceId: (json['voice_id'] ?? '').toString(),
      audioUrl: json['audio_url']?.toString(),
      audioDuration: _duration(json['audio_duration']),
      updatedAt: DateTime.tryParse(json['updated_at']?.toString() ?? ''),
    );
  }

  static double? _duration(dynamic value) {
    if (value is num) return value.toDouble();
    return double.tryParse(value?.toString() ?? '');
  }
}
