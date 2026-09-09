import 'package:flutter/foundation.dart';

import '../../../user_home_tab/data/models/popular_content_model.dart';

class FavModel {
  final String? uuid;
  final String? audioUrl;
  final String? imageUrl;
  final String? subtitle;
  final String? description;
  final String? source;
  final String? seriesId;
  final String? podcastName;
  final String? categoryName;
  final List<EpisodeModel> podcastSeries;

  FavModel({
    this.uuid,
    this.audioUrl,
    this.imageUrl,
    this.subtitle,
    this.description,
    required this.podcastSeries,
    this.source,
    this.seriesId,
    this.podcastName,
    this.categoryName,
  });

  factory FavModel.fromJson(Map<String, dynamic> json) {
    List<EpisodeModel> episodes = [];

    final podcastSeriesData = json['podcastSeries'];
    if (podcastSeriesData is Map<String, dynamic>) {
      final eps = podcastSeriesData['episodes'];
      if (eps is List) {
        episodes = eps
            .whereType<Map<String, dynamic>>()
            .map((e) => EpisodeModel.fromJson(e))
            .toList();
      }
    } else if (podcastSeriesData is List) {
      episodes = podcastSeriesData
          .whereType<Map<String, dynamic>>()
          .map((e) => EpisodeModel.fromJson(e))
          .toList();
    }

    if (kDebugMode) {
      print('📦 Parsed ${episodes.length} episodes for FavModel');
    }

    return FavModel(
      uuid: json['uuid'] ?? '',
      audioUrl: json['audioUrl'] ?? '',
      imageUrl: json['imageUrl'] ?? '',
      subtitle: json['subtitle'] ?? json['title'] ?? '',
      description: json['description'] ?? "",
      podcastSeries: episodes,
      source: json['source'],
      seriesId: json['seriesId']?.toString() ?? json['userId']?.toString(),
      podcastName: (json['podcastName'] ?? json['seriesName'] ?? '')
          .toString()
          .trim(),
      categoryName: (json['categoryName'] ?? '').toString().trim(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'uuid': uuid,
      'audioUrl': audioUrl,
      'imageUrl': imageUrl,
      'subtitle': subtitle,
      'description': description,
      'source': source,
      'seriesId': seriesId,
      'userId': seriesId,
      if ((podcastName ?? '').trim().isNotEmpty)
        'podcastName': podcastName!.trim(),
      if ((categoryName ?? '').trim().isNotEmpty)
        'categoryName': categoryName!.trim(),
      'podcastSeries': podcastSeries.map((e) => e.toJson()).toList(),
    };
  }

  FavModel copyWith({
    String? uuid,
    String? audioUrl,
    String? imageUrl,
    String? subtitle,
    String? description,
    String? source,
    String? seriesId,
    String? podcastName,
    String? categoryName,
    List<EpisodeModel>? podcastSeries,
  }) {
    return FavModel(
      uuid: uuid ?? this.uuid,
      audioUrl: audioUrl ?? this.audioUrl,
      imageUrl: imageUrl ?? this.imageUrl,
      subtitle: subtitle ?? this.subtitle,
      description: description ?? this.description,
      podcastSeries: podcastSeries ?? this.podcastSeries,
      source: source ?? this.source,
      seriesId: seriesId ?? this.seriesId,
      podcastName: podcastName ?? this.podcastName,
      categoryName: categoryName ?? this.categoryName,
    );
  }
}
