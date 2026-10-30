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
      likesCount: max(
        0,
        (json['likes_count'] ?? json['likesCount'] ?? 0).toInt(),
      ),
      commentsCount: max(
        0,
        (json['comments_count'] ?? json['commentsCount'] ?? 0).toInt(),
      ),
      reviewsCount: max(
        0,
        (json['reviews_count'] ?? json['reviewsCount'] ?? 0).toInt(),
      ),
      sharesCount: max(
        0,
        (json['shares_count'] ?? json['sharesCount'] ?? 0).toInt(),
      ),
      listenersCount: max(
        0,
        (json['listeners_count'] ?? json['listenersCount'] ?? 0).toInt(),
      ),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'likes_count': max(0, likesCount),
      'comments_count': max(0, commentsCount),
      'reviews_count': max(0, reviewsCount),
      'shares_count': max(0, sharesCount),
      'listeners_count': max(0, listenersCount),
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
      likesCount: max(0, likesCount ?? this.likesCount),
      commentsCount: max(0, commentsCount ?? this.commentsCount),
      reviewsCount: max(0, reviewsCount ?? this.reviewsCount),
      sharesCount: max(0, sharesCount ?? this.sharesCount),
      listenersCount: max(0, listenersCount ?? this.listenersCount),
    );
  }

  /// Keeps the larger counter on each field so optimistic UI is not overwritten
  /// by a stale snapshot.
  EpisodeStats mergePreferHigher(EpisodeStats other) {
    return EpisodeStats(
      likesCount: max(likesCount, other.likesCount),
      commentsCount: max(commentsCount, other.commentsCount),
      reviewsCount: max(reviewsCount, other.reviewsCount),
      sharesCount: max(sharesCount, other.sharesCount),
      listenersCount: max(listenersCount, other.listenersCount),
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
  final List<String> viewedUserIds;

  const EpisodeInteractions({
    this.likedUserIds = const [],
    this.commentedUserIds = const [],
    this.savedUserIds = const [],
    this.reviewedUserIds = const [],
    this.viewedUserIds = const [],
  });

  factory EpisodeInteractions.fromJson(Map<String, dynamic> json) {
    return EpisodeInteractions(
      likedUserIds: List<String>.from(
        json['liked_user_ids'] ?? json['likedUserIds'] ?? [],
      ),
      commentedUserIds: List<String>.from(
        json['commented_user_ids'] ?? json['commentedUserIds'] ?? [],
      ),
      savedUserIds: List<String>.from(
        json['saved_user_ids'] ?? json['savedUserIds'] ?? [],
      ),
      reviewedUserIds: List<String>.from(
        json['reviewed_user_ids'] ?? json['reviewedUserIds'] ?? [],
      ),
      viewedUserIds: List<String>.from(
        json['viewed_user_ids'] ?? json['viewedUserIds'] ?? [],
      ),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'liked_user_ids': likedUserIds,
      'commented_user_ids': commentedUserIds,
      'saved_user_ids': savedUserIds,
      'reviewed_user_ids': reviewedUserIds,
      'viewed_user_ids': viewedUserIds,
    };
  }

  EpisodeInteractions copyWith({
    List<String>? likedUserIds,
    List<String>? commentedUserIds,
    List<String>? savedUserIds,
    List<String>? reviewedUserIds,
    List<String>? viewedUserIds,
  }) {
    return EpisodeInteractions(
      likedUserIds: likedUserIds ?? this.likedUserIds,
      commentedUserIds: commentedUserIds ?? this.commentedUserIds,
      savedUserIds: savedUserIds ?? this.savedUserIds,
      reviewedUserIds: reviewedUserIds ?? this.reviewedUserIds,
      viewedUserIds: viewedUserIds ?? this.viewedUserIds,
    );
  }

  @override
  List<Object?> get props => [
    likedUserIds,
    commentedUserIds,
    savedUserIds,
    reviewedUserIds,
    viewedUserIds,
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
  final String categoryName;
  final String podcastName;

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
    this.categoryName = '',
    this.podcastName = '',
  });

  int get likesCount => stats.likesCount;

  int get commentsCount => stats.commentsCount;

  int get reviewsCount => stats.reviewsCount;

  int get sharesCount => stats.sharesCount;

  int get listenersCount => stats.listenersCount;

  /// True when this is a real episode (not the empty placeholder from last-listen).
  bool get hasPlayableMedia =>
      uuid.trim().isNotEmpty && mediaUrl.trim().isNotEmpty;

  bool get isRssFeedEpisode =>
      contentType != ContentType.rss &&
      (source ?? '').trim().toUpperCase() == 'RSS';

  bool get isRssPlaceholder =>
      contentType == ContentType.rss ||
      (title.trim().isEmpty && looksLikeRssFeedUrl(mediaUrl));

  /// Real episode the listener/talker should see in a list.
  bool get isListableEpisode {
    if (isRssPlaceholder) return false;
    if (title.trim().isEmpty) return false;
    if (mediaUrl.trim().isEmpty) return false;
    return true;
  }

  static bool looksLikeRssFeedUrl(String url) {
    final u = url.trim().toLowerCase();
    if (u.isEmpty) return false;
    return u.contains('rss') ||
        u.contains('/feed') ||
        u.contains('format=rss') ||
        u.endsWith('.xml');
  }

  static String podcastNameFromJson(Map<String, dynamic> json) {
    final direct = (json['podcastName'] ??
            json['seriesName'] ??
            json['podcastSeriesName'] ??
            '')
        .toString()
        .trim();
    if (direct.isNotEmpty) return direct;
    final series = json['podcastSeries'];
    if (series is Map) {
      final name = (series['name'] ?? series['podcastName'] ?? '')
          .toString()
          .trim();
      if (name.isNotEmpty) return name;
    }
    return '';
  }

  static String categoryNameFromJson(Map<String, dynamic> json) {
    final named = (json['categoryName'] ?? json['episodeCategory'] ?? '')
        .toString()
        .trim();
    if (named.isNotEmpty) return named;
    final raw = json['category'];
    if (raw is String && raw.trim().isNotEmpty) {
      final isEnum = ListeningCategory.values.any((e) => e.name == raw);
      if (!isEnum) return raw.trim();
    }
    return '';
  }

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
    String? categoryName,
    String? podcastName,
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
      categoryName: categoryName ?? this.categoryName,
      podcastName: podcastName ?? this.podcastName,
    );
  }

  static String generateUuid(String url) {
    if (url.isEmpty) return "unknown_${url.hashCode.abs()}";
    return url.hashCode.abs().toString();
  }

  static double _asDouble(dynamic value) {
    if (value is num) return value.toDouble();
    return 0.0;
  }

  static int _asInt(dynamic value) {
    if (value is num) return value.toInt();
    return 0;
  }

  factory EpisodeModel.fromJson(Map<String, dynamic> json) {
    double calculatedRating = 0.0;
    double rSum = _asDouble(json['rating_sum'] ?? json['ratingSum']);
    int rCount = _asInt(json['rating_count'] ?? json['ratingCount']);

    if (json['rating'] is num) {
      calculatedRating = (json['rating'] as num).toDouble();
    } else if (rSum > 0 && rCount > 0) {
      calculatedRating = rSum / rCount;
    }

    final String mediaUrl = json['mediaUrl'] ?? json['audioUrl'] ?? "";
    String uuid = json['uuid']?.toString() ?? "";
    if (uuid.isEmpty) {
      uuid = generateUuid(mediaUrl);
    }

    Map<String, dynamic> statsRaw = json['stats'] is Map
        ? Map<String, dynamic>.from(json['stats'])
        : {};
    Map<String, dynamic> statsJson = {
      'likes_count':
          statsRaw['likes_count'] ??
          statsRaw['likesCount'] ??
          json['likes_count'] ??
          json['likesCount'] ??
          json['stats.likes_count'] ??
          0,
      'comments_count':
          statsRaw['comments_count'] ??
          statsRaw['commentsCount'] ??
          json['comments_count'] ??
          json['commentsCount'] ??
          json['stats.comments_count'] ??
          0,
      'shares_count':
          statsRaw['shares_count'] ??
          statsRaw['sharesCount'] ??
          json['shares_count'] ??
          json['sharesCount'] ??
          json['stats.shares_count'] ??
          0,
      'listeners_count':
          statsRaw['listeners_count'] ??
          statsRaw['listenersCount'] ??
          json['listeners_count'] ??
          json['listenersCount'] ??
          json['stats.listeners_count'] ??
          0,
      'reviews_count':
          statsRaw['reviews_count'] ??
          statsRaw['reviewsCount'] ??
          json['reviews_count'] ??
          json['reviewsCount'] ??
          json['stats.reviews_count'] ??
          0,
    };

    Map<String, dynamic> intRaw = json['interactions'] is Map
        ? Map<String, dynamic>.from(json['interactions'])
        : {};
    List<String> getIds(String key) {
      final raw = intRaw[key] ?? json['interactions.$key'];
      if (raw is! List) return const [];
      return [for (final id in raw) id.toString()];
    }

    final interactions = EpisodeInteractions(
      likedUserIds: getIds('liked_user_ids'),
      commentedUserIds: getIds('commented_user_ids'),
      savedUserIds: getIds('saved_user_ids'),
      reviewedUserIds: getIds('reviewed_user_ids'),
      viewedUserIds: getIds('viewed_user_ids'),
    );

    String readText(Object? value) => value?.toString().trim() ?? '';
    final title = [json['name'], json['title'], json['subtitle']]
        .map(readText)
        .firstWhere((text) => text.isNotEmpty, orElse: () => '');

    return EpisodeModel(
      uuid: uuid,
      title: title,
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
          : (json['isFromRss'] == true ? ContentType.rss : ContentType.podcast),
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
      interactions: interactions,
      isLiked: json['isLiked'] ?? false,
      isCommented: json['isCommented'] ?? false,
      isReviewed: json['isReviewed'] ?? false,
      isViewed: json['isViewed'] ?? false,
      categoryName: EpisodeModel.categoryNameFromJson(json),
      podcastName: EpisodeModel.podcastNameFromJson(json),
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
      "categoryName": categoryName,
      if (podcastName.trim().isNotEmpty) "podcastName": podcastName.trim(),
    };
  }

  Map<String, dynamic> toLastListenJson() {
    return {
      'uuid': uuid,
      'title': title,
      'mediaUrl': mediaUrl,
      'imageUrl': imageUrl,
      'source': source,
      'userId': userId,
      'contentType': contentType.name,
      if (podcastName.trim().isNotEmpty) 'podcastName': podcastName.trim(),
    };
  }

  @override
  List<Object?> get props => [
    uuid,
    isLiked,
    isCommented,
    isReviewed,
    isViewed,
    categoryName,
    podcastName,
    ratingSum,
    ratingCount,
    stats,
    interactions,
    reviews,
  ];
}

