import 'package:dartz/dartz.dart';
import 'package:liste/core/errors/failure.dart';

import '../../data/models/fav_model.dart';

abstract class FavRepo{
 Future<Either<Failure,List<FavModel>>> getUserFav();
 Future<Either<Failure,void>> toggleFav(String uuid);
}