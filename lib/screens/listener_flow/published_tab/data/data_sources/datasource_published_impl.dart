import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:liste/screens/listener_flow/published_tab/data/data_sources/datasorce_published.dart';
import 'package:liste/screens/listener_flow/user_home_tab/data/models/popular_content_model.dart';

class DataSourcePublishImpl extends DataSourcePublished {
  final FirebaseFirestore firebaseFirestore;

  DataSourcePublishImpl({required this.firebaseFirestore});

  @override
  Future<List<PodcastSeriesModel>> getAllPublished() async {
    try {
      final snapshot = await firebaseFirestore
          .collection("podcasts")
          .get();

      final List<PodcastSeriesModel> seriesList = [];

      for (var doc in snapshot.docs) {
        final data = doc.data();
        
        // Structure 1: User doc contains podcast metadata and potentially a 'podcasts' array of episodes
        if (data.containsKey('podcasts') || data.containsKey('podcastName')) {
          final Map<String, dynamic> seriesData = Map<String, dynamic>.from(data);
          if (!seriesData.containsKey('uuid')) {
            seriesData['uuid'] = doc.id;
          }
          
          if (seriesData['podcasts'] is List) {
            for (var p in seriesData['podcasts']) {
              if (p is Map) {
                if (p['userId'] == null) p['userId'] = doc.id;
                p['source'] = "Published";
              }
            }
          }
          seriesList.add(PodcastSeriesModel.fromJson(seriesData));
        }

        // Structure 2: User doc has a subcollection 'episodes_published'
        final episodesPublishedSnapshot = await doc.reference
            .collection("episodes_published")
            .get();

        if (episodesPublishedSnapshot.docs.isNotEmpty) {
           final episodes = episodesPublishedSnapshot.docs.map((eDoc) {
             final eData = Map<String, dynamic>.from(eDoc.data());
             if (!eData.containsKey('uuid')) eData['uuid'] = eDoc.id;
             if (!eData.containsKey('userId')) eData['userId'] = doc.id;
             eData['source'] = "Published"; 
             return EpisodeModel.fromJson(eData);
           }).toList();

           final existingIndex = seriesList.indexWhere((s) => s.uuid == doc.id);
           if (existingIndex != -1) {
             final existingUuids = seriesList[existingIndex].episodes.map((e) => e.uuid).toSet();
             for (var ep in episodes) {
               if (!existingUuids.contains(ep.uuid)) {
                 seriesList[existingIndex].episodes.add(ep);
               }
             }
           } else {
             seriesList.add(PodcastSeriesModel(
               uuid: doc.id,
               name: data['podcastName'] ?? data['name'] ?? "Unknown Podcast",
               description: data['podcastDesc'] ?? data['description'] ?? "",
               popularityRank: "0",
               imageUrl: data['podcastImage'] ?? data['imageUrl'] ?? "",
               episodes: episodes,
               genres: data['podcastCategory'] != null ? [data['podcastCategory']] : [],
             ));
           }
        }
      }

      return seriesList;
    } catch (e) {
      if (kDebugMode) {
        print('Error fetching published podcasts: $e');
      }
      rethrow;
    }
  }

