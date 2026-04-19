import 'package:dartz/dartz.dart';
import 'package:flutter/foundation.dart';
import 'package:liste/core/errors/failure.dart';
import 'package:liste/screens/listener_flow/user_fav_tab/data/datasourse/remote_datasourse_fav.dart';
import 'package:liste/screens/listener_flow/user_fav_tab/domian/repos/fav_repo.dart';
import 'package:liste/screens/listener_flow/user_home_tab/data/models/popular_content_model.dart';

import '../models/fav_model.dart';

class FavRepoImpl extends FavRepo {
  final RemoteDataSourceFav remoteDataSourceFav;

  FavRepoImpl({required this.remoteDataSourceFav});

  @override
  Future<Either<Failure, List<FavModel>>> getUserFav() async {
    try {
      final response = await remoteDataSourceFav.getUserFav();
      return Right(response);
    } catch (e) {
      if (kDebugMode) {
        print(e.toString());
      }
      return Left(ServerFailure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, void>> toggleFav(
    EpisodeModel episode,
    List<EpisodeModel> series,
  ) async {
    try {
      final response = await remoteDataSourceFav.toggleFav(episode, series);
      return Right(response);
    } catch (e) {
      if (kDebugMode) {
        print("dddddddddd :${e.toString()}");
      }
      return Left(ServerFailure(e.toString()));
    }
  }
}
