import 'package:audio_service/audio_service.dart';
import 'package:liste/core/utils/network_image_url_optimizer.dart';
import 'package:liste/screens/listener_flow/offline_library/presentation/offline_library_cubit.dart';
import 'package:liste/screens/listener_flow/user_home_tab/data/models/popular_content_model.dart';

class OfflinePlayback {
  static MediaItem mediaItemFor(
    EpisodeModel episode,
    OfflineLibraryCubit? cubit, {
    int progress = 0,
    Duration? duration,
  }) {
    final local = cubit?.localFilePath(episode.uuid);
    final id = local != null ? Uri.file(local).toString() : episode.mediaUrl;
    return MediaItem(
      id: id,
      album: episode.podcastName.trim().isEmpty
          ? 'Listen'
          : episode.podcastName.trim(),
      title: episode.title,
      artUri: () {
        final raw = episode.imageUrl.trim();
        if (raw.isEmpty) return null;
        final optimized = NetworkImageUrlOptimizer.optimize(
          raw,
          NetworkImagePreset.thumb,
        );
        return Uri.tryParse(optimized);
      }(),
      displayDescription: episode.description,
      duration: duration != null && duration.inMilliseconds > 0 ? duration : null,
      extras: {
        'uuid': episode.uuid,
        'progress': progress,
        'contentType': episode.contentType.name,
        'userId': episode.userId,
        'source': episode.source,
        'remoteUrl': episode.mediaUrl,
        if (episode.podcastName.trim().isNotEmpty)
          'podcastName': episode.podcastName.trim(),
        if (local != null) 'localPath': local,
      },
    );
  }

  static String remoteUrlOf(MediaItem item) {
    final remote = item.extras?['remoteUrl'] as String?;
    if (remote != null && remote.trim().isNotEmpty) return remote;
    return item.id;
  }
}
