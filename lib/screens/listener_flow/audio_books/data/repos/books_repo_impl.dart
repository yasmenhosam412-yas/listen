import 'package:dartz/dartz.dart';
import 'package:liste/core/errors/errors_handle.dart';
import 'package:liste/core/errors/failure.dart';
import 'package:liste/screens/listener_flow/audio_books/data/data_source/books_datasource.dart';
import 'package:liste/screens/listener_flow/audio_books/domain/entity/books_entity.dart';
import 'package:liste/screens/listener_flow/audio_books/domain/repos/book_repo.dart';

class BooksRepoImpl extends BookRepo {
  final BooksDatasource booksDatasource;

  BooksRepoImpl({required this.booksDatasource});

  @override
  Future<Either<Failure, List<BooksEntity>>> getBooks() async {
    try {
      final result = await booksDatasource.getBooks();
      return Right(result);
    } catch (e) {
      return Left(ServerFailure(e.toString()));
    }
  }
}
