import 'package:liste/core/utils/enums.dart';

class PodcastPublishEntity {
  final String imageUrl;
  final String title;
  final String desc;
  final String audioUrl;
  final String userId;
  final String uuid;
  final ListeningCategory category;

  PodcastPublishEntity({
    required this.imageUrl,
    required this.title,
    required this.desc,
    required this.audioUrl,
    required this.userId,
    required this.uuid,
    required this.category,
  });
}
