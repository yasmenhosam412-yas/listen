import 'package:flutter/foundation.dart';

import '../../../user_home_tab/data/models/popular_content_model.dart';

class FavModel {
  final String uuid;
  final String audioUrl;
  final String imageUrl;
  final String subtitle;
  final String description;
  final String source;
  final List<EpisodeModel> podcastSeries;

  FavModel({
    required this.uuid,
    required this.audioUrl,
    required this.imageUrl,
    required this.subtitle,
    required this.description,
    required this.podcastSeries, required this.source,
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
      source: json['source']
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'uuid': uuid,
      'audioUrl': audioUrl,
      'imageUrl': imageUrl,
      'subtitle': subtitle,
      'description': description,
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
    List<EpisodeModel>? podcastSeries,
  }) {
    return FavModel(
      uuid: uuid ?? this.uuid,
      audioUrl: audioUrl ?? this.audioUrl,
      imageUrl: imageUrl ?? this.imageUrl,
      subtitle: subtitle ?? this.subtitle,
      description: description ?? this.description,
      podcastSeries: podcastSeries ?? this.podcastSeries, source: source ?? this.source,
    );
  }
}
