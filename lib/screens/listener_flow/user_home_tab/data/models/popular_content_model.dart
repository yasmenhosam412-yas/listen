import 'dart:math';

import 'package:equatable/equatable.dart';
import 'package:liste/screens/talker_flow/podcasts_tab/data/models/review_model.dart';
import '../../../../../core/utils/enums.dart';

class EpisodeModel extends Equatable {
  final String uuid;
  final String title;
  final String description;
  final String mediaUrl;
  final String imageUrl;
  final String? source;
  final String? userId;
  final double rating;
  final ContentType contentType;
  final String? transcript;
  final List<ReviewModel>? reviews;

  const EpisodeModel({
    required this.uuid,
    required this.title,
    required this.description,
    required this.mediaUrl,
    required this.imageUrl,
    this.source,
    this.userId,
    this.rating = 0.0,
    this.contentType = ContentType.podcast,
    this.transcript,
    this.reviews,
  });

  EpisodeModel copyWith({
    String? uuid,
    String? title,
    String? description,
    String? mediaUrl,
    String? imageUrl,
    String? source,
    String? userId,
    double? rating,
    ContentType? contentType,
    String? transcript,
    List<ReviewModel>? reviews,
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
      contentType: contentType ?? this.contentType,
      transcript: transcript ?? this.transcript,
      reviews: reviews ?? this.reviews,
    );
  }

  factory EpisodeModel.fromJson(Map<String, dynamic> json) {
    double calculatedRating = 0.0;

    if (json['rating'] != null) {
      calculatedRating = (json['rating'] as num).toDouble();
    } else if (json['rating_sum'] != null && json['rating_count'] != null) {
      double sum = (json['rating_sum'] as num).toDouble();
      int count = (json['rating_count'] as num).toInt();
      if (count > 0) calculatedRating = sum / count;
    } else if (json['reviews'] != null && json['reviews'] is List) {
      final reviewsList = json['reviews'] as List;
      if (reviewsList.isNotEmpty) {
        double total = 0;
        int count = 0;
        for (var r in reviewsList) {
          if (r['rating'] != null) {
            total += (r['rating'] as num).toDouble();
            count++;
          }
        }
        if (count > 0) calculatedRating = total / count;
      }
    }

    return EpisodeModel(
      uuid: json['uuid'] ?? "",
      title: json['subtitle'] ?? json['name'] ?? json['title'] ?? "",
      description: json['description'] ?? json['desc'] ?? "",
      mediaUrl: json['mediaUrl'] ?? json['audioUrl'] ?? "",
      imageUrl: json['imageUrl'] ?? "",
      source: json['source'] ?? "",
      userId: json['userId'] ?? "",
      rating: min(calculatedRating, 5.0),
      contentType: json['contentType'] != null
          ? ContentType.values.firstWhere(
              (e) => e.name == json['contentType'],
              orElse: () => ContentType.podcast,
            )
          : ContentType.podcast,
      transcript: json['transcript'],
      reviews: (json['reviews'] != null && json['reviews'] is List)
          ? List<ReviewModel>.from(
              (json['reviews'] as List).map((x) => ReviewModel.fromMap(x)))
          : null,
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
      "contentType": contentType.name,
      "transcript": transcript,
      "reviews": reviews?.map((x) => x.toMap()).toList(),
    };
  }

  @override
  List<Object?> get props => [uuid];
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

  factory PodcastSeriesModel.fromJson(Map<String, dynamic> json) {
    final episodesRaw = json['episodes'] ?? json['podcasts'];
    final List<dynamic> episodesJson = episodesRaw is List ? episodesRaw : [];

    final episodes = episodesJson
        .map((e) {
          final map = Map<String, dynamic>.from(e);
          if (map['userId'] == null)
            map['userId'] = json['userId'] ?? json['uuid'];
          return EpisodeModel.fromJson(map);
        })
        .toList();

    return PodcastSeriesModel(
      uuid: json['uuid'] ?? "",
      name: json['name'] ?? json['podcastName'] ?? "",
      description: json['description'] ?? json['podcastDesc'] ?? "",
      popularityRank: json['popularityRank']?.toString() ?? "0",
      imageUrl: json['imageUrl'] ?? json['podcastImage'] ?? "",
      episodes: episodes,
      rating: json['rating'] != null ? (json['rating'] as num).toDouble() : null,
      ratingSum:
          json['rating_sum'] != null ? (json['rating_sum'] as num).toDouble() : null,
      ratingCount:
          json['rating_count'] != null ? (json['rating_count'] as num).toInt() : null,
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
