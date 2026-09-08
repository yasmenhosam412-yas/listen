import 'package:liste/core/utils/enums.dart';
import 'package:liste/screens/talker_flow/home_tab/domain/entities/podcast_publish_entity.dart';
import 'package:liste/screens/talker_flow/podcasts_tab/data/models/review_model.dart';
import '../../../../listener_flow/user_home_tab/data/models/popular_content_model.dart';

class PodcastEpisodePublishModel extends PodcastPublishEntity {
  final List<ReviewModel> reviewMdoel;
  final bool isFromRss;
  final EpisodeStats stats;
  final EpisodeInteractions interactions;
  final bool isLiked;
  final bool isCommented;
  final bool isReviewed;
  final bool isViewed;
  final bool notificationsDisabled;
  final String? seriesId;
  final String? seriesTitle;
  final String categoryName;
  final String visibility;
  final int? scheduledAtMs;
  final int? earlyAccessUntilMs;
  final bool priorityReview;

  PodcastEpisodePublishModel({
    required super.imageUrl,
    required super.title,
    required super.desc,
    required super.mediaUrl,
    required super.userId,
    required super.uuid,
    required super.category,
    super.contentType,
    required this.reviewMdoel,
    this.isFromRss = false,
    this.stats = const EpisodeStats(),
    this.interactions = const EpisodeInteractions(),
    this.isLiked = false,
    this.isCommented = false,
    this.isReviewed = false,
    this.isViewed = false,
    this.notificationsDisabled = false,
    this.seriesId,
    this.seriesTitle,
    this.categoryName = '',
    this.visibility = 'public',
    this.scheduledAtMs,
    this.earlyAccessUntilMs,
    this.priorityReview = false,
  });

  bool get isRssPlaceholder =>
      contentType == ContentType.rss ||
      (isFromRss && title.trim().isEmpty) ||
      (title.trim().isEmpty && EpisodeModel.looksLikeRssFeedUrl(mediaUrl));

  bool get isListableEpisode {
    if (isRssPlaceholder) return false;
    if (title.trim().isEmpty) return false;
    if (mediaUrl.trim().isEmpty) return false;
    return true;
  }

  factory PodcastEpisodePublishModel.fromJson(Map<String, dynamic> json) {
    return PodcastEpisodePublishModel(
      imageUrl: json['imageUrl'] ?? '',
      title: json['title'] ?? '',
      desc: json['desc'] ?? '',
      mediaUrl: json['mediaUrl'] ?? json['audioUrl'] ?? '',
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
          : (json['isFromRss'] == true ? ContentType.rss : ContentType.audio),
      reviewMdoel: _reviewsFromJson(json['reviews']),
      isFromRss: json['isFromRss'] ?? false,
      stats: json['stats'] is Map
          ? EpisodeStats.fromJson(Map<String, dynamic>.from(json['stats']))
          : EpisodeStats(
              likesCount: json['likes'] ?? 0,
              reviewsCount: json['reviews_count'] ?? 0,
              listenersCount: json['viewers'] ?? 0,
            ),
      interactions: json['interactions'] is Map
          ? EpisodeInteractions.fromJson(
              Map<String, dynamic>.from(json['interactions']),
            )
          : const EpisodeInteractions(),
      isLiked: json['isLiked'] ?? false,
      isCommented: json['isCommented'] ?? false,
      isReviewed: json['isReviewed'] ?? false,
      isViewed: json['isViewed'] ?? false,
      notificationsDisabled: json['notificationsDisabled'] ?? false,
      seriesId: json['seriesId'] as String?,
      seriesTitle: json['seriesTitle'] as String?,
      categoryName: EpisodeModel.categoryNameFromJson(json),
      visibility: json['visibility']?.toString() ?? 'public',
      scheduledAtMs: (json['scheduledAtMs'] as num?)?.toInt(),
      earlyAccessUntilMs: (json['earlyAccessUntilMs'] as num?)?.toInt(),
      priorityReview: json['priorityReview'] == true,
    );
  }

