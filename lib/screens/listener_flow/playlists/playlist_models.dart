import 'package:liste/screens/listener_flow/user_home_tab/data/models/popular_content_model.dart';

class ListenerPlaylist {
  const ListenerPlaylist({
    required this.id,
    required this.title,
    required this.createdAtMs,
    this.episodes = const [],
  });

  final String id;
  final String title;
  final int createdAtMs;
  final List<EpisodeModel> episodes;

  ListenerPlaylist copyWith({
    String? title,
    List<EpisodeModel>? episodes,
  }) {
    return ListenerPlaylist(
      id: id,
      title: title ?? this.title,
      createdAtMs: createdAtMs,
      episodes: episodes ?? this.episodes,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'title': title,
      'createdAtMs': createdAtMs,
      'episodes': episodes.map((e) => e.toJson()).toList(),
    };
  }

  factory ListenerPlaylist.fromMap(Map<String, dynamic> map) {
    final raw = map['episodes'];
    final episodes = <EpisodeModel>[];
    if (raw is List) {
      for (final item in raw) {
        if (item is Map) {
          try {
            episodes.add(
              EpisodeModel.fromJson(Map<String, dynamic>.from(item)),
            );
          } catch (_) {}
        }
      }
    }
    return ListenerPlaylist(
      id: map['id']?.toString() ?? '',
      title: map['title']?.toString() ?? '',
      createdAtMs: (map['createdAtMs'] as num?)?.toInt() ?? 0,
      episodes: episodes,
    );
  }
}
