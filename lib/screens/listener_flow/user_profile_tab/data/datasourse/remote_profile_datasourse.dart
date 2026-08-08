import 'package:liste/screens/auth/data/models/user_model.dart';

import '../../../../../core/utils/enums.dart';
import '../../../user_home_tab/data/models/popular_content_model.dart';
import '../../../user_home_tab/data/models/user_progress_model.dart';
import '../models/user_plan.dart';

abstract class RemoteProfileDataSourse {
  Future<UserModel> getAllUserProfile(String uid);
  Future<List<EpisodeModel>> getPodcastEpisodes(String uuid);

  Future<String> saveUserPlan(EpisodeModel episode, String uid);

  Future<UserPlan> editUserPlan(UserPlan userPlan, String uid);
  Future<String> deleteUserPlan(String episodeUuid, String uid);

  Future<UserModel> editUserProfile(String username, String uid, String? image);

  Future<UserModel> updateFavouriteCategories(
    String uid,
    List<String> categories,
  );

  Future<List<EpisodeModel>?> getUserPlan(String uid);

  Future<List<UserProgressModel>> getUserProgresses();

  Future<void> saveUserProgresses(UserProgressModel userProgress);
  Future<void> clearUserProgresses();

  Future<void> saveUserCompleted(UserProgressModel userProgressModle);

  Future<List<UserProgressModel>> getUserCompleted();

  Future<void> editPassword(String old, String newPass);

  Future<PopularContentModel> getLastestPodcastsByCategory(
    List<Genre> categories,
    String lang, {
    int page = 1,
    int limit = 10,
  });
}
