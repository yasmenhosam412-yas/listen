import 'dart:convert';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:dio/dio.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:liste/core/utils/api_consts.dart';
import 'package:liste/screens/listener_flow/user_fav_tab/data/datasourse/remote_datasourse_fav.dart';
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

  Future<Map<String, dynamic>> _postGraphQL(
    String query,
    Map<String, dynamic> variables,
  ) async {
    int attempts = 0;
    final maxAttempts = ApiConsts.keys.length;

    while (attempts < maxAttempts) {
      final response = await dio
          .post(
            "https://api.taddy.org/graphql",
            data: jsonEncode({"query": query, "variables": variables}),
            options: Options(
              headers: {
                "Content-Type": "application/json",
                "X-USER-ID": ApiConsts.current['userId']!,
                "X-API-KEY": ApiConsts.current['apiKey']!,
              },
              validateStatus: (_) => true,
            ),
          )
          .timeout(const Duration(seconds: 10)); // ✅ prevent endless hang

      if (kDebugMode) {
        print("🔹 GraphQL Response (${response.statusCode}): ${response.data}");
      }

      if (response.statusCode == 200) {
        final data = response.data["data"];
        if (data == null) {
          if (kDebugMode) {
            print("⚠️ GraphQL returned null 'data' field: ${response.data}");
          }
          throw Exception("GraphQL response contains null data.");
        }
        return data;
      } else if (response.data.toString().contains("API_RATE_LIMIT_EXCEEDED")) {
        if (kDebugMode) {
          print("⚠️ API rate limit exceeded. Switching to next key...");
        }
        ApiConsts.nextKey();
        attempts++;
        continue;
      } else {
        throw Exception(
          "Server error: ${response.statusCode} → ${response.data}",
        );
      }
    }

    throw Exception("All API keys exceeded their rate limits.");
  }

  @override
  Future<List<FavModel>> getUserFav() async {
    try {
      final String userId = auth.currentUser!.uid;

      final DocumentSnapshot<Map<String, dynamic>> snapshot = await firestore
          .collection('favs')
          .doc(userId)
          .get();

      if (snapshot.exists) {
        List<dynamic> favList = snapshot.data()?['favs_uuid'] ?? [];
        List<String> favUuids = favList.map((item) => item.toString()).toList();

        if (favUuids.isEmpty) {
          return [];
        }

        final query = '''
      query GetMultipleEpisodes(\$uuids: [ID!]!) {
        getMultiplePodcastEpisodes(uuids: \$uuids) {
          uuid
          audioUrl
          imageUrl
          subtitle
          description
          podcastSeries {
            uuid
            episodes {
              uuid
              audioUrl
              imageUrl
              subtitle
              description
            }
          }
        }
      }
      ''';

        final variables = {"uuids": favUuids};
        final data = await _postGraphQL(query, variables);

        final episodesRaw =
            data["getMultiplePodcastEpisodes"] as List<dynamic>? ?? [];
        return episodesRaw.map((e) => FavModel.fromJson(e)).toList();
      } else {
        return [];
      }
    } catch (e) {
      if (kDebugMode) {
        print('Error fetching favorites: $e');
      }
      return [];
    }
  }

  @override
  Future<void> toggleFav(String uuid) async {
    final uid = FirebaseAuth.instance.currentUser!.uid;
    final docRef = firestore.collection("favs").doc(uid);

    final doc = await docRef.get();

    if (doc.exists) {
      final favs = List<String>.from(doc.data()?['favs_uuid'] ?? []);
      if (favs.contains(uuid)) {
        favs.remove(uuid);
      } else {
        favs.add(uuid);
      }
      await docRef.update({'favs_uuid': favs});
    } else {
      await docRef.set({
        'favs_uuid': [uuid],
      });
    }
  }

}
