import 'episode.dart';

class PodcastSeries {
  final String uuid;
  final String imageUrl;
  final List<Episode> episodes;

  PodcastSeries({
    required this.uuid,
    required this.imageUrl,
    required this.episodes,
  });

  factory PodcastSeries.fromJson(Map<String, dynamic> json) {
    return PodcastSeries(
      uuid: json['uuid'] ?? '',
      imageUrl: json['imageUrl'] ?? '',
      episodes: (json['episodes'] as List<dynamic>?)
          ?.map((e) => Episode.fromJson(e))
          .toList() ??
          [],
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'uuid': uuid,
      'imageUrl': imageUrl,
      'episodes': episodes.map((e) => e.toJson()).toList(),
    };
  }
}
