import 'dart:async';
import 'dart:convert';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:dio/dio.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:liste/core/moderation/data/moderation_service.dart';
import 'package:liste/core/moderation/moderation_constants.dart';
import 'package:liste/core/services/service_locator.dart';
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
    try {
      final doc = await firestore.collection("users").doc(uid).get();
      if (!doc.exists) throw Exception("User not found");

      final data = doc.data();
      final categories = List<String>.from(data?['categories'] ?? []);
      return UserCategoriesEntity(categories: categories);
    } catch (e) {
      if (kDebugMode) print("Error fetching user categories: $e");
      rethrow;
    }
  }

  Future<Map<String, dynamic>> _postGraphQL(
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
              "X-USER-ID": ApiConsts.current['userId'] ?? '',
              "X-API-KEY": ApiConsts.current['apiKey'] ?? '',
            },
            validateStatus: (_) => true,
          ),
        );

        if (response.statusCode == 200 &&
            response.data != null &&
            response.data["data"] != null) {
          return Map<String, dynamic>.from(response.data["data"]);
        } else if (response.data != null &&
            response.data.toString().contains("API_RATE_LIMIT_EXCEEDED")) {
          ApiConsts.nextKey();
          attempts++;
          continue;
        } else {
          throw Exception(
            "Server error: ${response.statusCode} → ${response.data}",
          );
        }
      } catch (e) {
        if (kDebugMode) print("GraphQL error: $e");
        rethrow;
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
    const String query = """
query GetTopChartsByCountry(\$limitPerPage: Int, \$page: Int) {
  getTopChartsByCountry(country: EGYPT, taddyType: PODCASTSERIES, limitPerPage: \$limitPerPage, page: \$page) {
    topChartsId
    podcastSeries {
      uuid
      name
      description
      imageUrl
      episodes(limitPerPage: 1) {
        uuid
        name
        imageUrl
        audioUrl
      }
    }
  }
}
""";
    final variables = {"limitPerPage": limitPerPage, "page": page};

    final data = await _postGraphQL(query, variables);
    final topCharts = data["getTopChartsByCountry"];

    if (topCharts == null) {
      return PopularContentModel(popularityRankId: "", podcastSeries: []);
    }

    return PopularContentModel.fromJson(Map<String, dynamic>.from(topCharts));
  }

  String? _taddyLanguage(String lang) {
    switch (lang.trim().toUpperCase()) {
      case 'ARABIC':
      case 'AR':
        return 'ARABIC';
      case 'ENGLISH':
      case 'EN':
        return 'ENGLISH';
      default:
        return null;
    }
  }

  @override
  Future<PopularContentModel> getPodcastByGenres(
    List<Genre> genres,
    String lang, {
    int page = 1,
    int limitPerPage = 10,
  }) async {
    if (genres.isEmpty) {
      return PopularContentModel(popularityRankId: "", podcastSeries: []);
    }

    final language = _taddyLanguage(lang);

    final String query =
        """
query GetPopularContent(\$genres: [Genre!], ${language != null ? '\$language: Language, ' : ''}\$limitPerPage: Int, \$page: Int) {
  getPopularContent(filterByGenres: \$genres, ${language != null ? 'filterByLanguage: \$language, ' : ''}limitPerPage: \$limitPerPage, page: \$page) {
    popularityRankId
    podcastSeries {
      uuid
      name
      imageUrl
      episodes(limitPerPage: 1) {
        uuid
        name
        imageUrl
        audioUrl
      }
    }
  }
}
""";

    final variables = <String, dynamic>{
      "genres": genres.map((g) => g.name).toList(),
      "limitPerPage": limitPerPage > 25 ? 25 : limitPerPage,
      "page": page > 20 ? 20 : page,
    };
    if (language != null) {
      variables["language"] = language;
    }

    final data = await _postGraphQL(query, variables);
    final popular = data["getPopularContent"];

    if (popular == null) {
      return PopularContentModel(popularityRankId: "", podcastSeries: []);
    }

    return PopularContentModel.fromJson(Map<String, dynamic>.from(popular));
  }

  @override
  Future<List<PodcastSeriesModel>> searchPodcasts(
    String keyword,
    String lang, {
    int page = 1,
    int limitPerPage = 20,
  }) async {
    if (keyword.isEmpty) throw Exception("Keyword cannot be empty");

    final language = _taddyLanguage(lang);

    final String searchQuery =
        """
query SearchPodcastEpisodes(\$keyword: String!, ${language != null ? '\$languages: [Language], ' : ''}\$page: Int, \$limitPerPage: Int) {
  search(term: \$keyword, filterForTypes: [PODCASTSERIES], ${language != null ? 'filterForLanguages: \$languages, ' : ''}page: \$page, limitPerPage: \$limitPerPage) {
    searchId
    podcastSeries {
      uuid
      name
      imageUrl
      genres
      episodes(limitPerPage: 1) {
        uuid
        name
        imageUrl
        audioUrl
      }
    }
  }
}
""";

    final searchVariables = <String, dynamic>{
      "keyword": keyword,
      "page": page,
      "limitPerPage": limitPerPage,
    };
    if (language != null) {
      searchVariables["languages"] = [language];
    }
    final data = await _postGraphQL(searchQuery, searchVariables);

    final searchData = data["search"] as Map<String, dynamic>?;
    final seriesRaw = searchData?["podcastSeries"] as List<dynamic>? ?? [];
    return seriesRaw
        .where((e) => e != null)
        .map((e) => PodcastSeriesModel.fromJson(Map<String, dynamic>.from(e)))
        .toList();
  }

  @override
  Future<List<EpisodeModel>> searchEpisodes(
    String keyword,
    String lang, {
    int page = 1,
    int limitPerPage = 20,
  }) async {
    if (keyword.trim().isEmpty) return const [];

    final language = _taddyLanguage(lang);
    final String searchQuery =
        """
query SearchEpisodeHits(\$keyword: String!, ${language != null ? '\$languages: [Language], ' : ''}\$page: Int, \$limitPerPage: Int) {
  search(term: \$keyword, filterForTypes: [PODCASTEPISODE], ${language != null ? 'filterForLanguages: \$languages, ' : ''}page: \$page, limitPerPage: \$limitPerPage) {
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
      }
    }
  }
}
""";

    final searchVariables = <String, dynamic>{
      "keyword": keyword,
      "page": page,
      "limitPerPage": limitPerPage > 25 ? 25 : limitPerPage,
    };
    if (language != null) {
      searchVariables["languages"] = [language];
    }
    final data = await _postGraphQL(searchQuery, searchVariables);
    final searchData = data["search"] as Map<String, dynamic>?;
    final raw = searchData?["podcastEpisodes"] as List<dynamic>? ?? [];
    return raw.where((e) => e != null).map((e) {
      final json = Map<String, dynamic>.from(e as Map);
      final series = json['podcastSeries'];
      if (series is Map) {
        final seriesMap = Map<String, dynamic>.from(series);
        json['userId'] = seriesMap['uuid'];
        json['podcastName'] = seriesMap['name'];
      }
      return EpisodeModel.fromJson(json);
    }).toList();
  }

  @override
  Future<List<EpisodeModel>> getPodcastEpisodes(
    String uuid, {
    int page = 1,
    int limitPerPage = 25,
  }) async {
    List<EpisodeModel> best = const [];
    // Errors from the data sources. They are only surfaced when no source
    // produced data, so the repository can fall back to its cache.
    Object? taddyError;
    Object? otherError;
    try {
      best = await _fetchTaddySeriesEpisodes(
        uuid,
        page: page,
        limitPerPage: limitPerPage,
      );
    } catch (e) {
      taddyError = e;
      if (kDebugMode) {
        print('Taddy series episodes failed for $uuid: $e');
      }
    }

    // Episode UUIDs can look like a 1-episode series. Resolve the real series.
    if (best.length <= 1) {
      // If Taddy itself failed (rate limit / network), do not hit it again.
      final seriesId = taddyError == null
          ? await _resolveSeriesUuid(uuid)
          : await _resolveSeriesUuidFromFirebase(uuid);
      if (taddyError == null &&
          seriesId != null &&
          seriesId.isNotEmpty &&
          seriesId != uuid) {
        try {
          final fromSeries = await _fetchTaddySeriesEpisodes(
            seriesId,
            page: page,
            limitPerPage: limitPerPage,
          );
          if (fromSeries.length > best.length) {
            return [
              for (final episode in fromSeries)
                episode.copyWith(
                  userId: (episode.userId?.trim().isNotEmpty ?? false)
                      ? episode.userId
                      : seriesId,
                ),
            ];
          }
        } catch (e) {
          taddyError = e;
          if (kDebugMode) {
            print('Taddy series episodes failed for $seriesId: $e');
          }
        }
      }

      final channelId = (seriesId != null && seriesId.isNotEmpty)
          ? seriesId
          : uuid;
      try {
        final published = await _fetchPublishedChannelEpisodes(
          channelId,
          page: page,
          limitPerPage: limitPerPage,
        );
        if (published.length > best.length) return published;
      } catch (e) {
        otherError = e;
        if (kDebugMode) {
          print('Published episodes failed for $channelId: $e');
        }
      }
    }

    // Every source failed and nothing was found: do not hide it behind an
    // empty list, let the repository decide (cache fallback / Failure).
    if (best.isEmpty) {
      final error = taddyError ?? otherError;
      if (error != null) throw error;
    }

    return best;
  }

  Future<List<EpisodeModel>> _fetchTaddySeriesEpisodes(
    String uuid, {
    required int page,
    required int limitPerPage,
  }) async {
    const String query = """
query GetPodcastEpisodes(\$uuid: ID!, \$page: Int, \$limitPerPage: Int) {
  getPodcastSeries(uuid: \$uuid) {
    uuid
    episodes(page: \$page, limitPerPage: \$limitPerPage, sortOrder: OLDEST) {
      uuid
      subtitle
      name
      audioUrl
      imageUrl
      datePublished
    }
  }
}
""";

    final data = await _postGraphQL(query, {
      "uuid": uuid,
      "page": page,
      "limitPerPage": limitPerPage > 25 ? 25 : limitPerPage,
    });
    final series = data["getPodcastSeries"] as Map<String, dynamic>?;
    if (series == null || series["episodes"] == null) {
      return [];
    }

    final seriesUuid = series["uuid"]?.toString();
    final List<dynamic> episodesJson = series["episodes"];
    return episodesJson.map((raw) {
      final json = Map<String, dynamic>.from(raw as Map);
      if (seriesUuid != null && seriesUuid.isNotEmpty) {
        json['userId'] ??= seriesUuid;
      }
      return EpisodeModel.fromJson(json);
    }).toList();
  }

  Future<String?> _resolveSeriesUuid(String uuid) async {
    if (uuid.trim().isEmpty) return null;
    try {
      final taddy = await getPodcastEpisode(uuid);
      final seriesId = taddy?.userId?.trim();
      if (seriesId != null && seriesId.isNotEmpty) return seriesId;
    } catch (_) {}
    return _resolveSeriesUuidFromFirebase(uuid);
  }

  Future<String?> _resolveSeriesUuidFromFirebase(String uuid) async {
    if (uuid.trim().isEmpty) return null;
    try {
      final published = await _searchFirebase(uuid, '');
      final seriesId = published?.userId?.trim();
      if (seriesId != null && seriesId.isNotEmpty) return seriesId;
    } catch (_) {}
    return null;
  }

  Future<List<EpisodeModel>> _fetchPublishedChannelEpisodes(
    String channelId, {
    required int page,
    required int limitPerPage,
  }) async {
    if (channelId.trim().isEmpty) return [];

    Future<List<EpisodeModel>> fromChannel(String id) async {
      // Read parent first: episodes_published list fails under rules when the
      // channel is removed / under_review for non-owners.
      String podcastName = '';
      try {
        final pod = await firestore.collection('podcasts').doc(id).get();
        if (!pod.exists ||
            !ModerationConstants.isPubliclyVisible(
              pod
                  .data()?[ModerationConstants.moderationStatusField]
                  ?.toString(),
            )) {
          return [];
        }
        podcastName = (pod.data()?['podcastName'] ?? '').toString().trim();
      } catch (_) {
        return [];
      }
      if (await _isPublisherHidden(id)) return [];

      final snap = await firestore
          .collection('podcasts')
          .doc(id)
          .collection('episodes_published')
          .limit(page * limitPerPage)
          .get();
      if (snap.docs.isEmpty) return [];
      final start = (page - 1) * limitPerPage;
      if (start >= snap.docs.length) return [];
      return snap.docs
          .skip(start)
          .take(limitPerPage)
          .where((doc) {
            final epStatus =
                (doc.data()[ModerationConstants.moderationStatusField] ?? '')
                    .toString();
            return epStatus != ModerationConstants.moderationRemoved;
          })
          .map((doc) {
            final data = _prepareFirebaseData(doc, id);
            if (podcastName.isNotEmpty) data['podcastName'] = podcastName;
            return EpisodeModel.fromJson(data);
          })
          .where((ep) => ep.title.trim().isNotEmpty)
          .toList();
    }

    final direct = await fromChannel(channelId);
    if (direct.isNotEmpty) return direct;

    final found = await _searchFirebase(channelId, '');
    final publisherId = found?.userId?.trim();
    if (publisherId != null &&
        publisherId.isNotEmpty &&
        publisherId != channelId) {
      return fromChannel(publisherId);
    }
    return const [];
  }

  @override
  Future<EpisodeModel?> getPodcastEpisode(String uuid) async {
    const String query = """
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
      name
    }
  }
}
""";

    final variables = {"uuid": uuid};

    try {
      final data = await _postGraphQL(query, variables);
      final episodeData = data["getPodcastEpisode"] as Map<String, dynamic>?;
      if (episodeData == null) return null;

      final episodeJson = Map<String, dynamic>.from(episodeData);

      final seriesData = episodeJson['podcastSeries'] as Map<String, dynamic>?;
      if (seriesData != null) {
        episodeJson['userId'] = seriesData['uuid'];
        final seriesName = (seriesData['name'] ?? '').toString().trim();
        if (seriesName.isNotEmpty) {
          episodeJson['podcastName'] = seriesName;
        }
      }

      return EpisodeModel.fromJson(episodeJson);
    } catch (e) {
      if (kDebugMode) print("HomeDataSource: Error fetching episode $uuid: $e");
      return null;
    }
  }

  @override
  Future<PodcastSeriesModel?> getPodcastSeries(String uuid) async {
    const String query = """
query GetPodcastSeries(\$uuid: ID!) {
  getPodcastSeries(uuid: \$uuid) {
    uuid
    name
    imageUrl
    description
    episodes(page: 1, limitPerPage: 25, sortOrder: OLDEST) {
      uuid
      name
      imageUrl
      audioUrl
      datePublished
    }
  }
}
""";

    try {
      final data = await _postGraphQL(query, {"uuid": uuid});
      final series = data["getPodcastSeries"] as Map<String, dynamic>?;
      if (series == null) return null;
      return PodcastSeriesModel.fromJson(Map<String, dynamic>.from(series));
    } catch (e) {
      if (kDebugMode) {
        print("HomeDataSource: Error fetching series $uuid: $e");
      }
      return null;
    }
  }

  @override
  Future<void> saveLastListen(
    String uid,
    EpisodeModel episode,
    Duration progress, {
    Duration? duration,
  }) async {
    try {
      if (!episode.hasPlayableMedia) return;
      if (episode.title.trim().isEmpty) return;
      await firestore.collection("last_listen").doc(uid).set({
        "episode": episode.toLastListenJson(),
        "progress": progress.inMilliseconds,
        "duration": duration?.inMilliseconds,
        "updatedAt": FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
      unawaited(_recordListenStat(uid, episode));
    } catch (e) {
      if (kDebugMode) print("Error saving last listen: $e");
    }
  }

  /// One listen per user per episode, so progress updates do not inflate the count.
  Future<void> _recordListenStat(String uid, EpisodeModel episode) async {
    final episodeId = episode.uuid.trim();
    if (uid.trim().isEmpty || episodeId.isEmpty) return;
    final statRef = firestore.collection('listen_stats').doc(episodeId);
    final listenerRef = statRef.collection('listeners').doc(uid);
    try {
      await firestore.runTransaction((tx) async {
        final existing = await tx.get(listenerRef);
        if (existing.exists) return;
        tx.set(listenerRef, {'uid': uid, 'at': FieldValue.serverTimestamp()});
        tx.set(statRef, {
          'episodeUuid': episodeId,
          'title': episode.title,
          'imageUrl': episode.imageUrl,
          'podcastName': episode.podcastName,
          'seriesId': (episode.userId ?? '').trim(),
          'listens': FieldValue.increment(1),
          'updatedAt': FieldValue.serverTimestamp(),
        }, SetOptions(merge: true));
      });
    } catch (e) {
      if (kDebugMode) print("Listen stat failed for $episodeId: $e");
    }
  }

  @override
  Future<Map<String, dynamic>?> getLastListen(String uid) async {
    try {
      final doc = await firestore.collection("last_listen").doc(uid).get();
      final data = doc.data();
      return data != null ? Map<String, dynamic>.from(data) : null;
    } catch (e) {
      if (kDebugMode) print("Error getting last listen: $e");
      return null;
    }
  }

  @override
  Future<void> clearLastListen(String uid) async {
    try {
      await firestore.collection("last_listen").doc(uid).delete();
    } catch (e) {
      if (kDebugMode) print("Error clearing last listen: $e");
    }
  }

  @override
  Future<EpisodeModel?> getPodcastDeep(
    String uid,
    String type,
    String channelId,
  ) async {
    final firebaseEpisode = await _searchFirebase(uid, channelId);
    if (firebaseEpisode != null) return firebaseEpisode;

    final taddyEpisode = await getPodcastEpisode(uid);
    if (taddyEpisode != null) return taddyEpisode;

    return null;
  }

  Future<EpisodeModel?> _searchFirebase(String uid, String channelId) async {
    try {
      if (channelId.isNotEmpty) {
        if (await _isPublisherHidden(channelId)) return null;
        final direct = await firestore
            .collection("podcasts")
            .doc(channelId)
            .collection("episodes_published")
            .doc(uid)
            .get();

        if (direct.exists && direct.data() != null) {
          final data = _prepareFirebaseData(direct, channelId);
          await _stampPodcastName(data, channelId);
          return EpisodeModel.fromJson(data);
        }
      }

      // Cannot add parent moderationStatus to a collectionGroup query.
      // If the only match lives under a non-public channel, rules deny the
      // whole query — catch and fall through.
      try {
        final groupUUID = await firestore
            .collectionGroup("episodes_published")
            .where("uuid", isEqualTo: uid)
            .limit(1)
            .get();

        if (groupUUID.docs.isNotEmpty) {
          final doc = groupUUID.docs.first;
          final resolvedChannelId = doc.reference.parent.parent?.id;
          if (resolvedChannelId != null &&
              await _isPublisherHidden(resolvedChannelId)) {
            return null;
          }
          final data = _prepareFirebaseData(doc, resolvedChannelId);
          await _stampPodcastName(data, resolvedChannelId);
          return EpisodeModel.fromJson(data);
        }
      } catch (e) {
        if (kDebugMode) {
          print('collectionGroup episodes_published skipped: $e');
        }
      }

      final seriesDoc = await firestore.collection("podcasts").doc(uid).get();
      if (seriesDoc.exists) {
        if (await _isPublisherHidden(uid)) return null;
        final podcastName = (seriesDoc.data()?['podcastName'] ?? '')
            .toString()
            .trim();
        final eps = await seriesDoc.reference
            .collection("episodes_published")
            .limit(1)
            .get();
        if (eps.docs.isNotEmpty) {
          final data = _prepareFirebaseData(eps.docs.first, uid);
          if (podcastName.isNotEmpty) data['podcastName'] = podcastName;
          return EpisodeModel.fromJson(data);
        }
      }
    } catch (e) {
      if (kDebugMode) {
        print("HomeDataSource: Firebase Search Error: $e");
      }
    }
    return null;
  }

  Future<bool> _isPublisherHidden(String publisherId) async {
    if (publisherId.isEmpty) return false;
    try {
      final pod = await firestore.collection('podcasts').doc(publisherId).get();
      if (pod.exists &&
          !ModerationConstants.isPubliclyVisible(
            pod.data()?[ModerationConstants.moderationStatusField]?.toString(),
          )) {
        return true;
      }
      return await sl<ModerationService>().isBlockedEitherWay(publisherId);
    } catch (_) {
      return false;
    }
  }

  Map<String, dynamic> _prepareFirebaseData(
    DocumentSnapshot doc,
    String? channelId,
  ) {
    final data = Map<String, dynamic>.from(doc.data() as Map? ?? {});
    data['uuid'] ??= doc.id;
    data['userId'] ??= channelId;
    data['source'] = "Published";
    return data;
  }

  Future<void> _stampPodcastName(
    Map<String, dynamic> data,
    String? channelId,
  ) async {
    if ((data['podcastName'] ?? '').toString().trim().isNotEmpty) return;
    if (channelId == null || channelId.isEmpty) return;
    try {
      final pod = await firestore.collection('podcasts').doc(channelId).get();
      final name = (pod.data()?['podcastName'] ?? '').toString().trim();
      if (name.isNotEmpty) data['podcastName'] = name;
    } catch (_) {}
  }
}
