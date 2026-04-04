import 'package:dartz/dartz.dart';
import 'package:liste/core/errors/failure.dart';
import 'package:liste/screens/listener_flow/user_home_tab/data/models/popular_content_model.dart';

import '../../data/models/fav_model.dart';

abstract class FavRepo {
  Future<Either<Failure, List<FavModel>>> getUserFav();
  Future<Either<Failure, void>> toggleFav(
    EpisodeModel episode,
    List<EpisodeModel> series,
  );
}
