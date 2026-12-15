import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:liste/core/helpers/save_image_cloudinary.dart';
import 'package:liste/core/moderation/moderation_constants.dart';
import 'package:liste/core/utils/enums.dart';
import 'package:liste/screens/talker_flow/home_tab/data/data_sources/data_source_home_talker.dart';
import 'package:liste/screens/talker_flow/home_tab/data/models/podcast_episode_publish.dart';
import 'package:liste/screens/talker_flow/home_tab/data/models/podcast_model.dart';

class DataSourceTalkerImpl extends DataSourceHomeTalker {
  final FirebaseFirestore firebaseFirestore;
  final FirebaseAuth firebaseAuth;

  DataSourceTalkerImpl({
    required this.firebaseFirestore,
    required this.firebaseAuth,
  });

  @override
  Future<List<PodcastEpisodePublishModel>> publishEpisode(
    PodcastEpisodePublishModel podcastData,
  ) async {
    try {
      final userId = firebaseAuth.currentUser?.uid;
      if (userId == null) throw Exception("User not logged in");

      String imageUrl = podcastData.imageUrl;
      if (imageUrl.isNotEmpty && !imageUrl.startsWith('http')) {
        imageUrl = await CloudinaryService.uploadImage(imageUrl);
      }

      String mediaUrl = podcastData.mediaUrl;
      if (mediaUrl.isNotEmpty && !mediaUrl.startsWith('http')) {
        // Upload local files with a preset that matches the selected content type.
        if (podcastData.contentType == ContentType.video) {
          mediaUrl = await CloudinaryService.uploadVideo(mediaUrl);
        } else {
          mediaUrl = await CloudinaryService.uploadAudio(mediaUrl);
        }
      }

      final updatedPodcastData = PodcastEpisodePublishModel(
        imageUrl: imageUrl,
        title: podcastData.title,
        desc: podcastData.desc,
        mediaUrl: mediaUrl,
        userId: userId,
        uuid: podcastData.uuid,
        category: podcastData.category,
        contentType: podcastData.contentType,
        reviewMdoel: podcastData.reviewMdoel,
        isFromRss: podcastData.isFromRss,
        stats: podcastData.stats,
        interactions: podcastData.interactions,
        notificationsDisabled: podcastData.notificationsDisabled,
        categoryName: podcastData.categoryName,
        visibility: podcastData.visibility,
        scheduledAtMs: podcastData.scheduledAtMs,
        earlyAccessUntilMs: podcastData.earlyAccessUntilMs,
        priorityReview: podcastData.priorityReview,
      );

      await firebaseFirestore
          .collection("podcasts")
          .doc(userId)
          .collection("episodes_published")
          .doc(updatedPodcastData.uuid)
          .set({
            ...updatedPodcastData.toFirestoreDocument(),
            'moderationStatus': ModerationConstants.moderationPublished,
          }, SetOptions(merge: true));

      if (updatedPodcastData.contentType == ContentType.rss &&
          mediaUrl.trim().isNotEmpty) {
        final nowMs = DateTime.now().millisecondsSinceEpoch;
        await firebaseFirestore.collection('podcasts').doc(userId).set({
          'rssFeedUrl': mediaUrl.trim(),
          'rssNotifyWatermarkMs': nowMs,
          'moderationStatus': ModerationConstants.moderationPublished,
        }, SetOptions(merge: true));
        await firebaseFirestore.collection('rss_feeds').doc(userId).set({
          'publisherUserId': userId,
          'feedUrl': mediaUrl.trim(),
          'watermarkMs': nowMs,
          'updatedAt': FieldValue.serverTimestamp(),
        }, SetOptions(merge: true));
      }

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

      final episodes = <PodcastEpisodePublishModel>[];
      for (final doc in querySnapshot.docs) {
        try {
          final data = Map<String, dynamic>.from(doc.data());
          data['uuid'] = (data['uuid'] ?? doc.id).toString();
          episodes.add(PodcastEpisodePublishModel.fromJson(data));
        } catch (_) {}
      }
      return episodes;
    } catch (e) {
      if (kDebugMode) {
        print("Error publishing episode: $e");
      }
      rethrow;
    }
  }

