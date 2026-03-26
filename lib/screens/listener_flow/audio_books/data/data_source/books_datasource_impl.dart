import 'package:dio/dio.dart';
import '../../domain/entity/books_entity.dart';
import 'books_datasource.dart';

class BooksDatasourceImpl extends BooksDatasource {
  final Dio _dio = Dio(
    BaseOptions(
      connectTimeout: Duration(seconds: 5),
      receiveTimeout: Duration(seconds: 5),
    ),
  );

  @override
  Future<List<BooksEntity>> getBooks({String query = ""}) async {
    try {
      // 1️⃣ Search LibriVox for books
      final lvResponse = await _dio.get(
        'https://librivox.org/api/feed/audiobooks/',
        queryParameters: {
          'format': 'json',
          'title': query,
          'limit': 15,
        },
      );

      final List books = lvResponse.data['books'] ?? [];

      List<BooksEntity> resultEntities = [];

      for (final book in books) {
        final authorsList = (book['authors'] != null && book['authors'].isNotEmpty)
            ? ['${book['authors'][0]['first_name']} ${book['authors'][0]['last_name']}']
            : ['Unknown Author'];

        final bookName = book['title'] ?? 'Unknown Title';
        final language = book['language'] ?? 'Unknown';

        List<String> mp3Urls = [];

        // 2️⃣ Parse possible Archive identifier from the URL
        final lvUrl = book['url_librivox'] as String?;
        if (lvUrl != null) {
          final idMatch = RegExp(r'/([a-z0-9\-_]+)_librivox/?$').firstMatch(lvUrl);
          final archiveId = idMatch?.group(1);

          if (archiveId != null) {
            // 3️⃣ Call Archive metadata API
            final archiveRes = await _dio.get('https://archive.org/metadata/$archiveId');
            final files = archiveRes.data['files'] as List<dynamic>?;

            if (files != null) {
              for (final f in files) {
                final fmt = f['format']?.toString().toLowerCase() ?? '';
                final name = f['name']?.toString() ?? '';

                // pick direct mp3 formats
                if (fmt.contains('mp3') && !name.endsWith('.zip')) {
                  mp3Urls.add('https://archive.org/stream/$archiveId/$name');
                }
              }
            }
          }
        }

        // Add entity only if we found any mp3 links
        if (mp3Urls.isNotEmpty) {
          resultEntities.add(BooksEntity(
            bookName: bookName,
            authors: authorsList,
            language: language,
            audioUrls: mp3Urls,
          ));
        }
      }

      return resultEntities;
    } catch (e) {
      print('Error fetching books: $e');
      return [];
    }
  }
}