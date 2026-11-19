import 'dart:async';
import 'dart:convert';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:dio/dio.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:liste/core/helpers/save_image_cloudinary.dart';
import 'package:liste/screens/auth/data/models/user_model.dart';
import 'package:liste/screens/listener_flow/challenges/data/challenges_store.dart';
import 'package:liste/screens/listener_flow/user_home_tab/data/listening_leaderboard_store.dart';
import 'package:liste/screens/listener_flow/user_home_tab/data/models/popular_content_model.dart';
import 'package:liste/screens/listener_flow/user_profile_tab/data/datasourse/remote_profile_datasourse.dart';
import 'package:liste/screens/listener_flow/user_profile_tab/data/models/user_plan.dart';
import '../../../../../core/utils/api_consts.dart';
import '../../../../../core/utils/enums.dart';
import '../../../user_home_tab/data/models/user_progress_model.dart';

class RemoteProfileDataSourceImpl extends RemoteProfileDataSourse {
  final FirebaseFirestore firebaseFirestore;
  final Dio dio;

  RemoteProfileDataSourceImpl({
    required this.firebaseFirestore,
    required this.dio,
  });

  Future<Map<String, dynamic>?> _postGraphQL(
    String query,
    Map<String, dynamic> variables,
  ) async {
    int attempts = 0;
    final maxAttempts = ApiConsts.keys.length;

    while (attempts < maxAttempts) {
      try {
        final response = await dio.post(
          ApiConsts.graphQlUrl,
          data: jsonEncode({"query": query, "variables": variables}),
          options: Options(
            headers: {
              "Content-Type": "application/json",
              "X-USER-ID": ApiConsts.current['userId']!,
              "X-API-KEY": ApiConsts.current['apiKey']!,
            },
            validateStatus: (_) => true,
          ),
        );

        if (response.statusCode == 200 && response.data["data"] != null) {
          return response.data["data"];
        } else if (response.data.toString().contains(
          "API_RATE_LIMIT_EXCEEDED",
        )) {
          ApiConsts.nextKey();
          attempts++;
          continue;
        } else {
          if (kDebugMode) {
            print("GraphQL Error: ${response.statusCode} → ${response.data}");
          }
          return null;
        }
      } catch (e) {
        if (e.toString().contains("API_RATE_LIMIT_EXCEEDED")) {
          ApiConsts.nextKey();
          attempts++;
          continue;
        }
        if (kDebugMode) print("❌ Dio Exception: $e");
        return null;
      }
    }

    throw Exception("All API keys exceeded their rate limits.");
  }

  @override
  Future<List<EpisodeModel>> getPodcastEpisodes(String uuid) async {
    final query = '''
    query GetPodcastEpisode(\$uuid: ID!) {
      getPodcastEpisode(uuid: \$uuid) {
        uuid
        name
        subtitle
        description
        audioUrl
        imageUrl
        podcastSeries {
          uuid
          episodes(limitPerPage: 25, sortOrder: OLDEST) {
            uuid
            name
            subtitle
            description
            audioUrl
            imageUrl
            datePublished
          }
        }
      }
    }
  ''';

    final variables = {
      'uuid': uuid,
    };

    final data = await _postGraphQL(query, variables);

    if (data == null || data['getPodcastEpisode'] == null) {
      if (kDebugMode) print("Taddy API: No episode found for UUID: $uuid");
      return [];
    }

    final episodeData = Map<String, dynamic>.from(data['getPodcastEpisode']);
    final List<EpisodeModel> episodes = [];

    if (episodeData['podcastSeries'] != null) {
      episodeData['userId'] = episodeData['podcastSeries']['uuid'];
    }

    episodes.add(EpisodeModel.fromJson(episodeData));

    if (episodeData['podcastSeries'] != null &&
        episodeData['podcastSeries']['episodes'] != null) {
      final relatedEpisodesJson =
          episodeData['podcastSeries']['episodes'] as List<dynamic>;
      for (var e in relatedEpisodesJson) {
        final epMap = Map<String, dynamic>.from(e);
        // Ensure userId is present in related episodes too
        epMap['userId'] = episodeData['podcastSeries']['uuid'];

        final ep = EpisodeModel.fromJson(epMap);
        if (ep.uuid != uuid) {
          episodes.add(ep);
        }
      }
    }

    return episodes;
  }

