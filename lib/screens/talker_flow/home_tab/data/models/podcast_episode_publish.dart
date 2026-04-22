import 'package:liste/core/utils/enums.dart';
import 'package:liste/screens/talker_flow/home_tab/domain/entities/podcast_publish_entity.dart';
import 'package:liste/screens/talker_flow/podcasts_tab/data/models/review_model.dart';

class PodcastEpisodePublishModel extends PodcastPublishEntity {
  final int reviewsCount;
  final int viewers;
  final int completions;
  final int likes;
  final List<ReviewModel> reviewMdoel;
  final bool isFromRss;

  PodcastEpisodePublishModel({
    required super.imageUrl,
    required super.title,
    required super.desc,
    required super.mediaUrl, // Changed from audioUrl
    required super.userId,
    required super.uuid,
    required super.category,
    super.contentType, // Added contentType
    required this.reviewsCount,
    required this.viewers,
    required this.completions,
    required this.likes,
    required this.reviewMdoel,
    this.isFromRss = false,
  });

  factory PodcastEpisodePublishModel.fromJson(Map<String, dynamic> json) {
    return PodcastEpisodePublishModel(
      imageUrl: json['imageUrl'] ?? '',
      title: json['title'] ?? '',
      desc: json['desc'] ?? '',
      mediaUrl: json['mediaUrl'] ?? json['audioUrl'] ?? '', // Handle both for migration
      userId: json['userId'] ?? '',
      uuid: json['uuid'] ?? '',
      category: json['category'] != null
          ? ListeningCategory.values.firstWhere(
              (e) => e.name == json['category'],
              orElse: () => ListeningCategory.podcasts,
            )
          : ListeningCategory.podcasts,
      contentType: json['contentType'] != null
          ? ContentType.values.firstWhere(
              (e) => e.name == json['contentType'],
              orElse: () => ContentType.audio,
            )
          : ContentType.audio,
      completions: json['completions'] ?? 0,
      reviewsCount: json['reviews_count'] ?? 0,
      viewers: json['viewers'] ?? 0,
      likes: json['likes'] ?? 0,
      reviewMdoel: (json['reviews'] as List<dynamic>?)
              ?.map((e) => ReviewModel.fromMap(e as Map<String, dynamic>))
              .toList() ??
          [],
      isFromRss: json['isFromRss'] ?? false,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'imageUrl': imageUrl,
      'title': title,
      'desc': desc,
      'mediaUrl': mediaUrl,
      'userId': userId,
      'uuid': uuid,
      'category': category.name,
      'contentType': contentType.name,
      'reviews': reviewMdoel.map((e) => e.toMap()).toList(),
      'reviews_count': reviewsCount,
      'viewers': viewers,
      'completions': completions,
      'likes': likes,
      'isFromRss': isFromRss,
    };
  }
}
