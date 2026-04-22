import 'package:xml/xml.dart';
import 'package:http/http.dart' as http;
import 'package:flutter/foundation.dart';
import 'package:crypto/crypto.dart';
import 'dart:convert';

import '../../screens/listener_flow/user_home_tab/data/models/popular_content_model.dart';
import '../utils/enums.dart';

class RssMetadata {
  final String title;
  final String description;
  final String imageUrl;

  RssMetadata({
    required this.title,
    required this.description,
    required this.imageUrl,
  });
}

class RssParser {
  // -------------------------
  // METADATA
  // -------------------------
  static Future<RssMetadata?> getMetadata(String url) async {
    try {
      final response = await http.get(Uri.parse(url));
      if (response.statusCode != 200) return null;

      return compute(_parseMetadata, response.body);
    } catch (_) {
      return null;
    }
  }

  static RssMetadata? _parseMetadata(String body) {
    try {
      final document = XmlDocument.parse(body);
      final channel = document.findAllElements('channel').firstOrNull;
      if (channel == null) return null;

      final title = channel.getElement('title')?.text ?? 'RSS Feed';
      final description = _stripHtml(
        channel.getElement('description')?.text ?? '',
      );

      String imageUrl = '';

      final image = channel.getElement('image');
      if (image != null) {
        imageUrl = image.getElement('url')?.text ?? '';
      }

      if (imageUrl.isEmpty) {
        final itunesImage = channel.getElement('itunes:image');
        imageUrl = itunesImage?.getAttribute('href') ?? '';
      }

      return RssMetadata(
        title: title,
        description: description,
        imageUrl: imageUrl,
      );
    } catch (_) {
      return null;
    }
  }

  // -------------------------
  // EPISODES
  // -------------------------
  static Future<List<EpisodeModel>> parseRss(
    String url, {
    String? userId,
  }) async {
    try {
      final response = await http.get(Uri.parse(url));
      if (response.statusCode != 200) return [];

      return compute(_parseEpisodes, {'body': response.body, 'userId': userId});
    } catch (_) {
      return [];
    }
  }

  static List<EpisodeModel> _parseEpisodes(Map<String, dynamic> params) {
    final String body = params['body'];
    final String? userId = params['userId'];

    try {
      final document = XmlDocument.parse(body);
      final items = document.findAllElements('item');

      final List<EpisodeModel> episodes = [];

      for (final item in items) {
        final title = item.getElement('title')?.text ?? 'No Title';

        final description = _stripHtml(
          item.getElement('description')?.text ??
              item.getElement('itunes:summary')?.text ??
              '',
        );

        // -------------------------
        // SAFE MEDIA URL EXTRACTION
        // -------------------------
        String mediaUrl = '';

        final enclosure = item.getElement('enclosure');
        if (enclosure != null) {
          mediaUrl = enclosure.getAttribute('url') ?? '';
        }

        if (mediaUrl.isEmpty) {
          final mediaContent = item.findElements('media:content').firstOrNull;
          mediaUrl = mediaContent?.getAttribute('url') ?? '';
        }

        if (mediaUrl.isEmpty) {
          mediaUrl = item.getElement('link')?.text ?? '';
        }

        // skip invalid items
        if (mediaUrl.isEmpty) continue;

        // -------------------------
        // IMAGE
        // -------------------------
        String imageUrl = '';

        final itunesImage = item.getElement('itunes:image');
        if (itunesImage != null) {
          imageUrl = itunesImage.getAttribute('href') ?? '';
        }

        if (imageUrl.isEmpty) {
          final channelImage = document.findAllElements('image').firstOrNull;
          imageUrl = channelImage?.getElement('url')?.text ?? '';
        }

        // -------------------------
        // SAFE UUID (CRITICAL FIX)
        // -------------------------
        final seed = mediaUrl.isNotEmpty ? mediaUrl : title;

        final safeUuid = md5.convert(utf8.encode(seed)).toString();

        // -------------------------
        // BUILD MODEL
        // -------------------------
        episodes.add(
          EpisodeModel(
            uuid: safeUuid,
            title: title,
            description: description,
            mediaUrl: mediaUrl,
            imageUrl: imageUrl,
            userId: userId,
            contentType: ContentType.audio,
            source: "RSS",
          ),
        );
      }

      return episodes;
    } catch (e) {
      debugPrint("RSS parse error: $e");
      return [];
    }
  }

  // -------------------------
  // UTIL
  // -------------------------
  static String _stripHtml(String text) {
    return text.replaceAll(RegExp(r'<[^>]*>'), '').trim();
  }
}
