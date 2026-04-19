import 'package:xml/xml.dart';
import 'package:http/http.dart' as http;
import '../../screens/listener_flow/user_home_tab/data/models/popular_content_model.dart';
import '../utils/enums.dart';

class RssMetadata {
  final String title;
  final String description;
  final String imageUrl;

  RssMetadata({required this.title, required this.description, required this.imageUrl});
}

class RssParser {
  static Future<RssMetadata?> getMetadata(String url) async {
    try {
      final response = await http.get(Uri.parse(url));
      if (response.statusCode != 200) return null;

      final document = XmlDocument.parse(response.body);
      final channel = document.findAllElements('channel').firstOrNull;
      if (channel == null) return null;

      final title = channel.getElement('title')?.text ?? 'RSS Feed';
      final description = channel.getElement('description')?.text ?? '';
      
      String imageUrl = '';
      final imageElement = channel.getElement('image');
      if (imageElement != null) {
        imageUrl = imageElement.getElement('url')?.text ?? '';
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
    } catch (e) {
      return null;
    }
  }

  static Future<List<EpisodeModel>> parseRss(String url, {String? userId}) async {
    try {
      final response = await http.get(Uri.parse(url));
      if (response.statusCode != 200) return [];

      final document = XmlDocument.parse(response.body);
      final items = document.findAllElements('item');
      final List<EpisodeModel> episodes = [];

      for (var item in items) {
        final title = item.getElement('title')?.text ?? 'No Title';
        final description = item.getElement('description')?.text ?? 
                          item.getElement('itunes:summary')?.text ?? '';
        
        final enclosure = item.getElement('enclosure');
        final mediaUrl = enclosure?.getAttribute('url') ?? '';
        
        if (mediaUrl.isEmpty) continue;

        String imageUrl = '';
        final itunesImage = item.getElement('itunes:image');
        if (itunesImage != null) {
          imageUrl = itunesImage.getAttribute('href') ?? '';
        }
        
        if (imageUrl.isEmpty) {
          final channelImage = document.findAllElements('image').firstOrNull;
          imageUrl = channelImage?.getElement('url')?.text ?? '';
        }

        episodes.add(EpisodeModel(
          uuid: url + title,
          title: title,
          description: description,
          mediaUrl: mediaUrl,
          imageUrl: imageUrl,
          userId: userId,
          contentType: ContentType.audio,
          source: "RSS",
        ));
      }

      return episodes;
    } catch (e) {
      return [];
    }
  }
}
