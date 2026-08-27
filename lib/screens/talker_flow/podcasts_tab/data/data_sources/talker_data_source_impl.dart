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

      QuerySnapshot<Map<String, dynamic>> querySnapshot;
      try {
        querySnapshot = await firebaseFirestore
            .collection("podcasts")
            .doc(userId)
            .collection("episodes_published")
            .get(const GetOptions(source: Source.server));
      } catch (_) {
        querySnapshot = await firebaseFirestore
            .collection("podcasts")
            .doc(userId)
            .collection("episodes_published")
            .get();
      }

      if (querySnapshot.docs.isEmpty) {
        return [];
      }

      final List<PodcastEpisodePublishModel> episodes = [];
      for (final doc in querySnapshot.docs) {
        try {
          final data = Map<String, dynamic>.from(doc.data());
          data['uuid'] = (data['uuid'] ?? doc.id).toString();
          episodes.add(PodcastEpisodePublishModel.fromJson(data));
        } catch (e) {
          if (kDebugMode) {
            print("Skip unpublished episode ${doc.id}: $e");
          }
        }
      }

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
      final userId = firebaseAuth.currentUser?.uid;
      if (userId == null) return;

      await firebaseFirestore
          .collection("podcasts")
          .doc(userId)
          .collection("episodes_published")
          .doc(id)
          .delete();
          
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

      final docRef = firebaseFirestore
          .collection("podcasts")
          .doc(userId)
          .collection("episodes_published")
          .doc(episode.uuid);

      // Use doc(uuid).set(..., merge: true) to support RSS items that don't have a doc yet.
      await docRef.set(episode.toFirestoreDocument(), SetOptions(merge: true));
    } catch (e) {
      if (kDebugMode) {
        print("Error updating episode: $e");
      }
      rethrow;
    }
  }
}
