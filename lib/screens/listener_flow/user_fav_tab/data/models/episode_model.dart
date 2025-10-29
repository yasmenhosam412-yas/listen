class FavEpisode {
  final String uuid;
  final String audioUrl;
  final String imageUrl;

  FavEpisode({
    required this.uuid,
    required this.audioUrl,
    required this.imageUrl,
  });

  factory FavEpisode.fromJson(Map<String, dynamic> json) {
    return FavEpisode(
      uuid: json['uuid'] ?? '',
      audioUrl: json['audioUrl'] ?? '',
      imageUrl: json['imageUrl'] ?? '',
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'uuid': uuid,
      'audioUrl': audioUrl,
      'imageUrl': imageUrl,
    };
  }
}
