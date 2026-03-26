import 'package:dartz/dartz.dart';
import 'package:liste/core/errors/failure.dart';
import 'package:liste/screens/listener_flow/audio_books/domain/entity/books_entity.dart';
import 'package:liste/screens/listener_flow/audio_books/domain/repos/book_repo.dart';

class GetAudioBooksUsecase {
  final BookRepo bookRepo;

  GetAudioBooksUsecase({required this.bookRepo});

  Future<Either<Failure, List<BooksEntity>>> call() async {
    return await bookRepo.getBooks();
  }
}
