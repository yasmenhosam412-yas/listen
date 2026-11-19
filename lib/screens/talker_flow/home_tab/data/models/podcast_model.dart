import 'package:liste/core/utils/enums.dart';
import 'package:liste/screens/talker_flow/home_tab/domain/entities/podcast_entity.dart';

class PodcastModel extends PodcastEntity {
  PodcastModel({
    super.podcastId,
    super.podcastImage,
    super.podcastName,
    super.podcastDesc,
    super.podcastCategory,
    super.rating,
  });

  factory PodcastModel.fromJson(Map<String, dynamic> json) {
    return PodcastModel(
      podcastImage: json['podcastImage'] ?? "",
      podcastName: json['podcastName'] ?? "",
      podcastDesc: json['podcastDesc'] ?? "",
      podcastCategory: json['podcastCategory'] != null
          ? ListeningCategory.values.firstWhere(
              (e) => e.name == json['podcastCategory'],
              orElse: () => ListeningCategory.podcasts,
            )
          : null,
      podcastId: json['podcastId'],
      rating: json['rating'] != null ? (json['rating'] as num).toDouble() : 0.0,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      "podcastImage": podcastImage,
      "podcastName": podcastName,
      "podcastDesc": podcastDesc,
      "podcastCategory": podcastCategory?.name,
      "podcastId": podcastId,
      if (rating != null && rating! > 0) "rating": rating,
    };
  }
}
