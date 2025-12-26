import 'package:equatable/equatable.dart';

class EpisodeModel extends Equatable {
  final String uuid;
  final String title;
  final String description;
  final String audioUrl;
  final String imageUrl;
  final String? source;
  final String? userId;

  const EpisodeModel({
    required this.uuid,
    required this.title,
    required this.description,
    required this.audioUrl,
    required this.imageUrl,
    this.source,
    this.userId,
  });

  factory EpisodeModel.fromJson(Map<String, dynamic> json) {
    return EpisodeModel(
      uuid: json['uuid'] ?? "",
      title: json['subtitle'] ?? "",
      description: json['description'] ?? "",
      audioUrl: json['audioUrl'] ?? "",
      imageUrl: json['imageUrl'] ?? "",
      source: json['source'] ?? "",
      userId: json['userId'] ?? "",
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'uuid': uuid,
      'subtitle': title,
      'description': description,
      'audioUrl': audioUrl,
      'imageUrl': imageUrl,
      "source": source,
      "userId": userId,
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
  List<EpisodeModel> episodes;

  PodcastSeriesModel({
    required this.uuid,
    required this.name,
    required this.description,
    required this.popularityRank,
    required this.imageUrl,
    required this.episodes,
    required this.genres,
  });

  factory PodcastSeriesModel.fromJson(Map<String, dynamic> json) {
    final episodesJson = json['episodes'] as List? ?? [];
    final episodes = episodesJson.map((e) => EpisodeModel.fromJson(e)).toList();

    return PodcastSeriesModel(
      uuid: json['uuid'] ?? "",
      name: json['name'] ?? "",
      description: json['description'] ?? "",
      popularityRank: json['popularityRank'] ?? "0",
      imageUrl: json['imageUrl'] ?? "",
      episodes: episodes,
      genres: List<String>.from(json['genres'] ?? []),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'uuid': uuid,
      'name': name,
      'imageUrl': imageUrl,
      'audioUrl': episodes.first.audioUrl,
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
        .map((e) => PodcastSeriesModel.fromJson(e))
        .toList();

    return PopularContentModel(
      popularityRankId: json['popularityRankId'] ?? "",
      podcastSeries: seriesList,
    );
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
