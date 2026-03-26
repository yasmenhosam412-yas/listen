import 'package:dartz/dartz.dart';

import '../../../../../core/errors/failure.dart';
import '../entity/books_entity.dart';

abstract class BookRepo {
  Future<Either<Failure, List<BooksEntity>>> getBooks();
}
