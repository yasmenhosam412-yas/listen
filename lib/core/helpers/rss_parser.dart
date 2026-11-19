import 'package:flutter/foundation.dart';
import 'package:xml/xml_events.dart' as xml_events;
import 'package:http/http.dart' as http;
import 'package:crypto/crypto.dart';
import 'dart:convert';
import '../../screens/listener_flow/user_home_tab/data/models/popular_content_model.dart';
import '../utils/enums.dart';

String? _charsetFromContentType(String? contentType) {
  if (contentType == null || contentType.isEmpty) return null;
  final lower = contentType.toLowerCase();
  final idx = lower.indexOf('charset=');
  if (idx == -1) return null;
  var s = contentType.substring(idx + 8).trim();
  if (s.startsWith('"')) {
    final end = s.indexOf('"', 1);
    if (end != -1) s = s.substring(1, end);
  } else if (s.startsWith("'")) {
    final end = s.indexOf("'", 1);
    if (end != -1) s = s.substring(1, end);
  } else {
    final semi = s.indexOf(';');
    if (semi != -1) s = s.substring(0, semi);
    final space = s.indexOf(' ');
    if (space != -1) s = s.substring(0, space);
  }
  return s.trim();
}

String? _encodingFromXmlDeclaration(List<int> bytes) {
  if (bytes.isEmpty) return null;
  final headLen = bytes.length < 4096 ? bytes.length : 4096;
  final head = latin1.decode(bytes.sublist(0, headLen), allowInvalid: true);
  final m = RegExp(
    r'''encoding\s*=\s*["']([^"']+)["']''',
    caseSensitive: false,
  ).firstMatch(head);
  return m?.group(1)?.trim();
}

String? _normalizeCharsetName(String? raw) {
  if (raw == null || raw.isEmpty) return null;
  return raw.toLowerCase().replaceAll('_', '-').trim();
}

bool _isLatinCompatibleCharset(String? c) {
  if (c == null || c.isEmpty) return false;
  return c == 'iso-8859-1' ||
      c == 'iso8859-1' ||
      c == 'latin1' ||
      c == 'latin-1' ||
      c == 'windows-1252' ||
      c == 'cp1252' ||
      c == 'iso-8859-15';
}

/// Decodes RSS/Atom XML bytes. Many feeds are not valid UTF-8 despite declaring it.
String _decodeRssXmlBytes(List<int> bytes, Map<String, String> headers) {
  if (bytes.isEmpty) return '';

  var start = 0;
  if (bytes.length >= 3 &&
      bytes[0] == 0xEF &&
      bytes[1] == 0xBB &&
      bytes[2] == 0xBF) {
    start = 3;
  }
  final slice = start > 0 ? bytes.sublist(start) : bytes;

  final fromHeader =
      _normalizeCharsetName(_charsetFromContentType(headers['content-type']));
  final fromXml = _normalizeCharsetName(_encodingFromXmlDeclaration(slice));
  final charset =
      (fromHeader != null && fromHeader.isNotEmpty) ? fromHeader : fromXml;

  if (_isLatinCompatibleCharset(charset)) {
    return latin1.decode(slice, allowInvalid: true);
  }
  if (charset == 'utf-8' || charset == 'utf8') {
    return utf8.decode(slice, allowMalformed: true);
  }

  try {
    return utf8.decode(slice, allowMalformed: false);
  } on FormatException {
    return latin1.decode(slice, allowInvalid: true);
  }
}

/// XML 1.0 disallows most C0 controls; feeds often include raw NUL or bad bytes.
String _stripIllegalXmlCharacters(String s) {
  return s.replaceAll(RegExp(r'[\x00-\x08\x0B\x0C\x0E-\x1F]'), '');
}

String _trimLeadingGarbageBeforeRoot(String s) {
  final i = s.indexOf('<');
  return i <= 0 ? s : s.substring(i);
}

String _prepareXmlString(String s) {
  return _trimLeadingGarbageBeforeRoot(_stripIllegalXmlCharacters(s));
}

final RegExp _rssItemBlock = RegExp(
  r'<item\b[^>]*>([\s\S]*?)</item>',
  caseSensitive: false,
);

