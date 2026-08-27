import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:liste/core/helpers/rss_parser.dart';
import 'package:liste/core/utils/enums.dart';
import 'package:liste/screens/listener_flow/user_home_tab/data/models/popular_content_model.dart';

/// Dedupes RSS items against already-published episodes and pages them in.
class ChannelRssPager {
  ChannelRssPager({this.pageSize = 20, this.fetchLimit = 100});

  final int pageSize;
  final int fetchLimit;

  final List<EpisodeModel> buffer = [];
  final Set<String> knownUuids = {};

  static String stableIdFromMediaUrl(String mediaUrl) {
    final trimmed = mediaUrl.trim();
    if (trimmed.isEmpty) return '';
    return md5.convert(utf8.encode(trimmed)).toString();
  }

  void seedFromSeries(List<EpisodeModel> episodes) {
    for (final episode in episodes) {
      knownUuids.add(episode.uuid);
      if (episode.contentType == ContentType.rss) continue;
      final fromMedia = stableIdFromMediaUrl(episode.mediaUrl);
      if (fromMedia.isNotEmpty) knownUuids.add(fromMedia);
    }
  }

  Future<List<EpisodeModel>> fetchFeed(String feedUrl, String userId) {
    return RssParser.parseRss(feedUrl, userId: userId, limit: fetchLimit);
  }

  /// Adds unseen RSS rows to [buffer]. Returns the first page to show immediately.
  List<EpisodeModel> ingestParsed({
    required List<EpisodeModel> parsed,
    required int visibleCount,
    required int publishedCount,
    required EpisodeModel Function(EpisodeModel episode) decorate,
  }) {
    final toAppend = <EpisodeModel>[];
    var virtualVisibleCount = visibleCount;
    for (final episode in parsed) {
      if (!episode.isListableEpisode) continue;
      final mediaId = stableIdFromMediaUrl(episode.mediaUrl);
      if (knownUuids.contains(episode.uuid) ||
          (mediaId.isNotEmpty && knownUuids.contains(mediaId))) {
        continue;
      }
      knownUuids.add(episode.uuid);
      if (mediaId.isNotEmpty) knownUuids.add(mediaId);
      buffer.add(episode);
      final rssShown = virtualVisibleCount - publishedCount;
      if (rssShown < pageSize) {
        toAppend.add(decorate(episode));
        virtualVisibleCount++;
      }
    }
    return toAppend;
  }

  List<EpisodeModel> nextPage({
    required int visibleCount,
    required int publishedCount,
    required EpisodeModel Function(EpisodeModel episode) decorate,
  }) {
    final rssShown = visibleCount - publishedCount;
    return buffer.skip(rssShown).take(pageSize).map(decorate).toList();
  }
}
