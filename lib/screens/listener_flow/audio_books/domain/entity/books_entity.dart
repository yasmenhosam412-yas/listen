import 'package:xml/xml.dart';
import 'package:http/http.dart' as http;

class BooksEntity {
  final String bookName;
  final List<String> authors;
  final String language;
  final List<String> audioUrls;

  BooksEntity({
    required this.bookName,
    required this.authors,
    required this.language,
    required this.audioUrls,
  });
}

Future<List<BooksEntity>> fetchBooksFromXml(String rssUrl) async {
  try {
    final response = await http.get(Uri.parse(rssUrl));
    if (response.statusCode != 200) return [];

    final document = XmlDocument.parse(response.body);
    final books = <BooksEntity>[];

    for (final bookNode in document.findAllElements('book')) {
      final title = bookNode.getElement('title')?.text ?? 'Unknown Title';
      final language = bookNode.getElement('language')?.text ?? 'Unknown';

      // Get authors
      final authorsList = bookNode
          .findAllElements('author')
          .map((a) =>
      '${a.getElement('first_name')?.text ?? ''} ${a.getElement('last_name')?.text ?? ''}')
          .toList();
      if (authorsList.isEmpty) authorsList.add('Unknown Author');

      // MP3 ZIP file URL
      final zipUrl = bookNode.getElement('url_zip_file')?.text;
      final audioUrls = zipUrl != null ? [zipUrl] : [""];

      books.add(BooksEntity(
        bookName: title,
        authors: authorsList,
        language: language,
        audioUrls: audioUrls,
      ));
    }

    return books;
  } catch (e) {
    print('Error parsing XML: $e');
    return [];
  }
}