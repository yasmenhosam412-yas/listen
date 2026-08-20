import 'package:liste/core/utils/enums.dart';
import 'package:liste/screens/listener_flow/user_home_tab/data/models/popular_content_model.dart';

class DownloadedEpisode {
  const DownloadedEpisode({
    required this.uuid,
    required this.title,
    required this.description,
    required this.imageUrl,
    required this.remoteMediaUrl,
    required this.localPath,
    required this.downloadedAtMs,
    required this.bytes,
    this.source,
    this.userId,
    this.contentType = ContentType.podcast,
  });

  final String uuid;
  final String title;
  final String description;
  final String imageUrl;
  final String remoteMediaUrl;
  final String localPath;
  final int downloadedAtMs;
  final int bytes;
  final String? source;
  final String? userId;
  final ContentType contentType;

  DateTime get downloadedAt =>
      DateTime.fromMillisecondsSinceEpoch(downloadedAtMs);

  EpisodeModel toEpisode() {
    return EpisodeModel(
      uuid: uuid,
      title: title,
      description: description,
      mediaUrl: remoteMediaUrl,
      imageUrl: imageUrl,
      source: source ?? 'Offline',
      userId: userId,
      contentType: contentType,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'uuid': uuid,
      'title': title,
      'description': description,
      'imageUrl': imageUrl,
      'remoteMediaUrl': remoteMediaUrl,
      'localPath': localPath,
      'downloadedAtMs': downloadedAtMs,
      'bytes': bytes,
      'source': source,
      'userId': userId,
      'contentType': contentType.name,
    };
  }

  factory DownloadedEpisode.fromMap(Map<dynamic, dynamic> map) {
    final typeName = map['contentType']?.toString();
    var contentType = ContentType.podcast;
    if (typeName != null) {
      for (final type in ContentType.values) {
        if (type.name == typeName) {
          contentType = type;
          break;
        }
      }
    }
    return DownloadedEpisode(
      uuid: map['uuid']?.toString() ?? '',
      title: map['title']?.toString() ?? '',
      description: map['description']?.toString() ?? '',
      imageUrl: map['imageUrl']?.toString() ?? '',
      remoteMediaUrl: map['remoteMediaUrl']?.toString() ?? '',
      localPath: map['localPath']?.toString() ?? '',
      downloadedAtMs: (map['downloadedAtMs'] as num?)?.toInt() ?? 0,
      bytes: (map['bytes'] as num?)?.toInt() ?? 0,
      source: map['source']?.toString(),
      userId: map['userId']?.toString(),
      contentType: contentType,
    );
  }
}
