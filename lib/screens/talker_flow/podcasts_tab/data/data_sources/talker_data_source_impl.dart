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

      final docSnapshot = await firebaseFirestore
          .collection("episodes_published")
          .doc(userId)
          .get();

      if (!docSnapshot.exists) {
        return [];
      }

      final data = docSnapshot.data();
      if (data == null || data['podcasts'] == null) {
        return [];
      }

      final podcastsList = (data['podcasts'] as List)
          .map((e) => PodcastEpisodePublishModel.fromJson(e))
          .toList();

      return podcastsList;
    } catch (e) {
      if (kDebugMode) {
        print("Error fetching user podcasts: $e");
      }
      return [];
    }
  }
}
