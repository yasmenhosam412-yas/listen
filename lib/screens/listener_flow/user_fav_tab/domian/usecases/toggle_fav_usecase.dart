import 'package:dartz/dartz.dart';
import 'package:liste/core/errors/failure.dart';
import 'package:liste/screens/listener_flow/user_home_tab/data/models/popular_content_model.dart';

import '../repos/fav_repo.dart';

class ToggleFavUseCase{
  final FavRepo favRepo;

  ToggleFavUseCase({required this.favRepo});

  Future<Either<Failure,void>> call(EpisodeModel episode, List<EpisodeModel> series) async{
    return favRepo.toggleFav(episode, series);
  }
}