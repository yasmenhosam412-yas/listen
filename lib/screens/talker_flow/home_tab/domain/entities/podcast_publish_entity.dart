import 'package:liste/core/utils/enums.dart';

class PodcastPublishEntity {
  final String imageUrl;
  final String title;
  final String desc;
  String mediaUrl; // Changed from audioUrl to mediaUrl
  final String userId;
  final String uuid;
  final ListeningCategory category;
  final ContentType contentType; // Added contentType

  PodcastPublishEntity({
    required this.imageUrl,
    required this.title,
    required this.desc,
    required this.mediaUrl,
    required this.userId,
    required this.uuid,
    required this.category,
    this.contentType = ContentType.audio,
  });
}