class PodcastSeriesModel extends Equatable {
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
  final List<EpisodeModel> episodes;

  const PodcastSeriesModel({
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
    double totalSum = ratingSum ?? 0.0;
    int totalCount = ratingCount ?? 0;

    for (var ep in episodes) {
      totalSum += ep.ratingSum;
      totalCount += ep.ratingCount;
    }

    if (totalCount > 0) {
      return min(totalSum / totalCount, 5.0);
    }

    if (rating != null && rating! > 0) return rating!;

    double epTotal = 0;
    int epCount = 0;
    for (var ep in episodes) {
      if (ep.rating > 0) {
        epTotal += ep.rating;
        epCount++;
      }
    }
    if (epCount > 0) return min(epTotal / epCount, 5.0);

    return 0.0;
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
    final seriesName = (json['name'] ?? json['podcastName'] ?? "").toString().trim();

    final episodes = episodesJson.map((e) {
      final map = Map<String, dynamic>.from(e);
      if (map['userId'] == null || map['userId'] == "") {
        map['userId'] = seriesUserId;
      }
      if (seriesName.isNotEmpty &&
          (map['podcastName'] == null ||
              map['podcastName'].toString().trim().isEmpty)) {
        map['podcastName'] = seriesName;
      }
      return EpisodeModel.fromJson(map);
    }).toList();

    var seriesImage = (json['imageUrl'] ?? json['podcastImage'] ?? "")
        .toString();
    if (seriesImage.isEmpty) {
      for (final ep in episodes) {
        final u = ep.imageUrl.trim();
        if (u.isNotEmpty) {
          seriesImage = ep.imageUrl;
          break;
        }
      }
    }

    return PodcastSeriesModel(
      uuid: json['uuid'] ?? "",
      name: json['name'] ?? json['podcastName'] ?? "",
      description: json['description'] ?? json['podcastDesc'] ?? "",
      popularityRank: json['popularityRank']?.toString() ?? "0",
      imageUrl: seriesImage,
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

  @override
  List<Object?> get props => [
    uuid,
    name,
    description,
    popularityRank,
    imageUrl,
    genres,
    rating,
    ratingSum,
    ratingCount,
    userId,
    episodes,
  ];
}

class PopularContentModel extends Equatable {
  final String popularityRankId;
  final List<PodcastSeriesModel> podcastSeries;

  const PopularContentModel({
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

  @override
  List<Object?> get props => [popularityRankId, podcastSeries];
}
