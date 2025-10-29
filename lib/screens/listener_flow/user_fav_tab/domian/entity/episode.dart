class Episode {
  final String uuid;
  final String audioUrl;
  final String imageUrl;

  Episode({
    required this.uuid,
    required this.audioUrl,
    required this.imageUrl,
  });

  factory Episode.fromJson(Map<String, dynamic> json) {
    return Episode(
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
