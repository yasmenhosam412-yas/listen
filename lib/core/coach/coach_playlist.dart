import 'package:liste/core/utils/enums.dart';
import 'package:liste/screens/listener_flow/user_home_tab/data/models/popular_content_model.dart';

/// One stop in a coach-curated listening playlist.
class CoachPlaylistItem {
  const CoachPlaylistItem({
    required this.episode,
    required this.category,
    this.series,
  });

  final EpisodeModel episode;
  final ListeningCategory category;
  final PodcastSeriesModel? series;

  String get coverUrl {
    final ep = episode.imageUrl.trim();
    if (ep.isNotEmpty) return ep;
    return series?.imageUrl.trim() ?? '';
  }
}

/// Ephemeral coach playlist built from the user's interests.
class CoachPlaylist {
  const CoachPlaylist({
    required this.id,
    required this.items,
  });

  final String id;
  final List<CoachPlaylistItem> items;

  List<EpisodeModel> get episodes => [for (final item in items) item.episode];

  List<String> get episodeIds => [
        for (final item in items)
          if (item.episode.uuid.trim().isNotEmpty) item.episode.uuid.trim(),
      ];

  Set<ListeningCategory> get categories => {
        for (final item in items) item.category,
      };

  bool get isEmpty => items.isEmpty;

  int get length => items.length;
}
