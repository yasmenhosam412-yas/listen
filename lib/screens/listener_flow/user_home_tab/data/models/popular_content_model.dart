import 'dart:math';

import 'package:equatable/equatable.dart';
import 'package:liste/screens/talker_flow/podcasts_tab/data/models/review_model.dart';
import '../../../../../core/utils/enums.dart';

class EpisodeStats extends Equatable {
  final int likesCount;
  final int commentsCount;
  final int reviewsCount;
  final int sharesCount;
  final int listenersCount;

  const EpisodeStats({
    this.likesCount = 0,
    this.commentsCount = 0,
    this.reviewsCount = 0,
    this.sharesCount = 0,
    this.listenersCount = 0,
  });

  factory EpisodeStats.fromJson(Map<String, dynamic> json) {
    return EpisodeStats(
      likesCount: json['likes_count'] ?? json['likesCount'] ?? 0,
      commentsCount: json['comments_count'] ?? json['commentsCount'] ?? 0,
      reviewsCount: json['reviews_count'] ?? json['reviewsCount'] ?? 0,
      sharesCount: json['shares_count'] ?? json['sharesCount'] ?? 0,
      listenersCount: json['listeners_count'] ?? json['listenersCount'] ?? 0,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'likes_count': likesCount,
      'comments_count': commentsCount,
      'reviews_count': reviewsCount,
      'shares_count': sharesCount,
      'listeners_count': listenersCount,
    };
  }

  EpisodeStats copyWith({
    int? likesCount,
    int? commentsCount,
    int? reviewsCount,
    int? sharesCount,
    int? listenersCount,
  }) {
    return EpisodeStats(
      likesCount: likesCount ?? this.likesCount,
      commentsCount: commentsCount ?? this.commentsCount,
      reviewsCount: reviewsCount ?? this.reviewsCount,
      sharesCount: sharesCount ?? this.sharesCount,
      listenersCount: listenersCount ?? this.listenersCount,
    );
  }

  @override
  List<Object?> get props => [
    likesCount,
    commentsCount,
    reviewsCount,
    sharesCount,
    listenersCount,
  ];
}

class EpisodeInteractions extends Equatable {
  final List<String> likedUserIds;
  final List<String> commentedUserIds;
  final List<String> savedUserIds;
  final List<String> reviewedUserIds;

  const EpisodeInteractions({
    this.likedUserIds = const [],
    this.commentedUserIds = const [],
    this.savedUserIds = const [],
    this.reviewedUserIds = const [],
  });

  factory EpisodeInteractions.fromJson(Map<String, dynamic> json) {
    return EpisodeInteractions(
      likedUserIds: List<String>.from(json['liked_user_ids'] ?? json['likedUserIds'] ?? []),
      commentedUserIds: List<String>.from(json['commented_user_ids'] ?? json['commentedUserIds'] ?? []),
      savedUserIds: List<String>.from(json['saved_user_ids'] ?? json['savedUserIds'] ?? []),
      reviewedUserIds: List<String>.from(json['reviewed_user_ids'] ?? json['reviewedUserIds'] ?? []),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'liked_user_ids': likedUserIds,
      'commented_user_ids': commentedUserIds,
      'saved_user_ids': savedUserIds,
      'reviewed_user_ids': reviewedUserIds,
    };
  }

  EpisodeInteractions copyWith({
    List<String>? likedUserIds,
    List<String>? commentedUserIds,
    List<String>? savedUserIds,
    List<String>? reviewedUserIds,
  }) {
    return EpisodeInteractions(
      likedUserIds: likedUserIds ?? this.likedUserIds,
      commentedUserIds: commentedUserIds ?? this.commentedUserIds,
      savedUserIds: savedUserIds ?? this.savedUserIds,
      reviewedUserIds: reviewedUserIds ?? this.reviewedUserIds,
    );
  }

  @override
  List<Object?> get props => [
    likedUserIds,
    commentedUserIds,
    savedUserIds,
    reviewedUserIds,
  ];
}

