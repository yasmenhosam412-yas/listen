import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:liste/screens/talker_flow/home_tab/data/data_sources/data_source_home_talker.dart';
import 'package:liste/screens/talker_flow/home_tab/data/models/podcast_episode_publish.dart';
import 'package:liste/screens/talker_flow/home_tab/domain/entities/podcast_publish_entity.dart';

class DataSourceTalkerImpl extends DataSourceHomeTalker {
  final FirebaseFirestore firebaseFirestore;
  final FirebaseAuth firebaseAuth;

  DataSourceTalkerImpl({
    required this.firebaseFirestore,
    required this.firebaseAuth,
  });

  @override
  Future<List<PodcastEpisodePublishModel>> publishEpisode(PodcastEpisodePublishModel podcastData) async {
    try {
      final userId = firebaseAuth.currentUser?.uid;
      if (userId == null) throw Exception("User not logged in");

      final docRef = firebaseFirestore
          .collection("episodes_published")
          .doc(userId);
      final docSnapshot = await docRef.get();

      if (docSnapshot.exists) {
        await docRef.update({
          "podcasts": FieldValue.arrayUnion([podcastData.toJson()]),
        });
      } else {
        await docRef.set({
          "podcasts": [podcastData.toJson()],
        });
      }

      return [podcastData];
    } catch (e) {
      print("Error publishing episode: $e");
      return [];
    }
  }
}
