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

      final List<PodcastEpisodePublishModel> episodes = [];

      for (var doc in querySnapshot.docs) {
        final data = doc.data();
        final uuid = data['uuid'] ?? doc.id;

        final interactionDoc = await firebaseFirestore
            .collection("episode_interactions")
            .doc(uuid)
            .get();

        if (interactionDoc.exists) {
          final intData = interactionDoc.data()!;
          data['reviews_count'] = intData['reviews_count'] ?? 0;
          data['likes'] = intData['likes'] ?? 0;
          data['viewers'] = intData['viewers'] ?? 0;
          data['completions'] = intData['completions'] ?? 0;

          final revSnap = await interactionDoc.reference
              .collection("reviews")
              .get();
          data['reviews'] = revSnap.docs.map((d) => d.data()).toList();
        }

        episodes.add(PodcastEpisodePublishModel.fromJson(data));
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