  @override
  Future<void> createPodcast(PodcastModel podcastData) async {
    final userId = firebaseAuth.currentUser?.uid;
    if (userId == null) throw Exception("User not logged in");

    String? imagePath = podcastData.podcastImage;
    if (imagePath != null &&
        imagePath.isNotEmpty &&
        !imagePath.startsWith('http')) {
      imagePath = await CloudinaryService.uploadImage(imagePath);
    }

    await firebaseFirestore.collection("podcasts").doc(userId).set({
      ...PodcastModel(
        podcastImage: imagePath,
        podcastName: podcastData.podcastName,
        podcastDesc: podcastData.podcastDesc,
        podcastCategory: podcastData.podcastCategory,
        podcastId: userId,
      ).toJson(),
      'moderationStatus': ModerationConstants.moderationPublished,
    });
  }

  @override
  Future<void> updatePodcast(PodcastModel podcastData) async {
    final userId = firebaseAuth.currentUser?.uid;
    if (userId == null) throw Exception("User not logged in");

    String? imagePath = podcastData.podcastImage;
    if (imagePath != null &&
        imagePath.isNotEmpty &&
        !imagePath.startsWith('http')) {
      imagePath = await CloudinaryService.uploadImage(imagePath);
    }

    await firebaseFirestore
        .collection("podcasts")
        .doc(userId)
        .update(
          PodcastModel(
            podcastImage: imagePath,
            podcastName: podcastData.podcastName,
            podcastDesc: podcastData.podcastDesc,
            podcastCategory: podcastData.podcastCategory,
            podcastId: userId,
          ).toJson(),
        );
  }

  @override
  Future<PodcastModel?> getPodcast() async {
    final userId = firebaseAuth.currentUser?.uid;
    if (userId == null) return null;

    final result = await firebaseFirestore
        .collection("podcasts")
        .doc(userId)
        .get();

    if (result.exists && result.data() != null) {
      final data = result.data()!;
      // Backfill so discovery fallback `== published` can see legacy channels.
      final status = (data['moderationStatus'] ?? '').toString().trim();
      if (status.isEmpty) {
        try {
          await result.reference.set({
            'moderationStatus': ModerationConstants.moderationPublished,
          }, SetOptions(merge: true));
        } catch (_) {}
      }
      return PodcastModel.fromJson(data);
    } else {
      return null;
    }
  }

  @override
  Future<void> deletePodcast() async {
    final userId = firebaseAuth.currentUser?.uid;
    if (userId == null) throw Exception("User not logged in");

    final podcastRef = firebaseFirestore.collection("podcasts").doc(userId);
    final episodesRef = podcastRef.collection("episodes_published");

    final episodes = await episodesRef.get();
    for (final episodeDoc in episodes.docs) {
      await _deleteCollectionInBatches(
        episodeDoc.reference.collection("interactions"),
      );
      await _deleteCollectionInBatches(
        episodeDoc.reference.collection("reviews"),
      );
      await _deleteCollectionInBatches(
        episodeDoc.reference.collection("statistics"),
      );
      await _deleteCollectionInBatches(
        episodeDoc.reference.collection("ratings"),
      );
      await episodeDoc.reference.delete();
    }

    await _deleteCollectionInBatches(podcastRef.collection("ratings"));
    await _deleteCollectionInBatches(
      podcastRef.collection("rss_notified_episodes"),
    );

    await podcastRef.delete();
  }

  Future<void> _deleteCollectionInBatches(
    CollectionReference<Map<String, dynamic>> collectionRef, {
    int batchSize = 200,
  }) async {
    while (true) {
      final snapshot = await collectionRef.limit(batchSize).get();
      if (snapshot.docs.isEmpty) break;

      final batch = firebaseFirestore.batch();
      for (final doc in snapshot.docs) {
        batch.delete(doc.reference);
      }
      await batch.commit();
    }
  }
}