class EpisodeModel extends Equatable {
  final String uuid;
  final String title;
  final String description;
  final String mediaUrl;
  final String imageUrl;
  final String? source;
  final String? userId;
  final double rating;
  final double ratingSum;
  final int ratingCount;
  final ContentType contentType;
  final String? transcript;
  final List<ReviewModel>? reviews;
  final EpisodeStats stats;
  final EpisodeInteractions interactions;
  final bool isLiked;
  final bool isCommented;
  final bool isReviewed;
  final bool isViewed;

  const EpisodeModel({
    required this.uuid,
    required this.title,
    required this.description,
    required this.mediaUrl,
    required this.imageUrl,
    this.source,
    this.userId,
    this.rating = 0.0,
    this.ratingSum = 0.0,
    this.ratingCount = 0,
    this.contentType = ContentType.podcast,
    this.transcript,
    this.reviews,
    this.stats = const EpisodeStats(),
    this.interactions = const EpisodeInteractions(),
    this.isLiked = false,
    this.isCommented = false,
    this.isReviewed = false,
    this.isViewed = false,
  });

  int get likesCount => stats.likesCount;
  int get commentsCount => stats.commentsCount;
  int get reviewsCount => stats.reviewsCount;
  int get sharesCount => stats.sharesCount;
  int get listenersCount => stats.listenersCount;

  EpisodeModel copyWith({
    String? uuid,
    String? title,
    String? description,
    String? mediaUrl,
    String? imageUrl,
    String? source,
    String? userId,
    double? rating,
    double? ratingSum,
    int? ratingCount,
    ContentType? contentType,
    String? transcript,
    List<ReviewModel>? reviews,
    EpisodeStats? stats,
    EpisodeInteractions? interactions,
    bool? isLiked,
    bool? isCommented,
    bool? isReviewed,
    bool? isViewed,
  }) {
    return EpisodeModel(
      uuid: uuid ?? this.uuid,
      title: title ?? this.title,
      description: description ?? this.description,
      mediaUrl: mediaUrl ?? this.mediaUrl,
      imageUrl: imageUrl ?? this.imageUrl,
      source: source ?? this.source,
      userId: userId ?? this.userId,
      rating: rating ?? this.rating,
      ratingSum: ratingSum ?? this.ratingSum,
      ratingCount: ratingCount ?? this.ratingCount,
      contentType: contentType ?? this.contentType,
      transcript: transcript ?? this.transcript,
      reviews: reviews ?? this.reviews,
      stats: stats ?? this.stats,
      interactions: interactions ?? this.interactions,
      isLiked: isLiked ?? this.isLiked,
      isCommented: isCommented ?? this.isCommented,
      isReviewed: isReviewed ?? this.isReviewed,
      isViewed: isViewed ?? this.isViewed,
    );
  }

  static String generateUuid(String url) {
    if (url.isEmpty) return "unknown_${DateTime.now().millisecondsSinceEpoch}";
    return url.hashCode.abs().toString();
  }