  @override
  Future<void> makeStatics(
    String userId,
    String uuid,
    String field, {
    double? rating,
    String? comment,
    String? username,
    String? userID,
  }) async {
    try {
      final currentUserId = userID ?? FirebaseAuth.instance.currentUser?.uid;
      if (currentUserId == null) return;

      // Interaction tracking to prevent double counting for viewers and completions
      final bool isOneTime = field == "viewers" || field == "completions";
      final interactionDoc = firebaseFirestore
          .collection("episode_interactions")
          .doc(uuid)
          .collection(field)
          .doc(currentUserId);

      if (isOneTime) {
        final interactionSnapshot = await interactionDoc.get();
        if (interactionSnapshot.exists) {
          if (kDebugMode) print("User $currentUserId already performed $field for $uuid.");
          return;
        }
      }

      String talkerId = userId;
      if (talkerId.isEmpty) {
        // Fallback: search for talkerId if not provided
        final ownerQuery = await firebaseFirestore
            .collectionGroup("episodes_published")
            .where("uuid", isEqualTo: uuid)
            .limit(1)
            .get();
        
        if (ownerQuery.docs.isNotEmpty) {
           talkerId = ownerQuery.docs.first.reference.parent.parent!.id;
        } else {
           // Search in main docs 'podcasts' arrays
           final allPodcasts = await firebaseFirestore.collection("podcasts").get();
           for (var doc in allPodcasts.docs) {
             final data = doc.data();
             final list = data['podcasts'];
             if (list is List && list.any((p) => p is Map && p['uuid'] == uuid)) {
               talkerId = doc.id;
               break;
             }
           }
        }
      }

      if (talkerId.isEmpty) {
        if (kDebugMode) print("Could not determine talkerId for episode $uuid");
        return;
      }

      await firebaseFirestore.runTransaction((transaction) async {
        final docRef = firebaseFirestore.collection("podcasts").doc(talkerId);
        
        // Transactional reads
        DocumentSnapshot? interactionSnapInTx;
        if (isOneTime) {
           interactionSnapInTx = await transaction.get(interactionDoc);
        }
        
        final talkerSnap = await transaction.get(docRef);
        
        if (isOneTime && interactionSnapInTx != null && interactionSnapInTx.exists) {
           return;
        }

        bool updated = false;

        // 1. Try updating the 'podcasts' array in the main doc
        if (talkerSnap.exists) {
          final data = talkerSnap.data() as Map<String, dynamic>? ?? {};
          final podcastsRaw = data['podcasts'];

          if (podcastsRaw is List) {
            final List<Map<String, dynamic>> podcasts = podcastsRaw
                .map((p) => Map<String, dynamic>.from(p as Map))
                .toList();

            final index = podcasts.indexWhere((p) => p['uuid']?.toString() == uuid);
            if (index != -1) {
              final podcast = Map<String, dynamic>.from(podcasts[index]);
              _updateStatsMap(podcast, field, currentUserId, username, rating, comment);
              podcasts[index] = podcast;
              transaction.update(docRef, {'podcasts': podcasts});
              updated = true;
            }
          }
        }

        // 2. Try subcollection 'episodes_published'
        if (!updated) {
          final subColRef = docRef.collection("episodes_published");
          
          final epDocRefById = subColRef.doc(uuid);
          final epSnapById = await transaction.get(epDocRefById);
          
          if (epSnapById.exists) {
            final epData = Map<String, dynamic>.from(epSnapById.data()!);
            _updateStatsMap(epData, field, currentUserId, username, rating, comment);
            transaction.update(epDocRefById, epData);
            updated = true;
          } else {
            // Search by uuid field field if docId is not uuid
            final searchResult = await subColRef.where("uuid", isEqualTo: uuid).limit(1).get();
            if (searchResult.docs.isNotEmpty) {
              final targetRef = searchResult.docs.first.reference;
              final finalEpSnap = await transaction.get(targetRef);
              if (finalEpSnap.exists) {
                final epData = Map<String, dynamic>.from(finalEpSnap.data()!);
                _updateStatsMap(epData, field, currentUserId, username, rating, comment);
                transaction.update(targetRef, epData);
                updated = true;
              }
            }
          }
        }

        // 3. Record interaction
        if (updated && isOneTime) {
          transaction.set(interactionDoc, {
            'timestamp': FieldValue.serverTimestamp(),
            'userId': currentUserId,
            'talkerId': talkerId,
          });
        }
      });

      if (kDebugMode) {
        print('✅ Successfully updated $field for $uuid');
      }
    } catch (e) {
      if (kDebugMode) print('❌ Error updating statistics for $uuid: $e');
      rethrow;
    }
  }

  void _updateStatsMap(
    Map<String, dynamic> data,
    String field,
    String currentUserId,
    String? username,
    double? rating,
    String? comment,
  ) {
    if (field == "viewers") {
      data['viewers'] = (data['viewers'] ?? 0) + 1;
    } else if (field == "completions") {
      data['completions'] = (data['completions'] ?? 0) + 1;
    } else if (field == "reviews") {
      List<dynamic> reviews = List<dynamic>.from(data['reviews'] ?? []);
      final existingIndex = reviews.indexWhere((r) => r['userId'] == currentUserId);

      final reviewData = {
        'userId': currentUserId,
        'username': username ?? 'Anonymous',
        'rating': rating ?? 0.0,
        'comment': comment ?? '',
        'createdAt': DateTime.now().toUtc().toIso8601String(),
      };

      if (existingIndex != -1) {
        reviews[existingIndex] = reviewData;
      } else {
        reviews.add(reviewData);
        data['reviews_count'] = (data['reviews_count'] ?? 0) + 1;
      }
      data['reviews'] = reviews;
    } else {
      data[field] = (data[field] ?? 0) + 1;
    }
  }
}
