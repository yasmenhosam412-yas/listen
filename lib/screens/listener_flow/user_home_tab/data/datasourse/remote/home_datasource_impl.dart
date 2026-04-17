import 'dart:convert';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:dio/dio.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:liste/core/utils/api_consts.dart';
import 'package:liste/screens/listener_flow/user_home_tab/data/datasourse/remote/home_datasource.dart';
import 'package:liste/screens/listener_flow/user_home_tab/domain/entity/user_catgeories.dart';
import '../../../../../../core/utils/enums.dart';
import '../../models/popular_content_model.dart';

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
        return Map<String, dynamic>.from(response.data["data"]);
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
      episodes(limitPerPage: 25) {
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
      "page": page,
      "limitPerPage": limitPerPage,
    };

    final data = await _postGraphQL(query, variables);
    final popularContent = data["getPopularContent"];

    if (popularContent == null) {
      return PopularContentModel(popularityRankId: "", podcastSeries: []);
    }

    return PopularContentModel.fromJson(Map<String, dynamic>.from(popularContent));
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
query SearchPodcastEpisodes(\$keyword: String!, \$page: Int, \$limitPerPage: Int) {
  search(term: \$keyword, filterForTypes: [PODCASTSERIES], page: \$page, limitPerPage: \$limitPerPage) {
    searchId
    podcastSeries {
      uuid
      name
      description
      imageUrl
      genres
      episodes(limitPerPage: 25) {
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

    final searchVariables = {
      "keyword": keyword,
      "page": page,
      "limitPerPage": limitPerPage,
    };
    final data = await _postGraphQL(searchQuery, searchVariables);

    final seriesRaw = data["search"]?["podcastSeries"] as List<dynamic>? ?? [];
    return seriesRaw
        .where((e) => e != null)
        .map((e) => PodcastSeriesModel.fromJson(Map<String, dynamic>.from(e)))
        .toList();
  }

  @override
  Future<List<EpisodeModel>> getPodcastEpisodes(
    String uuid, {
    int page = 1,
    int limitPerPage = 25,
  }) async {
    const String query = """
query GetPodcastEpisodes(\$uuid: ID!, \$page: Int, \$limitPerPage: Int) {
  getPodcastSeries(uuid: \$uuid) {
    uuid
    episodes(page: \$page, limitPerPage: \$limitPerPage) {
      uuid
      subtitle
      name
      description
      audioUrl
      imageUrl
    }
  }
}
""";

    final variables = {
      "uuid": uuid,
      "page": page,
      "limitPerPage": limitPerPage,
    };

    final data = await _postGraphQL(query, variables);
    final series = data["getPodcastSeries"];

    if (series == null || series["episodes"] == null) {
      return [];
    }

    final List<dynamic> episodesJson = series["episodes"];
    return episodesJson.map((e) => EpisodeModel.fromJson(Map<String, dynamic>.from(e))).toList();
  }

  @override
  Future<EpisodeModel?> getPodcastEpisode(String uuid) async {
    const String query = """
query GetPodcastEpisode(\$uuid: ID!) {
  getPodcastEpisode(uuid: \$uuid) {
    uuid
    transcript
  }
}
""";

    final variables = {"uuid": uuid};

    final data = await _postGraphQL(query, variables);
    final episodeJson = data["getPodcastEpisode"];

    if (episodeJson == null) return null;

    if (episodeJson['transcript'] is List) {
      episodeJson['transcript'] = (episodeJson['transcript'] as List).join("\n");
    }

    return EpisodeModel.fromJson(Map<String, dynamic>.from(episodeJson));
  }

  @override
  Future<void> saveLastListen(
    String uid,
    EpisodeModel episode,
    Duration progress,
  ) async {
    await firestore.collection("last_listen").doc(uid).set({
      "episode": episode.toJson(),
      "progress": progress.inMilliseconds,
      "updatedAt": FieldValue.serverTimestamp(),
    });
  }

  @override
  Future<Map<String, dynamic>?> getLastListen(String uid) async {
    final doc = await firestore.collection("last_listen").doc(uid).get();
    final data = doc.data();
    return data != null ? Map<String, dynamic>.from(data) : null;
  }
}
