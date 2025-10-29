import '../models/user_progress_model.dart';

abstract class MusicRemoteDataSource{
  Future<void> saveUserProgress(UserProgressModel userProgress);
  Future<List<UserProgressModel>> getUserProgress();
  Future<void> deleteUserProgress(String uuid);
}