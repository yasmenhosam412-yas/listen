import 'package:firebase_auth/firebase_auth.dart';
import 'package:hive/hive.dart';
import '../models/user_progress_model.dart';
import 'data_source_remote_music.dart';

class MusicDataSourceImpl extends MusicRemoteDataSource {
  final Box progressBox;
  final Map<String, int> _lastSavedTimestamps = {};

  MusicDataSourceImpl({required this.progressBox});

  String _getUserKey(String userId) => 'user_$userId';

  Future<Map<String, dynamic>> _getUserProgressMap(String userId) async {
    return Map<String, dynamic>.from(
      progressBox.get(_getUserKey(userId), defaultValue: {}),
    );
  }

  Future<void> _saveUserProgressMap(
      String userId,
      Map<String, dynamic> userProgressMap,
      ) async {
    await progressBox.put(_getUserKey(userId), userProgressMap);
  }

  @override
  Future<void> saveUserProgress(UserProgressModel userProgress) async {
    try {
      final uid = FirebaseAuth.instance.currentUser!.uid;
      final now = DateTime.now().millisecondsSinceEpoch;

      // Throttle saves every 5 seconds
      if (_lastSavedTimestamps[userProgress.uuid] != null &&
          now - _lastSavedTimestamps[userProgress.uuid]! < 5000) {
        return;
      }
      _lastSavedTimestamps[userProgress.uuid] = now;

      final userMap = await _getUserProgressMap(uid);

      userMap[userProgress.uuid] = {
        "audioUrl": userProgress.audioUrl,
        "uuid": userProgress.uuid,
        "progress": userProgress.progress,
        "imageUrl": userProgress.imageUrl ?? "",
        "title": userProgress.title ?? "",
        "updatedAt": DateTime.now().toIso8601String(),
      };

      await _saveUserProgressMap(uid, userMap);
      print("✅ Progress saved for user $uid, track ${userProgress.title}");
    } catch (e) {
      print("❌ Error saving progress: $e");
    }
  }

  @override
  Future<List<UserProgressModel>> getUserProgress() async {
    try {
      final uid = FirebaseAuth.instance.currentUser!.uid;
      final userMap = await _getUserProgressMap(uid);

      return userMap.values.map((item) {
        return UserProgressModel(
          uuid: item['uuid'] as String,
          audioUrl: item['audioUrl'] as String,
          progress: item['progress'] as int,
          uid: uid,
          imageUrl: item['imageUrl'] ?? "",
          title: item['title'] ?? "",
        );
      }).toList();
    } catch (e) {
      print("❌ Error loading progress for user: $e");
      return [];
    }
  }

  Future<int> loadProgress(String uuid) async {
    try {
      final uid = FirebaseAuth.instance.currentUser?.uid;
      if (uid == null) return 0;

      final userMap = await _getUserProgressMap(uid);
      final saved = userMap[uuid];
      if (saved != null && saved['progress'] != null) {
        return saved['progress'] as int;
      }
    } catch (e) {
      print("❌ Error loading saved progress: $e");
    }
    return 0;
  }

  Future<void> deleteUserProgress(String uuid) async {
    try {
      final uid = FirebaseAuth.instance.currentUser?.uid;
      if (uid == null) return;

      final userMap = await _getUserProgressMap(uid);
      if (userMap.containsKey(uuid)) {
        userMap.remove(uuid);
        await _saveUserProgressMap(uid, userMap);
        print("🗑 Progress deleted for track $uuid");
      }
    } catch (e) {
      print("❌ Error deleting progress: $e");
    }
  }

  Future<void> clearAllProgress() async {
    try {
      final uid = FirebaseAuth.instance.currentUser?.uid;
      if (uid == null) return;

      await progressBox.delete(_getUserKey(uid));
      print("🧹 All progress cleared for user $uid");
    } catch (e) {
      print("❌ Error clearing all progress: $e");
    }
  }


}
