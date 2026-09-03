class StoryEntity {
  const StoryEntity({
    required this.id,
    required this.title,
    required this.text,
    required this.voiceId,
    this.audioUrl,
    this.audioDuration,
    this.updatedAt,
  });

  final String id;
  final String title;
  final String text;
  final String voiceId;
  final String? audioUrl;
  final double? audioDuration;
  final DateTime? updatedAt;

  bool get hasAudio => audioUrl != null && audioUrl!.trim().isNotEmpty;
}
