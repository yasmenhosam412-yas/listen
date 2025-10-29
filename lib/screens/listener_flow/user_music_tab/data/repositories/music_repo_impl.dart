import 'package:dartz/dartz.dart';
import 'package:liste/core/errors/failure.dart';
import 'package:liste/screens/listener_flow/user_music_tab/data/datasourse/data_source_remote_music.dart';
import 'package:liste/screens/listener_flow/user_music_tab/domain/repositiory/music_repo.dart';

import '../models/user_progress_model.dart';

class MusicRepoImpl extends MusicRepository {
  final MusicRemoteDataSource musicRemoteDataSource;

  MusicRepoImpl({required this.musicRemoteDataSource});

  @override
  Future<Either<Failure, void>> saveUserProgresses(
    UserProgressModel userProgress,
  ) async {
    try {
      final result = await musicRemoteDataSource.saveUserProgress(userProgress);
      return Right(result);
    } catch (e) {
      return Left(ServerFailure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, List<UserProgressModel>>> getUserProgresses() async {
    try {
      final result = await musicRemoteDataSource.getUserProgress();
      return Right(result);
    } catch (e) {
      return Left(ServerFailure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, void>> deleteUserProgresses(String uuid) async {
    try {
      final result = await musicRemoteDataSource.deleteUserProgress(uuid);
      return Right(result);
    } catch (e) {
      return Left(ServerFailure(e.toString()));
    }
  }
}
