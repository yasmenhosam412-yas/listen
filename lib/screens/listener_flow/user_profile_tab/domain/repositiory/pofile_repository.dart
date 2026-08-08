import 'package:dartz/dartz.dart';
import 'package:liste/core/errors/failure.dart';
import 'package:liste/screens/auth/data/models/user_model.dart';
import 'package:liste/screens/listener_flow/user_profile_tab/data/models/user_plan.dart';

import '../../../../../core/utils/enums.dart';
import '../../../user_home_tab/data/models/popular_content_model.dart';
import '../../../user_home_tab/data/models/user_progress_model.dart';

abstract class ProfileRepository {
  Future<Either<Failure, UserModel>> getAllUserProfile(String uid);
  Future<Either<Failure, List<EpisodeModel>>> getPodcastEpisodes(String uuid);

  Future<Either<Failure, String>> saveUserPlan(String uid, EpisodeModel userPlan);

  Future<Either<Failure, UserPlan>> editUserPlan(String uid, UserPlan userPlan);

  Future<Either<Failure, List<EpisodeModel>>> getUserPlan(String uid);
  Future<Either<Failure, String>> deleteUserPlan(String episodeUuid, String uid);

  Future<Either<Failure, PopularContentModel>> getPodcastbyCategory(
    List<Genre> categoies,
    String lang, {
    int page = 1,
    int limit = 10,
  });

  Future<Either<Failure, List<UserProgressModel>>> getUserProgresses();
  Future<Either<Failure, void>> clearUserProgresses();

  Future<Either<Failure, void>> saveUserProgresses(
    UserProgressModel userProgress,
  );

  Future<Either<Failure, void>> saveUserCompleted(
    UserProgressModel userProgressModle,
  );

  Future<Either<Failure, List<UserProgressModel>>> getUserCompleted();

  Future<Either<Failure, UserModel>> editUserProfile(
    String username,
    String uid,
    String? image,
  );

  Future<Either<Failure, UserModel>> updateFavouriteCategories(
    String uid,
    List<String> categories,
  );

  Future<Either<Failure, void>> editPassword(
    String oldPass,
    String newPass,
  );
}
