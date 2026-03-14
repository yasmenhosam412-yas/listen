import 'package:liste/core/utils/enums.dart';

class PodcastEntity {
  final String? podcastId;
  final String? podcastImage;
  final String? podcastName;
  final String? podcastDesc;
  final ListeningCategory? podcastCategory;

  PodcastEntity({
    this.podcastImage,
    this.podcastName,
    this.podcastDesc,
    this.podcastCategory, this.podcastId,
  });
}