  @override
  Future<UserModel> getAllUserProfile(String uid) async {
    try {
      final response = await firebaseFirestore
          .collection("users")
          .doc(uid)
          .get();

      if (response.exists && response.data() != null) {
        final data = response.data() as Map<String, dynamic>;
        return UserModel(
          id: data['uid'] ?? '',
          username: data['username'] ?? '',
          email: data['email'] ?? '',
          image: data['image'] ?? '',
          type: data['type'] ?? '',
          listeningCategories: List<String>.from(data['categories'] ?? []),
          coachId: (data['coachId'] ?? '').toString(),
        );
      } else {
        return UserModel(
          id: '',
          username: '',
          email: '',
          image: '',
          type: '',
          listeningCategories: [],
        );
      }
    } catch (e) {
      if (kDebugMode) print("Error fetching user profile: $e");
      rethrow;
    }
  }

  @override
  Future<List<EpisodeModel>?> getUserPlan(String uid) async {
    try {
      final snapshot = await firebaseFirestore
          .collection("users_plans")
          .doc(uid)
          .collection("episodes")
          .get();

      if (snapshot.docs.isEmpty) {
        return [];
      }

      return snapshot.docs
          .map((doc) => EpisodeModel.fromJson(doc.data()))
          .toList();
    } catch (e) {
      if (kDebugMode) {
        print("Error fetching user plan: $e");
      }
      rethrow;
    }
  }

  @override
  Future<String> saveUserPlan(EpisodeModel episode, String uid) async {
    try {
      await firebaseFirestore
          .collection("users_plans")
          .doc(uid)
          .collection("episodes")
          .doc(episode.uuid)
          .set(episode.toJson());

      if (kDebugMode) {
        print("✅ User plan saved successfully!");
      }

      return "User plan saved successfully!";
    } catch (e) {
      if (kDebugMode) {
        print("❌ Error saving user plan: $e");
      }
      return "Error saving user plan: $e";
    }
  }

  @override
  Future<String> deleteUserPlan(String episodeUuid, String uid) async {
    try {
      await firebaseFirestore
          .collection("users_plans")
          .doc(uid)
          .collection("episodes")
          .doc(episodeUuid)
          .delete();

      if (kDebugMode) {
        print("🗑 Episode removed from user plan!");
      }

      return "Episode removed from user plan!";
    } catch (e) {
      if (kDebugMode) {
        print("❌ Error deleting episode: $e");
      }
      return "Error deleting episode: $e";
    }
  }

  @override
  Future<List<UserProgressModel>> getUserProgresses() async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return [];
    final doc = await firebaseFirestore.collection("progresses").doc(uid).get();

