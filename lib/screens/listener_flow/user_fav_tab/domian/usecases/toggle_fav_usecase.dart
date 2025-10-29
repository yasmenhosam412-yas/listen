import 'package:dartz/dartz.dart';
import 'package:liste/core/errors/failure.dart';

import '../repos/fav_repo.dart';

class ToggleFavUseCase{
  final FavRepo favRepo;

  ToggleFavUseCase({required this.favRepo});

  Future<Either<Failure,void>> call(String uuid) async{
    return favRepo.toggleFav(uuid);
  }
}