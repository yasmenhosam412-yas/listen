import 'package:dartz/dartz.dart';
import 'package:liste/core/errors/failure.dart';
import 'package:liste/screens/listener_flow/user_fav_tab/domian/repos/fav_repo.dart';

import '../../data/models/fav_model.dart';

class GetUserFavouriteUseCase {
  final FavRepo favRepo;

  GetUserFavouriteUseCase({required this.favRepo});

  Future<Either<Failure,List<FavModel>>> call() async {
    return favRepo.getUserFav();
  }
}
