import 'package:liste/core/utils/enums.dart';
import 'package:liste/screens/talker_flow/home_tab/domain/entities/podcast_publish_entity.dart';
import 'package:liste/screens/talker_flow/podcasts_tab/data/models/review_model.dart';

class PodcastEpisodePublishModel extends PodcastPublishEntity {
  final int reviewsCount;
  final int viewers;
  final int completions;
  final int likes;
  final List<ReviewModel> reviewMdoel;

  PodcastEpisodePublishModel({
    required super.imageUrl,
    required super.title,
    required super.desc,
    required super.audioUrl,
    required super.userId,
    required super.uuid,
    required super.category,
    required this.reviewsCount,
    required this.viewers,
    required this.completions,
    required this.likes,
    required this.reviewMdoel,
  });

  factory PodcastEpisodePublishModel.fromJson(Map<String, dynamic> json) {
    return PodcastEpisodePublishModel(
      imageUrl: json['imageUrl'] ?? '',
      title: json['title'] ?? '',
      desc: json['desc'] ?? '',
      audioUrl: json['audioUrl'] ?? '',
      userId: json['userId'] ?? '',
      uuid: json['uuid'] ?? '',
      category: json['category'] != null
          ? ListeningCategory.values.firstWhere(
              (e) => e.name == json['category'],
              orElse: () => ListeningCategory.podcasts,
            )
          : ListeningCategory.podcasts,
      completions: json['completions'] ?? 0,
      reviewsCount: json['reviews_count'] ?? 0,
      viewers: json['viewers'] ?? 0,
      likes: json['likes'] ?? 0,
      reviewMdoel: (json['reviews'] as List<dynamic>?)
              ?.map((e) => ReviewModel.fromMap(e as Map<String, dynamic>))
              .toList() ??
          [],
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'imageUrl': imageUrl,
      'title': title,
      'desc': desc,
      'audioUrl': audioUrl,
      'userId': userId,
      'uuid': uuid,
      'category': category.name,
      'reviews': reviewMdoel.map((e) => e.toMap()).toList(),
      'reviews_count': reviewsCount,
      'viewers': viewers,
      'completions': completions,
      'likes': likes,
    };
  }
}
