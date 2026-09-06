import 'package:liste/screens/listener_flow/user_home_tab/data/models/popular_content_model.dart';

abstract final class EpisodeShare {
  static const String webHost = 'liste-2556d.web.app';

  static String urlFor(
    EpisodeModel episode, {
    String? title,
    String? source,
  }) {
    final cleanedTitle = _plain(
      (title ?? episode.title).trim(),
    );
    final cleanedSource = (source ?? episode.source ?? '').trim();
    final params = <String, String>{
      if (episode.uuid.trim().isNotEmpty) 'uuid': episode.uuid.trim(),
      if (episode.mediaUrl.trim().isNotEmpty)
        'audioUrl': episode.mediaUrl.trim(),
      if (cleanedTitle.isNotEmpty) 'title': cleanedTitle,
      if (episode.imageUrl.trim().isNotEmpty) 'image': episode.imageUrl.trim(),
      if (cleanedSource.isNotEmpty) 'source': cleanedSource,
    };
    return Uri(
      scheme: 'https',
      host: webHost,
      path: '/index.html',
      queryParameters: params.isEmpty ? null : params,
    ).toString();
  }

  static String _plain(String value) {
    return value
        .replaceAll(RegExp(r'<[^>]*>|&[^;]+;'), ' ')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
  }
}
