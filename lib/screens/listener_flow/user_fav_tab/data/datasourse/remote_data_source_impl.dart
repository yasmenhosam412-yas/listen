import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:dio/dio.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:liste/screens/listener_flow/user_fav_tab/data/datasourse/remote_datasourse_fav.dart';
import 'package:liste/screens/listener_flow/user_home_tab/data/models/popular_content_model.dart';
import '../models/fav_model.dart';

class RemoteDataSourceFavImpl extends RemoteDataSourceFav {
  final Dio dio;
  final FirebaseAuth auth;
  final FirebaseFirestore firestore;

  RemoteDataSourceFavImpl({
    required this.dio,
    required this.auth,
    required this.firestore,
  });

  @override
  Future<List<FavModel>> getUserFav() async {
    try {
      final uid = auth.currentUser!.uid;

      final doc = await firestore.collection('favs').doc(uid).get();

      if (!doc.exists) return [];

      final List<dynamic> favs = doc.data()?['favs'] ?? [];

      return favs.map((e) {
        if (e is Map<String, dynamic>) {
          return FavModel.fromJson(e);
        }
        return FavModel(
          uuid: e.toString(),
          audioUrl: '',
          imageUrl: '',
          subtitle: '',
          description: '',
          podcastSeries: [],
          source: '',
        );
      }).toList();
    } catch (e) {
      if (kDebugMode) {
        print("getUserFav error: $e");
      }
      return [];
    }
  }

  @override
  Future<void> toggleFav(
    EpisodeModel episode,
    List<EpisodeModel> series,
  ) async {
    final uid = auth.currentUser?.uid;
    final docRef = firestore.collection("favs").doc(uid);

    final doc = await docRef.get();

    final seriesId = (episode.userId ?? '').trim();
    final favData = {
      "uuid": episode.uuid,
      "audioUrl": episode.mediaUrl,
      "imageUrl": episode.imageUrl,
      "subtitle": episode.title,
      "description": episode.description,
      "seriesId": seriesId.isNotEmpty ? seriesId : episode.uuid,
      "userId": seriesId.isNotEmpty ? seriesId : null,
      "contentType": episode.contentType.name,
      "source": episode.source,
      if (episode.podcastName.trim().isNotEmpty)
        "podcastName": episode.podcastName.trim(),
      if (episode.categoryName.trim().isNotEmpty)
        "categoryName": episode.categoryName.trim(),
    };

    if (doc.exists) {
      final List<dynamic> favs = List<dynamic>.from(doc.data()?['favs'] ?? []);

      final index = favs.indexWhere(
        (item) => item is Map && item['uuid'] == episode.uuid,
      );

      if (index != -1) {
        favs.removeAt(index);
      } else {
        favs.add(favData);
      }

      await docRef.update({"favs": favs});
    } else {
      await docRef.set({
        "favs": [favData],
      });
    }
  }
}