  factory EpisodeModel.fromJson(Map<String, dynamic> json) {
    double calculatedRating = 0.0;
    double rSum = (json['rating_sum'] ?? json['ratingSum'] ?? 0.0).toDouble();
    int rCount = (json['rating_count'] ?? json['ratingCount'] ?? 0).toInt();

    if (json['rating'] != null) {
      calculatedRating = (json['rating'] as num).toDouble();
    } else if (rSum > 0 && rCount > 0) {
      calculatedRating = rSum / rCount;
    }

    final String mediaUrl = json['mediaUrl'] ?? json['audioUrl'] ?? "";
    String uuid = json['uuid']?.toString() ?? "";
    if (uuid.isEmpty) {
      uuid = generateUuid(mediaUrl);
    }

    // Try to extract stats if they are flattened at top level
    Map<String, dynamic> statsJson = json['stats'] ?? {};
    if (statsJson.isEmpty) {
        statsJson = {
            'likes_count': json['likesCount'] ?? json['likes_count'],
            'comments_count': json['commentsCount'] ?? json['comments_count'],
            'shares_count': json['sharesCount'] ?? json['shares_count'],
            'listeners_count': json['listenersCount'] ?? json['listeners_count'],
            'reviews_count': json['reviewsCount'] ?? json['reviews_count'],
        };
    }

    return EpisodeModel(
      uuid: uuid,
      title: json['subtitle'] ?? json['name'] ?? json['title'] ?? "",
      description: json['description'] ?? json['desc'] ?? "",
      mediaUrl: mediaUrl,
      imageUrl: json['imageUrl'] ?? "",
      source: json['source'] ?? "",
      userId: json['userId']?.toString() ?? "",
      rating: min(calculatedRating, 5.0),
      ratingSum: rSum,
      ratingCount: rCount,
      contentType: json['contentType'] != null
          ? ContentType.values.firstWhere(
              (e) => e.name == json['contentType'],
              orElse: () => ContentType.podcast,
            )
          : ContentType.podcast,
      transcript: json['transcript'],
      reviews: (json['reviews'] != null && json['reviews'] is List)
          ? List<ReviewModel>.from(
              (json['reviews'] as List).map((x) {
                if (x is Map<String, dynamic>) return ReviewModel.fromMap(x);
                return ReviewModel(
                  userId: '',
                  username: '',
                  rating: 0,
                  comment: '',
                );
              }),
            )
          : null,
      stats: EpisodeStats.fromJson(statsJson),
      interactions: json['interactions'] != null
          ? EpisodeInteractions.fromJson(json['interactions'])
          : const EpisodeInteractions(),
      isLiked: json['isLiked'] ?? false,
      isCommented: json['isCommented'] ?? false,
      isReviewed: json['isReviewed'] ?? false,
      isViewed: json['isViewed'] ?? false,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'uuid': uuid,
      'title': title,
      'description': description,
      'mediaUrl': mediaUrl,
      'imageUrl': imageUrl,
      "source": source,
      "userId": userId,
      "rating": rating,
      "rating_sum": ratingSum,
      "rating_count": ratingCount,
      "contentType": contentType.name,
      "transcript": transcript,
      "reviews": reviews?.map((x) => x.toMap()).toList(),
      "stats": stats.toJson(),
      "interactions": interactions.toJson(),
      "isLiked": isLiked,
      "isCommented": isCommented,
      "isReviewed": isReviewed,
      "isViewed": isViewed,
    };
  }

  @override
  List<Object?> get props => [
    uuid,
    isLiked,
    isCommented,
    isReviewed,
    isViewed,
    ratingSum,
    ratingCount,
  ];
}

class PodcastSeriesModel {
  final String uuid;
  final String name;
  final String description;
  final String popularityRank;
  final String imageUrl;
  final List<String> genres;
  final double? rating;
  final double? ratingSum;
  final int? ratingCount;
  final String? userId;
  List<EpisodeModel> episodes;

  PodcastSeriesModel({
    required this.uuid,
    required this.name,
    required this.description,
    required this.popularityRank,
    required this.imageUrl,
    required this.episodes,
    required this.genres,
    this.rating,
    this.ratingSum,
    this.ratingCount,
    this.userId,
  });

  double get avgRating {
    double calculated = 0.0;
    if (ratingSum != null && ratingCount != null && ratingCount! > 0) {
      calculated = ratingSum! / ratingCount!;
    } else if (rating != null && rating! > 0) {
      calculated = rating!;
    } else if (episodes.isNotEmpty) {
      double total = 0;
      int count = 0;
      for (var ep in episodes) {
        if (ep.rating > 0) {
          total += ep.rating;
          count++;
        }
      }
      if (count > 0) calculated = total / count;
    }
    return min(calculated, 5.0);
  }

