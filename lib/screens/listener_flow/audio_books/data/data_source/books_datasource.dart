import 'package:liste/screens/listener_flow/audio_books/domain/entity/books_entity.dart';

abstract class BooksDatasource {
  Future<List<BooksEntity>> getBooks();
}