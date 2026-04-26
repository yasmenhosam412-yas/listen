import 'package:flutter/foundation.dart';
import 'package:xml/xml_events.dart' as xml_events;
import 'package:http/http.dart' as http;
import 'package:crypto/crypto.dart';
import 'dart:convert';
import '../../screens/listener_flow/user_home_tab/data/models/popular_content_model.dart';
import '../utils/enums.dart';

class RssParser {
  static Future<List<EpisodeModel>> parseRss(
    String url, {
    String? userId,
    int? limit,
    int? offset,
  }) async {
    final List<EpisodeModel> episodes = [];
    int count = 0;
    int currentOffset = offset ?? 0;

    await for (final episode in parseRssStream(url, userId: userId)) {
      if (currentOffset > 0) {
        currentOffset--;
        continue;
      }
      episodes.add(episode);
      count++;
      if (limit != null && count >= limit) break;
    }
    return episodes;
  }

  static Stream<EpisodeModel> parseRssStream(
    String url, {
    String? userId,
  }) async* {
    final client = http.Client();
    try {
      final request = http.Request('GET', Uri.parse(url));
      final response = await client.send(request);
      if (response.statusCode != 200) return;

      // الحل هنا: تحويل الـ List<XmlEvent> إلى Stream<XmlEvent> مفرد
      final stream = response.stream
          .transform(utf8.decoder)
          .transform(xml_events.XmlEventDecoder())
          .expand((events) => events); // دي أهم خطوة عشان تحل أخطاء الـ Getter

      Map<String, String> currentItem = {};
      String? currentTagName;
      bool inItem = false;
      String channelImageUrl = '';

      await for (final event in stream) {
        if (event is xml_events.XmlStartElementEvent) {
          currentTagName = event.name;
          if (currentTagName == 'item') {
            inItem = true;
            currentItem = {};
          }
          if (inItem) {
            if (currentTagName == 'enclosure') {
              currentItem['mediaUrl'] =
                  event.attributes
                      .where((a) => a.name == 'url')
                      .firstOrNull
                      ?.value ??
                  '';
            } else if (currentTagName == 'itunes:image') {
              currentItem['imageUrl'] =
                  event.attributes
                      .where((a) => a.name == 'href')
                      .firstOrNull
                      ?.value ??
                  '';
            }
          } else if (currentTagName == 'itunes:image' ||
              currentTagName == 'image') {
            channelImageUrl =
                event.attributes
                    .where((a) => a.name == 'href' || a.name == 'url')
                    .firstOrNull
                    ?.value ??
                channelImageUrl;
          }
        } else if (inItem &&
            (event is xml_events.XmlTextEvent ||
                event is xml_events.XmlCDATAEvent)) {
          // التعامل مع النص سواء كان Text عادي أو CDATA
          final text = (event is xml_events.XmlTextEvent)
              ? event.text
              : (event as xml_events.XmlCDATAEvent).text;
          currentItem[currentTagName ?? ''] =
              (currentItem[currentTagName ?? ''] ?? '') + text;
        } else if (event is xml_events.XmlEndElementEvent &&
            event.name == 'item') {
          inItem = false;
          final mediaUrl = currentItem['mediaUrl'] ?? currentItem['link'] ?? '';
          if (mediaUrl.isNotEmpty) {
            yield EpisodeModel(
              uuid: md5.convert(utf8.encode(mediaUrl)).toString(),
              title: (currentItem['title'] ?? 'Untitled').trim(),
              description: (currentItem['description'] ?? '').replaceAll(
                RegExp(r'<[^>]*>'),
                '',
              ),
              mediaUrl: mediaUrl,
              imageUrl: currentItem['imageUrl'] ?? channelImageUrl,
              userId: userId,
              contentType: ContentType.audio,
            );
          }
        }
      }
    } catch (e) {
      if (kDebugMode) {
        print("RSS Error: $e");
      }
    } finally {
      client.close();
    }
  }
}
