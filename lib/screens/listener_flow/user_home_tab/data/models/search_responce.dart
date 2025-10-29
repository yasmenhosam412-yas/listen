import 'package:liste/screens/listener_flow/user_home_tab/data/models/popular_content_model.dart';

class SearchResponse {
  final String searchId;
  final List<SearchEpisode> podcastEpisodes;

  SearchResponse({required this.searchId, required this.podcastEpisodes});

  factory SearchResponse.fromJson(Map<String, dynamic> json) {
    final episodesRaw = json['podcastEpisodes'];
    List<SearchEpisode> episodes = [];

    if (episodesRaw != null) {
      if (episodesRaw is List) {
        episodes = episodesRaw.map((e) => SearchEpisode.fromJson(e)).toList();
      } else if (episodesRaw is Map<String, dynamic>) {
        episodes = [SearchEpisode.fromJson(episodesRaw)];
      }
    }

    return SearchResponse(
      searchId: json['searchId'] ?? "",
      podcastEpisodes: episodes,
    );
  }
}

class SearchEpisode {
  final String uuid;
  final String name;
  final String description;
  final String audioUrl;
  final String imageUrl;
  final List<PodcastSeries> podcastSeries; // List instead of single

  SearchEpisode({
    required this.uuid,
    required this.name,
    required this.description,
    required this.audioUrl,
    required this.imageUrl,
    required this.podcastSeries,
  });

  factory SearchEpisode.fromJson(Map<String, dynamic> json) {
    final seriesRaw = json['podcastSeries'];
    List<PodcastSeries> seriesList = [];

    if (seriesRaw != null) {
      if (seriesRaw is List) {
        seriesList = seriesRaw.map((e) => PodcastSeries.fromJson(e)).toList();
      } else if (seriesRaw is Map<String, dynamic>) {
        seriesList = [PodcastSeries.fromJson(seriesRaw)];
      }
    }

    return SearchEpisode(
      uuid: json['uuid'] ?? "",
      name: json['name'] ?? "",
      description: json['description'] ?? "",
      audioUrl: json['audioUrl'] ?? "",
      imageUrl: json['imageUrl'] ?? "",
      podcastSeries: seriesList,
    );
  }
}

class PodcastSeries {
  final String uuid;
  final String name;
  final String description;
  final String imageUrl;
  List<EpisodeModel> episodes;
  PodcastSeries({
    required this.uuid,
    required this.name,
    required this.description,
    required this.imageUrl,
    this.episodes = const [],
  });

  factory PodcastSeries.fromJson(Map<String, dynamic> json) {
    return PodcastSeries(
      uuid: json['uuid'] ?? "",
      name: json['name'] ?? "",
      description: json['description'] ?? "",
      imageUrl: json['imageUrl'] ?? "",
      episodes: [], // initially empty
    );
  }
}