  PodcastSeriesModel copyWith({
    String? uuid,
    String? name,
    String? description,
    String? popularityRank,
    String? imageUrl,
    List<String>? genres,
    double? rating,
    double? ratingSum,
    int? ratingCount,
    String? userId,
    List<EpisodeModel>? episodes,
  }) {
    return PodcastSeriesModel(
      uuid: uuid ?? this.uuid,
      name: name ?? this.name,
      description: description ?? this.description,
      popularityRank: popularityRank ?? this.popularityRank,
      imageUrl: imageUrl ?? this.imageUrl,
      genres: genres ?? this.genres,
      rating: rating ?? this.rating,
      ratingSum: ratingSum ?? this.ratingSum,
      ratingCount: ratingCount ?? this.ratingCount,
      userId: userId ?? this.userId,
      episodes: episodes ?? this.episodes,
    );
  }

  factory PodcastSeriesModel.fromJson(Map<String, dynamic> json) {
    final episodesRaw = json['episodes'] ?? json['podcasts'];
    final List<dynamic> episodesJson = episodesRaw is List ? episodesRaw : [];

    final seriesUserId =
        (json['userId'] ?? json['podcastId'] ?? json['uuid'] ?? "").toString();

    final episodes = episodesJson.map((e) {
      final map = Map<String, dynamic>.from(e);
      if (map['userId'] == null || map['userId'] == "") {
        map['userId'] = seriesUserId;
      }
      return EpisodeModel.fromJson(map);
    }).toList();

    return PodcastSeriesModel(
      uuid: json['uuid'] ?? "",
      name: json['name'] ?? json['podcastName'] ?? "",
      description: json['description'] ?? json['podcastDesc'] ?? "",
      popularityRank: json['popularityRank']?.toString() ?? "0",
      imageUrl: json['imageUrl'] ?? json['podcastImage'] ?? "",
      episodes: episodes,
      rating: json['rating'] != null
          ? (json['rating'] as num).toDouble()
          : null,
      ratingSum: json['rating_sum'] != null
          ? (json['rating_sum'] as num).toDouble()
          : null,
      ratingCount: json['rating_count'] != null
          ? (json['rating_count'] as num).toInt()
          : null,
      userId: seriesUserId,
      genres: json['genres'] != null
          ? List<String>.from(json['genres'])
          : (json['podcastCategory'] != null
                ? [json['podcastCategory'].toString()]
                : []),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'uuid': uuid,
      'name': name,
      'description': description,
      'popularityRank': popularityRank,
      'imageUrl': imageUrl,
      'genres': genres,
      'rating': rating,
      'rating_sum': ratingSum,
      'rating_count': ratingCount,
      'userId': userId,
      'episodes': episodes.map((e) => e.toJson()).toList(),
    };
  }
}

class PopularContentModel {
  final String popularityRankId;
  final List<PodcastSeriesModel> podcastSeries;

  PopularContentModel({
    required this.popularityRankId,
    required this.podcastSeries,
  });

  factory PopularContentModel.fromJson(Map<String, dynamic> json) {
    final seriesJson = json['podcastSeries'] as List? ?? [];
    final seriesList = seriesJson
        .where((e) => e != null)
        .map((e) => PodcastSeriesModel.fromJson(Map<String, dynamic>.from(e)))
        .toList();

    return PopularContentModel(
      popularityRankId: json['popularityRankId'] ?? json['topChartsId'] ?? "",
      podcastSeries: seriesList,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      "popularityRankId": popularityRankId,
      "podcastSeries": podcastSeries.map((e) => e.toJson()).toList(),
    };
  }

  List<EpisodeModel> get allEpisodes =>
      podcastSeries.expand((series) => series.episodes).toList();

  PopularContentModel copyWith({
    String? popularityRankId,
    List<PodcastSeriesModel>? podcastSeries,
  }) {
    return PopularContentModel(
      popularityRankId: popularityRankId ?? this.popularityRankId,
      podcastSeries: podcastSeries ?? this.podcastSeries,
    );
  }
}
