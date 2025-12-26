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
  \$page: Int,
  \$limitPerPage: Int
) {
  getPopularContent(
    filterByLanguage: \$lang,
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
      genres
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
      // "genres": serverGenres,
      "page": page,
      "limitPerPage": limitPerPage,
    };

    final data = await _postGraphQL(query, variables);
    return PopularContentModel.fromJson(data["getPopularContent"]);
  }

  @override
  Future<List<PodcastSeriesModel>> searchPodcasts(
      String keyword,
      String lang, {
        int page = 1,
        int limitPerPage = 20,
      }) async {
    if (keyword.isEmpty) throw Exception("Keyword cannot be empty");

    const String searchQuery = """
query SearchPodcastEpisodes(\$keyword: String!) {
  search(term: \$keyword, filterForTypes: [PODCASTSERIES]) {
    searchId
    podcastSeries {
      uuid
      name
      description
      imageUrl
      genres
      episodes {
        uuid
        name
        description
        audioUrl
        imageUrl
      }
    }
  }
}
""";

    final searchVariables = {"keyword": keyword};
    final data = await _postGraphQL(searchQuery, searchVariables);

    final seriesRaw = data["search"]?["podcastSeries"] as List<dynamic>? ?? [];
    final seriesList = seriesRaw.map((e) => PodcastSeriesModel.fromJson(e)).toList();

    final startIndex = (page - 1) * limitPerPage;
    final endIndex = (startIndex + limitPerPage).clamp(0, seriesList.length);

    if (startIndex >= seriesList.length) return [];

    return seriesList.sublist(startIndex, endIndex);
  }

}
