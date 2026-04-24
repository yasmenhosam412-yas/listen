import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:liste/screens/talker_flow/home_tab/data/models/podcast_episode_publish.dart';
import 'package:liste/screens/talker_flow/podcasts_tab/data/data_sources/talker_data_source.dart';

class TalkerDataSourceImpl extends TalkerDataSource {
  final FirebaseFirestore firebaseFirestore;
  final FirebaseAuth firebaseAuth;

  TalkerDataSourceImpl({
    required this.firebaseFirestore,
    required this.firebaseAuth,
  });

  @override
  Future<List<PodcastEpisodePublishModel>> getUserPublished() async {
    try {
      final userId = firebaseAuth.currentUser?.uid;
      if (userId == null) throw Exception("User not logged in");

      final querySnapshot = await firebaseFirestore
          .collection("podcasts")
          .doc(userId)
          .collection("episodes_published")
          .get();

      if (querySnapshot.docs.isEmpty) {
        return [];
      }

      final List<PodcastEpisodePublishModel> episodes = await Future.wait(
        querySnapshot.docs.map((doc) async {
          final data = doc.data();
          
          final userIntDoc = await doc.reference
              .collection("interactions")
              .doc(userId)
              .get();

          if (userIntDoc.exists) {
            final userData = userIntDoc.data() as Map<String, dynamic>;
            data['isLiked'] = userData['liked'] ?? false;
            data['isCommented'] = userData['commented'] ?? false;
            data['isReviewed'] = userData['reviewed'] ?? false;
            data['isViewed'] = userData['viewed'] ?? false;
          }

          return PodcastEpisodePublishModel.fromJson(data);
        }),
      );

      return episodes;
    } catch (e) {
      if (kDebugMode) {
        print("Error fetching user podcasts: $e");
      }
      return [];
    }
  }

  @override
  Future<void> deleteEpisode(String id) async {
    try {
      final result = await firebaseFirestore
          .collection("podcasts")
          .doc(FirebaseAuth.instance.currentUser!.uid)
          .collection("episodes_published")
          .where("uuid", isEqualTo: id)
          .get();

      for (var doc in result.docs) {
        await doc.reference.delete();
      }
    } catch (e) {
      if (kDebugMode) {
        print("Error delete user podcasts: $e");
      }
    }
  }

  @override
  Future<void> updateEpisode(PodcastEpisodePublishModel episode) async {
    try {
      final userId = firebaseAuth.currentUser?.uid;
      if (userId == null) throw Exception("User not logged in");

      final result = await firebaseFirestore
          .collection("podcasts")
          .doc(userId)
          .collection("episodes_published")
          .where("uuid", isEqualTo: episode.uuid)
          .get();

      for (var doc in result.docs) {
        await doc.reference.update(episode.toJson());
      }
    } catch (e) {
      if (kDebugMode) {
        print("Error updating episode: $e");
      }
      throw e;
    }
  }
}