String? _regexEnclosureUrl(String itemBlock) {
  final tag = RegExp(
    r'<enclosure\b([^>]*)/?>',
    caseSensitive: false,
  ).firstMatch(itemBlock);
  if (tag == null) return null;
  final attrs = tag.group(1)!;
  final url = RegExp(
    r'''url\s*=\s*["']([^"']+)["']''',
    caseSensitive: false,
  ).firstMatch(attrs);
  return url?.group(1)?.trim();
}

String? _regexMediaContentUrl(String itemBlock) {
  final m = RegExp(
    r'''<media:content\b[^>]*\burl\s*=\s*["']([^"']+)["']''',
    caseSensitive: false,
  ).firstMatch(itemBlock);
  return m?.group(1)?.trim();
}

String _regexTagText(String itemBlock, String tagName) {
  final esc = RegExp.escape(tagName);
  final cdata = RegExp(
    '<$esc\\b[^>]*>\\s*<!\\[CDATA\\[([\\s\\S]*?)\\]\\]>\\s*</$esc>',
    caseSensitive: false,
  ).firstMatch(itemBlock);
  if (cdata != null) {
    return cdata.group(1)?.trim() ?? '';
  }
  final plain = RegExp(
    '<$esc\\b[^>]*>\\s*([^<]*)\\s*</$esc>',
    caseSensitive: false,
  ).firstMatch(itemBlock);
  return plain?.group(1)?.trim() ?? '';
}

String _regexItemDescription(String itemBlock) {
  // Anchor/Spotify: `<description>` is often CDATA with real HTML; `<itunes:summary>`
  // duplicates the same text as XML-escaped `&lt;p&gt;...` — prefer description first.
  for (final tag in ['content:encoded', 'description', 'itunes:summary']) {
    final t = _regexTagText(itemBlock, tag);
    if (t.isNotEmpty) return t;
  }
  return '';
}

/// Removes invisible / odd Unicode and normalizes whitespace after HTML strip.
String _stripInvisibleAndControls(String s) {
  return s.replaceAll(
    RegExp(
      r'[\u0000-\u0008\u000B\u000C\u000E-\u001F\u007F'
      r'\u00AD\u200B-\u200F\u2028\u2029\uFEFF]',
    ),
    '',
  );
}

String _normalizeDescriptionWhitespace(String s) {
  return s
      .replaceAll(RegExp(r'[\r\n\t\v\f]+'), ' ')
      .replaceAll(RegExp(r' {2,}'), ' ')
      .trim();
}

/// Decodes common HTML/XML entities in RSS descriptions (feeds often leave entities raw).
String _decodeHtmlEntities(String s) {
  // Numeric character references (decimal and hex).
  var out = s.replaceAllMapped(RegExp(r'&#(\d{1,7});'), (m) {
    final code = int.tryParse(m.group(1)!);
    if (code == null || code < 1 || code > 0x10FFFF) return m.group(0)!;
    return String.fromCharCode(code);
  });
  out = out.replaceAllMapped(RegExp(r'&#x([0-9a-fA-F]{1,6});'), (m) {
    final code = int.tryParse(m.group(1)!, radix: 16);
    if (code == null || code < 1 || code > 0x10FFFF) return m.group(0)!;
    return String.fromCharCode(code);
  });

  // Named entities — decode &amp; last so sequences like &amp;#39; work.
  out = out
      .replaceAll('&lt;', '<')
      .replaceAll('&gt;', '>')
      .replaceAll('&quot;', '"')
      .replaceAll('&apos;', "'")
      .replaceAll('&nbsp;', ' ')
      .replaceAll('&copy;', '\u00A9')
      .replaceAll('&reg;', '\u00AE')
      .replaceAll('&trade;', '\u2122')
      .replaceAll('&hellip;', '\u2026')
      .replaceAll('&mdash;', '\u2014')
      .replaceAll('&ndash;', '\u2013')
      .replaceAll('&lsquo;', '\u2018')
      .replaceAll('&rsquo;', '\u2019')
      .replaceAll('&ldquo;', '\u201C')
      .replaceAll('&rdquo;', '\u201D')
      .replaceAll('&bull;', '\u2022')
      .replaceAll('&middot;', '\u00B7')
      .replaceAll('&deg;', '\u00B0')
      .replaceAll('&euro;', '\u20AC')
      .replaceAll('&pound;', '\u00A3')
      .replaceAll('&cent;', '\u00A2');
  while (out.contains('&amp;')) {
    out = out.replaceAll('&amp;', '&');
  }
  return out;
}

