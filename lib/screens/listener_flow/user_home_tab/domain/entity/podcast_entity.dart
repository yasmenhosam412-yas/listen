class PopularContentEntity {
  final String popularityRankId;
  final List<PodcastSeriesEntity> podcastSeries;

  PopularContentEntity({
    required this.popularityRankId,
    required this.podcastSeries,
  });
}

class PodcastSeriesEntity {
  final String uuid;
  final String name;
  final String description;
  final String popularityRank;
  final String imageUrl;
  final String audioUrl;

  PodcastSeriesEntity({
    required this.uuid,
    required this.name,
    required this.description,
    required this.popularityRank,
    required this.imageUrl,
    required this.audioUrl,
  });
}
