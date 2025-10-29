import 'package:dartz/dartz.dart';
import 'package:liste/core/errors/failure.dart';

import '../../data/models/user_progress_model.dart';

abstract class MusicRepository{
  Future<Either<Failure,void>> saveUserProgresses(UserProgressModel userProgress);
  Future<Either<Failure,List<UserProgressModel>>> getUserProgresses();
  Future<Either<Failure,void>> deleteUserProgresses(String uuid);
}