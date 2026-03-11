import 'package:liste/screens/talker_flow/home_tab/domain/entities/podcast_entity.dart';

class PodcastModel extends PodcastEntity {
  PodcastModel({
    super.podcastImage,
    super.podcastName,
    super.podcastDesc,
    super.podcastCategory,
  });

  factory PodcastModel.fromJson(Map<String, dynamic> json) {
    return PodcastModel(
      podcastImage: json['podcastImage'] ?? "",
      podcastName: json['podcastName'] ?? "",
      podcastDesc: json['podcastDesc'] ?? "",
      podcastCategory: json['podcastCategory'] ?? "",
    );
  }

  Map<String, dynamic> toJson() {
    return {
      "podcastImage": podcastImage,
      "podcastName": podcastName,
      "podcastDesc": podcastDesc,
      "podcastCategory": podcastCategory,
    };
  }
}
