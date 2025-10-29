import 'dart:convert';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:dio/dio.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:liste/core/utils/api_consts.dart';
import 'package:liste/core/utils/app_texts.dart';
import 'package:liste/screens/listener_flow/user_fav_tab/data/models/fav_model.dart';
import 'package:liste/screens/listener_flow/user_home_tab/data/datasourse/remote/home_datasource.dart';
import 'package:liste/screens/listener_flow/user_home_tab/domain/entity/last_listen.dart';
import 'package:liste/screens/listener_flow/user_home_tab/domain/entity/user_catgeories.dart';
import '../../../../../../core/utils/enums.dart';
import '../../models/popular_content_model.dart';
import '../../models/search_responce.dart';

class HomeDataSourceImpl extends HomeDataSource {
  final FirebaseAuth auth;
  final FirebaseFirestore firestore;
  final Dio dio;

  HomeDataSourceImpl(this.dio, {required this.auth, required this.firestore});

  @override
  Future<UserCategoriesEntity> getUserProfileCategories(String uid) async {
    final doc = await firestore.collection("users").doc(uid).get();
    if (!doc.exists) throw Exception("User not found");

    final categories = List<String>.from(doc.get('categories') ?? []);
    return UserCategoriesEntity(categories: categories);
  }

  Future<Map<String, dynamic>> _postGraphQL(
    String query,
    Map<String, dynamic> variables,
  ) async {
    int attempts = 0;
    final maxAttempts = ApiConsts.keys.length;

    while (attempts < maxAttempts) {
      final response = await dio.post(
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
      );

      if (response.statusCode == 200 && response.data["data"] != null) {
        return response.data["data"];
      } else if (response.data.toString().contains("API_RATE_LIMIT_EXCEEDED")) {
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
  Future<PopularContentModel> getPodcastByCategory(
    List<Genre> categories,
    String lang, {
    int page = 1,
    int limitPerPage = 10,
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
      "limitPerPage": limitPerPage,
    };

    final data = await _postGraphQL(query, variables);
    return PopularContentModel.fromJson(data["getPopularContent"]);
  }

  @override
  Future<List<SearchEpisode>> searchPodcasts(
    String keyword,
    String lang,
  ) async {
    if (keyword.isEmpty) throw Exception("Keyword cannot be empty");

    const String searchQuery = """
query SearchPodcastEpisodes(\$keyword: String!) {
  search(
    term: \$keyword,
    filterForTypes: [PODCASTEPISODE]
  ) {
    searchId
    podcastEpisodes {
      uuid
      name
      description
      audioUrl
      imageUrl
      podcastSeries {
        uuid
        name
        description
        imageUrl
      }
    }
  }
}
""";

    final searchVariables = {"keyword": keyword};
    final data = await _postGraphQL(searchQuery, searchVariables);

    final episodesRaw =
        data["search"]?["podcastEpisodes"] as List<dynamic>? ?? [];
    final searchEpisodes = episodesRaw
        .map((e) => SearchEpisode.fromJson(e as Map<String, dynamic>))
        .toList();

    // Fetch full episodes for each series in parallel
    await Future.wait(
      searchEpisodes.map((episode) async {
        await Future.wait(
          episode.podcastSeries.map((series) async {
            const String seriesQuery = """
query GetSeriesEpisodes(\$seriesUuid: ID!) {
  getPodcastSeries(uuid: \$seriesUuid) {
    uuid
    name
    description
    imageUrl
    episodes {
      uuid
      name
      description
      audioUrl
      imageUrl
    }
  }
}
""";

            final seriesVariables = {"seriesUuid": series.uuid};
            final seriesData = await _postGraphQL(seriesQuery, seriesVariables);

            final episodesList =
                seriesData["getPodcastSeries"]?["episodes"] as List<dynamic>?;

            if (episodesList != null) {
              series.episodes = episodesList
                  .map((e) => EpisodeModel.fromJson(e))
                  .toList();
            }
          }),
        );
      }),
    );

    return searchEpisodes;
  }

  // @override
  // Future<String> addToFavs(String uuid) async {
  //   final userId = FirebaseAuth.instance.currentUser!.uid;
  //   final favDocRef = firestore.collection("favs").doc(userId);
  //
  //   final docSnapshot = await favDocRef.get();
  //
  //   if (docSnapshot.exists) {
  //     final data = docSnapshot.data() ?? {};
  //     final favs = List<String>.from(data["favs_uuid"] ?? []);
  //
  //     if (favs.contains(uuid)) {
  //       await favDocRef.update({
  //         "favs_uuid": FieldValue.arrayRemove([uuid]),
  //       });
  //       return AppTexts.removeFromFav;
  //     } else {
  //       await favDocRef.update({
  //         "favs_uuid": FieldValue.arrayUnion([uuid]),
  //       });
  //     }
  //     return AppTexts.addToFav;
  //   } else {
  //     await favDocRef.set({
  //       "favs_uuid": [uuid],
  //     });
  //     return AppTexts.addToFav;
  //   }
  // }
  //
  // Future<bool> isFav(String uuid) async {
  //   final userId = FirebaseAuth.instance.currentUser!.uid;
  //   final favDocRef = firestore.collection("favs").doc(userId);
  //
  //   final docSnapshot = await favDocRef.get();
  //
  //   if (docSnapshot.exists) {
  //     final data = docSnapshot.data() ?? {};
  //     final favs = List<String>.from(data["favs_uuid"] ?? []);
  //     return favs.contains(uuid);
  //   }
  //
  //   return false;
  // }
  //
  // @override
  // Future<List<FavModel>> getFavs() async {
  //   try {
  //     final String userId = auth.currentUser!.uid;
  //
  //     final DocumentSnapshot<Map<String, dynamic>> snapshot = await firestore
  //         .collection('favs')
  //         .doc(userId)
  //         .get();
  //
  //     if (snapshot.exists) {
  //       List<dynamic> favList = snapshot.data()?['favs_uuid'] ?? [];
  //       List<String> favUuids = favList.map((item) => item.toString()).toList();
  //
  //       if (favUuids.isEmpty) {
  //         return [];
  //       }
  //
  //       final query = '''
  //     query GetMultipleEpisodes(\$uuids: [ID!]!) {
  //       getMultiplePodcastEpisodes(uuids: \$uuids) {
  //         uuid
  //         audioUrl
  //         imageUrl
  //         podcastSeries {
  //           uuid
  //           episodes {
  //             uuid
  //             audioUrl
  //             imageUrl
  //             subtitle
  //           }
  //         }
  //       }
  //     }
  //     ''';
  //
  //       final variables = {"uuids": favUuids};
  //       final data = await _postGraphQL(query, variables);
  //
  //       final episodesRaw =
  //           data["getMultiplePodcastEpisodes"] as List<dynamic>? ?? [];
  //       return episodesRaw.map((e) => FavModel.fromJson(e)).toList();
  //     } else {
  //       return [];
  //     }
  //   } catch (e) {
  //     print('Error fetching favorites: $e');
  //     return [];
  //   }
  // }
}