    if (doc.exists) {
      final data = doc.data();
      if (data == null) return [];

      final progresses = (data["progresses"] as List<dynamic>?) ?? [];
      return progresses.map((e) => UserProgressModel.fromMap(e)).toList();
    } else {
      return [];
    }
  }

  @override
  Future<void> saveUserProgresses(UserProgressModel userProgress) async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return;
    final docRef = firebaseFirestore.collection("progresses").doc(uid);

    final snapshot = await docRef.get();

    if (snapshot.exists) {
      final data = snapshot.data();
      final List<dynamic> progresses = data?["progresses"] ?? [];

      final index = progresses.indexWhere(
        (p) => p["uuid"] == userProgress.uuid,
      );

      if (index != -1) {
        progresses[index] = userProgress.toMap();
      } else {
        progresses.add(userProgress.toMap());
      }
      await docRef.update({"progresses": progresses});
    } else {
      await docRef.set({
        "progresses": [userProgress.toMap()],
      });
    }
  }

  @override
  Future<List<UserProgressModel>> getUserCompleted() async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return [];
    final result = await firebaseFirestore
        .collection("completed")
        .doc(uid)
        .get();
    if (result.exists) {
      final data = result.data();
      if (data == null) return [];

      final completed = (data["completedList"] as List<dynamic>?) ?? [];
      return completed.map((e) => UserProgressModel.fromMap(e)).toList();
    } else {
      return [];
    }
  }

  @override
  Future<void> saveUserCompleted(UserProgressModel userProgress) async {
    final userId = FirebaseAuth.instance.currentUser?.uid;
    if (userId == null) return;
    final docRef = firebaseFirestore.collection("completed").doc(userId);

    final docSnapshot = await docRef.get();

    if (docSnapshot.exists) {
      final data = docSnapshot.data();
      final completedList = List<Map<String, dynamic>>.from(
        data?['completedList'] ?? [],
      );

      final alreadyExists = completedList.any(
        (item) => item['uuid'] == userProgress.uuid,
      );

      if (!alreadyExists) {
        completedList.add(userProgress.toMap());
        await docRef.set({
          'completedList': completedList,
        }, SetOptions(merge: true));
        unawaited(
          ListeningLeaderboardStore().recordCompletion(
            userId,
            userProgress.uuid,
          ),
        );
      } else {
        final index = completedList.indexWhere(
          (item) => item['uuid'] == userProgress.uuid,
        );
        if (index != -1) {
          completedList[index]['progress'] = userProgress.progress;
        }
        await docRef.set({
          'completedList': completedList,
        }, SetOptions(merge: true));
      }
      unawaited(
        ChallengesStore().recordCompletion(userId, userProgress.uuid),
      );
    } else {
      await docRef.set({
        'completedList': [userProgress.toMap()],
      });
      unawaited(
        ChallengesStore().recordCompletion(userId, userProgress.uuid),
      );
      unawaited(
        ListeningLeaderboardStore().recordCompletion(
          userId,
          userProgress.uuid,
        ),
      );
    }
  }

  @override
  Future<UserPlan> editUserPlan(UserPlan userPlan, String uid) async {
    await firebaseFirestore
        .collection('users_plans')
        .doc(uid)
        .update(userPlan.toJson());

    final updatedDoc = await firebaseFirestore
        .collection('users_plans')
        .doc(uid)
        .get();

    final raw = updatedDoc.data();
    if (raw == null) return userPlan;
    return UserPlan.fromJson(raw);
  }

  @override
  Future<UserModel> editUserProfile(
    String username,
    String uid,
    String? image,
  ) async {
    String? imagePath;

    if (image != null && image.isNotEmpty) {
      imagePath = await CloudinaryService.uploadImage(image);
    }

    final Map<String, dynamic> updateData = {"username": username};
    if (imagePath != null && imagePath.isNotEmpty) {
      updateData["image"] = imagePath;
    }

    await firebaseFirestore.collection('users').doc(uid).update(updateData);

    final updatedDoc = await firebaseFirestore
        .collection('users')
        .doc(uid)
        .get();
    final data = updatedDoc.data();
    if (data == null) {
      final fb = FirebaseAuth.instance.currentUser;
      return UserModel(
        id: uid,
        username: username,
        email: fb?.email ?? '',
        image: imagePath ?? '',
        type: UserType.listener.name,
        listeningCategories: const [],
      );
    }
    return UserModel.fromJson(data);
  }

  @override
  Future<UserModel> updateFavouriteCategories(
    String uid,
    List<String> categories,
  ) async {
    if (categories.isEmpty) {
      throw Exception("Select at least one category");
    }
    if (categories.length > 5) {
      throw Exception("Maximum 5 categories allowed");
    }

    await firebaseFirestore.collection('users').doc(uid).update({
      'categories': categories,
    });

    return getAllUserProfile(uid);
  }

  @override
  Future<void> editPassword(String oldPassword, String newPassword) async {
    final user = FirebaseAuth.instance.currentUser;

    if (user == null) {
      throw Exception("No logged-in user found");
    }

    final email = user.email;
    if (email == null || email.isEmpty) {
      throw Exception("User email is invalid");
    }

    try {
      final credential = EmailAuthProvider.credential(
        email: email,
        password: oldPassword,
      );

      await user.reauthenticateWithCredential(credential);

      await user.updatePassword(newPassword);
    } on FirebaseAuthException catch (e) {
      if (e.code == 'wrong-password') {
        throw Exception("Old password is incorrect");
      } else if (e.code == 'requires-recent-login') {
        throw Exception("Please re-login to update your password");
      } else {
        throw Exception(e.message ?? "Failed to update password");
      }
    }
  }

  @override
  Future<PopularContentModel> getLastestPodcastsByCategory(
    List<Genre> categories,
    String lang, {
    int page = 1,
    int limit = 10,
  }) async {
    if (categories.isEmpty) throw Exception("Categories cannot be empty");

    final serverGenres = categories.map((g) => g.name).toList();

    const String query = """
query GetPopularContent(
  \$lang: Language!,
  \$genres: [Genre!]!,
  \$page: Int,
  \$limitPerPage: Int
) {
  getPopularContent(
    filterByLanguage: \$lang,
    filterByGenres: \$genres,
    page: \$page,
    limitPerPage: \$limitPerPage
  ) {
    popularityRankId
    podcastSeries {
      uuid
      name
      description
      popularityRank
      imageUrl
      episodes {
        uuid
        subtitle
        description
        audioUrl
        imageUrl
      }
    }
  }
}
""";

    final variables = {
      "lang": lang.toUpperCase(),
      "genres": serverGenres,
      "page": page,
      "limitPerPage": limit,
    };

    final data = await _postGraphQL(query, variables);
    final popularContent = data?["getPopularContent"];

    if (popularContent == null) {
      return PopularContentModel(popularityRankId: "", podcastSeries: []);
    }

    return PopularContentModel.fromJson(popularContent);
  }

  @override
  Future<void> clearUserProgresses() async {
    await firebaseFirestore
        .collection("progresses")
        .doc(FirebaseAuth.instance.currentUser!.uid)
        .delete();
  }
}