/// Plain text from RSS/HTML description fields.
String _sanitizeRssDescription(String raw) {
  if (raw.isEmpty) return '';
  var t = raw.replaceAll(RegExp(r'<[^>]*>'), '');
  // Multiple passes so `&amp;#8217;` → `&#8217;` → `'` and similar double-encoding works.
  for (var i = 0; i < 10; i++) {
    final next = _decodeHtmlEntities(t);
    if (next == t) break;
    t = next;
  }
  t = _stripInvisibleAndControls(t);
  t = _normalizeDescriptionWhitespace(t);
  return t;
}

String _regexItunesImageHref(String itemBlock) {
  final m = RegExp(
    r'''<itunes:image\b[^>]*\bhref\s*=\s*["']([^"']+)["']''',
    caseSensitive: false,
  ).firstMatch(itemBlock);
  return m?.group(1)?.trim() ?? '';
}

/// Many podcast RSS files are not well-formed XML (e.g. raw `<` in HTML descriptions).
/// This extracts standard RSS 2.0 `<item>` blocks without a strict XML parser.
String _rssMediaUrlNorm(String url) => url.trim().toLowerCase();

Iterable<EpisodeModel> _parseRssItemsRegex(
  String xml,
  String? userId, {
  Set<String>? knownNormalizedMediaUrls,
  bool stopAfterFirstKnownMedia = false,
}) sync* {
  for (final m in _rssItemBlock.allMatches(xml)) {
    final block = m.group(1) ?? '';
    final mediaUrl =
        _regexEnclosureUrl(block) ??
        _regexMediaContentUrl(block) ??
        _regexTagText(block, 'link');
    if (mediaUrl.isEmpty) continue;

    final norm = _rssMediaUrlNorm(mediaUrl);
    if (knownNormalizedMediaUrls != null &&
        knownNormalizedMediaUrls.isNotEmpty &&
        knownNormalizedMediaUrls.contains(norm) &&
        stopAfterFirstKnownMedia) {
      return;
    }

    final title = _regexTagText(block, 'title');
    final rawDesc = _regexItemDescription(block);
    final description = _sanitizeRssDescription(rawDesc);
    final imageUrl = _regexItunesImageHref(block);

    yield EpisodeModel(
      uuid: md5.convert(utf8.encode(mediaUrl)).toString(),
      title: title.isEmpty ? 'Untitled' : title,
      description: description,
      mediaUrl: mediaUrl,
      imageUrl: imageUrl,
      userId: userId,
      source: 'RSS',
      contentType: ContentType.audio,
      publishedAt: EpisodeModel.parsePublishedAt(_regexTagText(block, 'pubDate')),
    );
  }
}

bool _looksLikeXmlParseFailure(Object e) {
  final s = e.toString();
  return s.contains('XmlParserException') ||
      s.contains('XmlTagException') ||
      s.contains('XmlParentException');
}

class RssParser {
  /// Same normalization as channel dedupe / early-stop logic.
  static String normalizedMediaUrl(String url) => _rssMediaUrlNorm(url);