  static List<ReviewModel> _reviewsFromJson(dynamic raw) {
    if (raw is! List) return const [];
    final reviews = <ReviewModel>[];
    for (final item in raw) {
      if (item is Map) {
        try {
          reviews.add(ReviewModel.fromMap(Map<String, dynamic>.from(item)));
        } catch (_) {}
      }
    }
    return reviews;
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
      'isFromRss': isFromRss,
      'stats': stats.toJson(),
      'notificationsDisabled': notificationsDisabled,
      'seriesId': seriesId,
      'seriesTitle': seriesTitle,
      'categoryName': categoryName,
      'visibility': visibility,
      'scheduledAtMs': scheduledAtMs,
      'earlyAccessUntilMs': earlyAccessUntilMs,
      'priorityReview': priorityReview,
      // We don't necessarily save isLiked/isViewed booleans back to the episode document 
      // as they are user-specific, but they are useful in memory.
    };
  }

  /// Content + counters only. Reviews and per-user flags live in subcollections.
  Map<String, dynamic> toFirestoreDocument() {
    return {
      'imageUrl': imageUrl,
      'title': title,
      'desc': desc,
      'mediaUrl': mediaUrl,
      'userId': userId,
      'uuid': uuid,
      'category': category.name,
      'contentType': contentType.name,
      'isFromRss': isFromRss,
      'stats': stats.toJson(),
      'notificationsDisabled': notificationsDisabled,
      'seriesId': seriesId,
      'seriesTitle': seriesTitle,
      'categoryName': categoryName,
      'visibility': visibility,
      'scheduledAtMs': scheduledAtMs,
      'earlyAccessUntilMs': earlyAccessUntilMs,
      'priorityReview': priorityReview,
    };
  }

  PodcastEpisodePublishModel copyWith({
    String? imageUrl,
    String? title,
    String? desc,
    String? mediaUrl,
    String? userId,
    String? uuid,
    ListeningCategory? category,
    ContentType? contentType,
    List<ReviewModel>? reviewMdoel,
    bool? isFromRss,
    EpisodeStats? stats,
    EpisodeInteractions? interactions,
    bool? isLiked,
    bool? isCommented,
    bool? isReviewed,
    bool? isViewed,
    bool? notificationsDisabled,
    String? seriesId,
    String? seriesTitle,
    String? categoryName,
    String? visibility,
    int? scheduledAtMs,
    int? earlyAccessUntilMs,
    bool? priorityReview,
  }) {
    return PodcastEpisodePublishModel(
      imageUrl: imageUrl ?? this.imageUrl,
      title: title ?? this.title,
      desc: desc ?? this.desc,
      mediaUrl: mediaUrl ?? this.mediaUrl,
      userId: userId ?? this.userId,
      uuid: uuid ?? this.uuid,
      category: category ?? this.category,
      contentType: contentType ?? this.contentType,
      reviewMdoel: reviewMdoel ?? this.reviewMdoel,
      isFromRss: isFromRss ?? this.isFromRss,
      stats: stats ?? this.stats,
      interactions: interactions ?? this.interactions,
      isLiked: isLiked ?? this.isLiked,
      isCommented: isCommented ?? this.isCommented,
      isReviewed: isReviewed ?? this.isReviewed,
      isViewed: isViewed ?? this.isViewed,
      notificationsDisabled: notificationsDisabled ?? this.notificationsDisabled,
      seriesId: seriesId ?? this.seriesId,
      seriesTitle: seriesTitle ?? this.seriesTitle,
      categoryName: categoryName ?? this.categoryName,
      visibility: visibility ?? this.visibility,
      scheduledAtMs: scheduledAtMs ?? this.scheduledAtMs,
      earlyAccessUntilMs: earlyAccessUntilMs ?? this.earlyAccessUntilMs,
      priorityReview: priorityReview ?? this.priorityReview,
    );
  }
}
