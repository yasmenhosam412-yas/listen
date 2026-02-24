import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:liste/screens/listener_flow/user_home_tab/data/datasourse/local/local_datasourse_home.dart';
import 'package:liste/screens/listener_flow/user_home_tab/data/models/popular_content_model.dart';
import 'package:liste/screens/listener_flow/user_home_tab/domain/entity/last_listen.dart';

class LocalDataSourseHomeImpl extends LocalDataSourceHome {
  final FirebaseFirestore firestore;

  LocalDataSourseHomeImpl({required this.firestore});

  static const String _collectionName = 'last_listen';

  @override
  Future<void> saveLastListen(
      String uid,
      EpisodeModel lastEpisode,
      Duration progress,
      ) async {
    try {
      final data = {
        'episode': lastEpisode.toJson(),
        'progress': progress.inMilliseconds,
        'timestamp': FieldValue.serverTimestamp(),
      };

      await firestore.collection(_collectionName).doc(uid).set(data);
      if (kDebugMode) {
        print('✅ Last listen saved for user $uid');
      }
    } catch (e) {
      if (kDebugMode) {
        print('❌ Error saving last listen: $e');
      }
    }
  }

  @override
  Future<LastListenEntity> getLastListen(String uid) async {
    try {
      final doc = await firestore.collection(_collectionName).doc(uid).get();

      if (!doc.exists || doc.data() == null) {
        return _emptyLastListen(uid);
      }

      final data = doc.data()!;
      final episodeData = Map<String, dynamic>.from(data['episode'] ?? {});
      final episode = EpisodeModel.fromJson(episodeData);

      final progressMs = data['progress'] ?? 0;
      final progress = Duration(milliseconds: progressMs);

      return LastListenEntity(
        uid: uid,
        episodeModel: episode,
        position: progress,
      );
    } catch (e) {
      if (kDebugMode) {
        print('❌ Error retrieving last listen: $e');
      }
      return _emptyLastListen(uid);
    }
  }

  Future<void> clearLastListen(String uid) async {
    try {
      await firestore.collection(_collectionName).doc(uid).delete();
      if (kDebugMode) {
        print('🗑️ Last listen cleared for user $uid');
      }
    } catch (e) {
      if (kDebugMode) {
        print('❌ Error clearing last listen: $e');
      }
    }
  }

  LastListenEntity _emptyLastListen(String uid) => LastListenEntity(
    uid: uid,
    episodeModel: EpisodeModel(
      uuid: "",
      title: "",
      description: "",
      audioUrl: "",
      imageUrl: "",
    ),
    position: Duration.zero,
  );



}