  /// [limit] / [offset] — use a small [limit] when polling for **newest** items only
  /// (most podcast feeds list newest first).
  ///
  /// When [stopAfterFirstKnownMedia] is true and [knownNormalizedMediaUrls] is non-empty,
  /// parsing stops at the first item whose media URL is in that set (newest-first feeds).
  static Future<List<EpisodeModel>> parseRss(
    String url, {
    String? userId,
    int? limit,
    int? offset,
    Set<String>? knownNormalizedMediaUrls,
    bool stopAfterFirstKnownMedia = false,
    bool bypassHttpCache = false,
  }) async {
    final List<EpisodeModel> episodes = [];
    int count = 0;
    int currentOffset = offset ?? 0;

    await for (
      final episode in parseRssStream(
        url,
        userId: userId,
        knownNormalizedMediaUrls: knownNormalizedMediaUrls,
        stopAfterFirstKnownMedia: stopAfterFirstKnownMedia,
        bypassHttpCache: bypassHttpCache,
      )
    ) {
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

  static Stream<EpisodeModel> _parseRssWithXmlEvents(
    String xmlString,
    String? userId, {
    Set<String>? knownNormalizedMediaUrls,
    bool stopAfterFirstKnownMedia = false,
  }) async* {
    final stream = Stream<String>.value(xmlString)
        .transform(xml_events.XmlEventDecoder())
        .expand((events) => events);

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
        final text = (event is xml_events.XmlTextEvent)
            ? event.value
            : (event as xml_events.XmlCDATAEvent).value;
        currentItem[currentTagName ?? ''] =
            (currentItem[currentTagName ?? ''] ?? '') + text;
      } else if (event is xml_events.XmlEndElementEvent &&
          event.name == 'item') {
        inItem = false;
        final mediaUrl = currentItem['mediaUrl'] ?? currentItem['link'] ?? '';
        if (mediaUrl.isNotEmpty) {
          final norm = _rssMediaUrlNorm(mediaUrl);
          if (knownNormalizedMediaUrls != null &&
              knownNormalizedMediaUrls.isNotEmpty &&
              knownNormalizedMediaUrls.contains(norm) &&
              stopAfterFirstKnownMedia) {
            return;
          }
          final rawDesc = [
            currentItem['content:encoded'],
            currentItem['description'],
            currentItem['itunes:summary'],
          ].whereType<String>().map((e) => e.trim()).firstWhere(
                (e) => e.isNotEmpty,
                orElse: () => '',
              );
          yield EpisodeModel(
            uuid: md5.convert(utf8.encode(mediaUrl)).toString(),
            title: (currentItem['title'] ?? 'Untitled').trim(),
            description: _sanitizeRssDescription(rawDesc),
            mediaUrl: mediaUrl,
            imageUrl: currentItem['imageUrl'] ?? channelImageUrl,
            userId: userId,
            source: 'RSS',
            contentType: ContentType.audio,
            publishedAt: EpisodeModel.parsePublishedAt(currentItem['pubDate']),
          );
        }
      }
    }
  }

  static Uri _requestUri(String url, {required bool bypassHttpCache}) {
    final uri = Uri.parse(url.trim());
    if (!bypassHttpCache) return uri;
    final params = Map<String, String>.from(uri.queryParameters);
    params['_rawi'] = DateTime.now().millisecondsSinceEpoch.toString();
    return uri.replace(queryParameters: params);
  }

  static Stream<EpisodeModel> parseRssStream(
    String url, {
    String? userId,
    Set<String>? knownNormalizedMediaUrls,
    bool stopAfterFirstKnownMedia = false,
    bool bypassHttpCache = false,
  }) async* {
    final client = http.Client();
    try {
      final request = http.Request(
        'GET',
        _requestUri(url, bypassHttpCache: bypassHttpCache),
      );
      request.headers['Cache-Control'] = 'no-cache';
      request.headers['Pragma'] = 'no-cache';
      final streamed = await client.send(request);
      if (streamed.statusCode != 200) return;

      final response = await http.Response.fromStream(streamed);
      final xmlString = _prepareXmlString(
        _decodeRssXmlBytes(response.bodyBytes, response.headers),
      );

      if (_rssItemBlock.hasMatch(xmlString)) {
        final fromRegex = _parseRssItemsRegex(
          xmlString,
          userId,
          knownNormalizedMediaUrls: knownNormalizedMediaUrls,
          stopAfterFirstKnownMedia: stopAfterFirstKnownMedia,
        ).toList();
        if (fromRegex.isNotEmpty) {
          yield* Stream.fromIterable(fromRegex);
          return;
        }
      }

      try {
        await for (
          final ep in _parseRssWithXmlEvents(
            xmlString,
            userId,
            knownNormalizedMediaUrls: knownNormalizedMediaUrls,
            stopAfterFirstKnownMedia: stopAfterFirstKnownMedia,
          )
        ) {
          yield ep;
        }
      } catch (e) {
        if (_looksLikeXmlParseFailure(e)) {
          final fallback = _parseRssItemsRegex(
            xmlString,
            userId,
            knownNormalizedMediaUrls: knownNormalizedMediaUrls,
            stopAfterFirstKnownMedia: stopAfterFirstKnownMedia,
          ).toList();
          if (fallback.isNotEmpty) {
            yield* Stream.fromIterable(fallback);
          }
        } else if (kDebugMode) {
          debugPrint('RSS Error: $e');
        }
      }
    } catch (e) {
      if (kDebugMode) {
        debugPrint('RSS Error: $e');
      }
    } finally {
      client.close();
    }
  }
}
