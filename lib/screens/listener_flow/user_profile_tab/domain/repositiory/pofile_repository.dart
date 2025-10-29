import 'package:dartz/dartz.dart';
import 'package:liste/core/errors/failure.dart';
import 'package:liste/screens/auth/data/models/user_model.dart';
import 'package:liste/screens/listener_flow/user_music_tab/data/models/user_progress_model.dart';
import 'package:liste/screens/listener_flow/user_music_tab/domain/entity/user_progress.dart';
import 'package:liste/screens/listener_flow/user_profile_tab/data/models/user_plan.dart';

import '../../../../../core/utils/enums.dart';
import '../../../user_home_tab/data/models/popular_content_model.dart';

abstract class ProfileRepository {
  Future<Either<Failure, UserModel>> getAllUserProfile(String uid);

  Future<Either<Failure, String>> saveUserPlan(String uid, UserPlan userPlan);

  Future<Either<Failure, UserPlan>> getUserPlan(String uid);

  Future<Either<Failure, PopularContentModel>> getPodcastbyCategory(
    List<Genre> categoies,
    String lang, {
    int page = 1,
    int limit = 10,
  });

  Future<Either<Failure, List<UserProgressModel>>> getUserProgresses();

  Future<Either<Failure, void>> saveUserProgresses(
    UserProgressModel userProgress,
  );

  Future<Either<Failure, void>> saveUserCompleted(
    UserProgressModel userProgressModle,
  );

  Future<Either<Failure, List<UserProgressModel>>> getUserCompleted();
}
