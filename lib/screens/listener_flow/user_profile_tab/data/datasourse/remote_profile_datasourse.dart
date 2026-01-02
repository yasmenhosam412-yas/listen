import 'package:firebase_auth/firebase_auth.dart';
import 'package:liste/screens/auth/data/models/user_model.dart';

import '../../../../../core/utils/enums.dart';
import '../../../user_home_tab/data/models/popular_content_model.dart';
import '../../../user_home_tab/data/models/user_progress_model.dart';
import '../models/user_plan.dart';

abstract class RemoteProfileDataSourse {
  Future<UserModel> getAllUserProfile(String uid);

  Future<String> saveUserPlan(UserPlan userPlan, String uid);

  Future<UserPlan> editUserPlan(UserPlan userPlan, String uid);

  Future<UserModel> editUserProfile(String username, String uid, String? image);

  Future<UserPlan?> getUserPlan(String uid);

  Future<List<UserProgressModel>> getUserProgresses();

  Future<void> saveUserProgresses(UserProgressModel userProgress);

  Future<void> saveUserCompleted(UserProgressModel userProgressModle);

  Future<List<UserProgressModel>> getUserCompleted();

  Future<void> editPassword(String old, String newPass);

  Future<PopularContentModel> getLastesPodcastsByCategory(
    List<Genre> categories,
    String lang, {
    int page = 1,
    int limit = 10,
  });
}
