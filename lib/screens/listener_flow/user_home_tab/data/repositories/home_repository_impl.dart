import 'package:dartz/dartz.dart';
import 'package:liste/core/errors/failure.dart';
import 'package:liste/core/utils/enums.dart';
import 'package:liste/screens/listener_flow/user_home_tab/data/datasourse/local/local_datasourse_home.dart';
import 'package:liste/screens/listener_flow/user_home_tab/data/datasourse/remote/home_datasource.dart';
import 'package:liste/screens/listener_flow/user_home_tab/data/models/popular_content_model.dart';
import 'package:liste/screens/listener_flow/user_home_tab/domain/entity/last_listen.dart';
import 'package:liste/screens/listener_flow/user_home_tab/domain/entity/user_catgeories.dart';
import 'package:liste/screens/listener_flow/user_home_tab/domain/repositiory/home_repository.dart';

class HomeRepositoryImpl extends HomeRepository {
  final HomeDataSource remoteDataSource;
  final LocalDataSourceHome localDataSourceHome;

  HomeRepositoryImpl({
    required this.remoteDataSource,
    required this.localDataSourceHome,
  });

  static const _catalogTtl = Duration(hours: 12);
  static const _episodeTtl = Duration(hours: 24);
  static const _remoteListenMinInterval = Duration(minutes: 2);

  DateTime? _lastRemoteListenAt;
  String? _lastRemoteListenKey;
  int _lastRemoteListenSeconds = -1;

  @override
  Future<Either<Failure, UserCategoriesEntity>> getUserProfile(
    String uid,
  ) async {
    try {
      final result = await remoteDataSource.getUserProfileCategories(uid);
      return Right(result);
    } on ServerFailure catch (failure) {
      return Left(ServerFailure(failure.message));
    } catch (e) {
      return Left(failureFromException(e));
    }
  }

  // ---------------------------------------------------------------------
  // Cache keys (single source of truth: read and write always use these).
  // ---------------------------------------------------------------------
  static const int _defaultCategoryLimit = 10;
  static const int _defaultEpisodesLimit = 25;

  static String _categoryKey(String lang, int page, int limitPerPage) =>
      'egypt_podcasts_${lang}_${page}_$limitPerPage';

  static String _genreKey(
    List<Genre> genres,
    String lang,
    int page,
    int limitPerPage,
  ) {
    final genreKey = (genres.map((e) => e.name).toList()..sort()).join('-');
    return 'genre_podcasts_${genreKey}_${lang}_${page}_$limitPerPage';
  }

  static String _episodesKey(String uuid, int page, int limitPerPage) =>
      'episodes_${uuid}_${page}_$limitPerPage';

  // ---------------------------------------------------------------------
  // Safe cache access: a broken local cache must never block a Taddy call.
  // ---------------------------------------------------------------------
  Future<PopularContentModel?> _readPodcastsCache(String key) async {
    try {
      final cached = await localDataSourceHome.getCachedPodcasts(key);
      if (cached == null || cached.podcastSeries.isEmpty) return null;
      return cached;
    } catch (_) {
      return null;
    }
  }

  Future<bool> _isPodcastsCacheFresh(String key, Duration ttl) async {
    try {
      return await localDataSourceHome.isPodcastsCacheFresh(key, ttl);
    } catch (_) {
      return false;
    }
  }

  Future<void> _writePodcastsCache(
    String key,
    PopularContentModel model,
  ) async {
    // Never replace good saved data with an empty result.
    if (model.podcastSeries.isEmpty) return;
    try {
      await localDataSourceHome.cachePodcasts(key, model);
    } catch (_) {}
  }

  static bool _isUsableEpisodes(List<EpisodeModel>? list) =>
      list != null && list.isNotEmpty && list.any((e) => e.hasPlayableMedia);

  /// A single cached item whose uuid equals the requested id is an
  /// episode-uuid stub, not the series list. A genuine one-episode series
  /// has a different episode uuid and is accepted.
  static bool _isEpisodeStub(List<EpisodeModel> list, String requestedId) =>
      list.length == 1 && list.first.uuid == requestedId;

  Future<List<EpisodeModel>?> _readEpisodesCache(String key) async {
    try {
      final cached = await localDataSourceHome.getCachedEpisodes(key);
      return _isUsableEpisodes(cached) ? cached : null;
    } catch (_) {
      return null;
    }
  }

  Future<bool> _isEpisodesCacheFresh(String key, Duration ttl) async {
    try {
      return await localDataSourceHome.isEpisodesCacheFresh(key, ttl);
    } catch (_) {
      return false;
    }
  }

  Future<void> _writeEpisodesCache(
    String key,
    List<EpisodeModel> episodes,
  ) async {
    // Never replace good saved data with an empty / unusable result.
    if (!_isUsableEpisodes(episodes)) return;
    try {
      await localDataSourceHome.cacheEpisodes(key, episodes);
    } catch (_) {}
  }

  // ---------------------------------------------------------------------
  // Podcasts
  // ---------------------------------------------------------------------

  /// Fresh cache -> Taddy -> (on failure or empty result) stale cache.
  Future<Either<Failure, PopularContentModel>> _loadPodcasts({
    required String cacheKey,
    required Future<PopularContentModel> Function() fetch,
    bool forceRefresh = false,
  }) async {
    final cached = await _readPodcastsCache(cacheKey);

    if (!forceRefresh &&
        cached != null &&
        await _isPodcastsCacheFresh(cacheKey, _catalogTtl)) {
      return Right(cached);
    }

    try {
      final result = await fetch();
      if (result.podcastSeries.isNotEmpty) {
        await _writePodcastsCache(cacheKey, result);
        return Right(result);
      }
      // Taddy returned nothing: keep and serve the old data if we have it.
      if (cached != null) return Right(cached);
      return Right(result);
    } catch (e) {
      // Any failure (ServerFailure, rate limit, network, ...) -> stale cache.
      if (cached != null) return Right(cached);
      return Left(failureFromException(e));
    }
  }

  @override
  Future<Either<Failure, PopularContentModel>> getPodcastByCategory(
    List<Genre> categories,
    String lang, {
    int page = 1,
    int limitPerPage = 10,
    bool forceRefresh = false,
  }) {
    return _loadPodcasts(
      cacheKey: _categoryKey(lang, page, limitPerPage),
      forceRefresh: forceRefresh,
      fetch: () => remoteDataSource.getPodcastByCategory(
        categories,
        lang,
        page: page,
        limitPerPage: limitPerPage,
      ),
    );
  }

  @override
  Future<Either<Failure, PopularContentModel>> getPodcastByGenres(
    List<Genre> genres,
    String lang, {
    int page = 1,
    int limitPerPage = 10,
  }) {
    return _loadPodcasts(
      cacheKey: _genreKey(genres, lang, page, limitPerPage),
      fetch: () => remoteDataSource.getPodcastByGenres(
        genres,
        lang,
        page: page,
        limitPerPage: limitPerPage,
      ),
    );
  }

  @override
  Future<Either<Failure, PopularContentModel?>> getCachedPopularPodcasts(
    String lang,
    int page,
  ) async {
    try {
      // Same key that getPodcastByCategory writes (default page size).
      final cachedData = await _readPodcastsCache(
        _categoryKey(lang, page, _defaultCategoryLimit),
      );
      return Right(cachedData);
    } catch (e) {
      return Left(failureFromException(e));
    }
  }

  @override
  Future<Either<Failure, List<PodcastSeriesModel>>> getSearchPodcast(
    String query,
    String lang,
  ) async {
    try {
      final result = await remoteDataSource.searchPodcasts(query, lang);
      return Right(result);
    } on ServerFailure catch (failure) {
      return Left(ServerFailure(failure.message));
    } catch (e) {
      return Left(failureFromException(e));
    }
  }

  @override
  Future<Either<Failure, List<EpisodeModel>>> searchEpisodes(
    String query,
    String lang,
  ) async {
    try {
      final result = await remoteDataSource.searchEpisodes(query, lang);
      return Right(result);
    } on ServerFailure catch (failure) {
      return Left(ServerFailure(failure.message));
    } catch (e) {
      return Left(failureFromException(e));
    }
  }

  // ---------------------------------------------------------------------
  // Episodes
  // ---------------------------------------------------------------------
  @override
  Future<Either<Failure, List<EpisodeModel>>> getPodcastEpisodes(
    String uuid, {
    int page = 1,
    int limitPerPage = 25,
    bool forceRefresh = false,
  }) async {
    final cacheKey = _episodesKey(uuid, page, limitPerPage);
    final cached = await _readEpisodesCache(cacheKey);

    if (!forceRefresh &&
        cached != null &&
        !_isEpisodeStub(cached, uuid) &&
        await _isEpisodesCacheFresh(cacheKey, _episodeTtl)) {
      return Right(cached);
    }

    try {
      final result = await remoteDataSource.getPodcastEpisodes(
        uuid,
        page: page,
        limitPerPage: limitPerPage,
      );

      if (!_isUsableEpisodes(result)) {
        // Empty / unusable Taddy result: keep and serve the old data.
        if (cached != null) return Right(cached);
        return Right(result);
      }

      await _writeEpisodesCache(cacheKey, result);
      final seriesId = result
          .map((e) => (e.userId ?? '').trim())
          .firstWhere((id) => id.isNotEmpty, orElse: () => '');
      if (seriesId.isNotEmpty && seriesId != uuid && result.length > 1) {
        await _writeEpisodesCache(
          _episodesKey(seriesId, page, limitPerPage),
          result,
        );
      }

      return Right(result);
    } catch (e) {
      // Any failure (ServerFailure, rate limit, network, ...) -> stale cache.
      if (cached != null) return Right(cached);
      return Left(failureFromException(e));
    }
  }

  @override
  Future<Either<Failure, List<EpisodeModel>?>> getCachedEpisodes(
    String uuid,
    int page, {
    int limitPerPage = _defaultEpisodesLimit,
  }) async {
    try {
      final cachedData = await _readEpisodesCache(
        _episodesKey(uuid, page, limitPerPage),
      );
      return Right(cachedData);
    } catch (e) {
      return Left(failureFromException(e));
    }
  }

  @override
  Future<Either<Failure, EpisodeModel?>> getPodcastEpisode(String uuid) async {
    try {
      final result = await remoteDataSource.getPodcastEpisode(uuid);
      return Right(result);
    } on ServerFailure catch (failure) {
      return Left(ServerFailure(failure.message));
    } catch (e) {
      return Left(failureFromException(e));
    }
  }

  @override
  Future<Either<Failure, PodcastSeriesModel?>> getPodcastSeries(
    String uuid,
  ) async {
    try {
      final result = await remoteDataSource.getPodcastSeries(uuid);
      return Right(result);
    } on ServerFailure catch (failure) {
      return Left(ServerFailure(failure.message));
    } catch (e) {
      return Left(failureFromException(e));
    }
  }

  @override
  Future<Either<Failure, void>> saveLastListen(
    String uid,
    EpisodeModel lastEpisode,
    Duration progress, {
    Duration? duration,
  }) async {
    try {
      await localDataSourceHome.saveLastListen(
        uid,
        lastEpisode,
        progress,
        duration: duration,
      );
      final listenKey = '${uid}_${lastEpisode.uuid}';
      final now = DateTime.now();
      final shouldSyncRemote = _lastRemoteListenKey != listenKey ||
          _lastRemoteListenAt == null ||
          now.difference(_lastRemoteListenAt!) >= _remoteListenMinInterval ||
          (progress.inSeconds - _lastRemoteListenSeconds).abs() >= 90;
      if (shouldSyncRemote) {
        try {
          await remoteDataSource.saveLastListen(
            uid,
            lastEpisode,
            progress,
            duration: duration,
          );
          _lastRemoteListenAt = now;
          _lastRemoteListenKey = listenKey;
          _lastRemoteListenSeconds = progress.inSeconds;
        } catch (_) {}
      }
      return const Right(null);
    } on ServerFailure catch (failure) {
      return Left(ServerFailure(failure.message));
    } catch (e) {
      return Left(failureFromException(e));
    }
  }

  @override
  Future<Either<Failure, List<LastListenEntity>>> getLastListenHistory(
    String uid,
  ) async {
    try {
      final items = await localDataSourceHome.getLastListenHistory(uid);
      return Right(items);
    } catch (e) {
      return Left(failureFromException(e));
    }
  }

  @override
  Future<Either<Failure, List<LastListenEntity>>> removeLastListen(
    String uid,
    String episodeUuid,
  ) async {
    try {
      final remaining = await localDataSourceHome.removeLastListen(
        uid,
        episodeUuid,
      );
      try {
        if (remaining.isEmpty) {
          await remoteDataSource.clearLastListen(uid);
        } else {
          final head = remaining.first;
          await remoteDataSource.saveLastListen(
            uid,
            head.episodeModel,
            head.position,
            duration: head.duration,
          );
        }
      } catch (_) {}
      return Right(remaining);
    } catch (e) {
      return Left(failureFromException(e));
    }
  }

  @override
  Future<Either<Failure, void>> clearLastListen(String uid) async {
    try {
      await localDataSourceHome.clearLastListen(uid);
      try {
        await remoteDataSource.clearLastListen(uid);
      } catch (_) {}
      return const Right(null);
    } catch (e) {
      return Left(failureFromException(e));
    }
  }

  @override
  Future<Either<Failure, LastListenEntity>> getLastListen(String uid) async {
    try {
      final result = await localDataSourceHome.getLastListen(uid);
      final remoteData = await remoteDataSource.getLastListen(uid);
      if (remoteData != null) {
        final episodeMap = remoteData['episode'];
        if (episodeMap is Map) {
          final episode = EpisodeModel.fromJson(
            Map<String, dynamic>.from(episodeMap),
          );
          if (episode.hasPlayableMedia) {
            var progress = Duration(
              milliseconds: _asMillis(remoteData['progress']),
            );
            final durationMs = _asMillis(remoteData['duration']);
            if (result.episodeModel.uuid == episode.uuid &&
                result.position > progress) {
              progress = result.position;
            }
            final entity = LastListenEntity(
              uid: uid,
              episodeModel: episode,
              position: progress,
              duration: durationMs > 0
                  ? Duration(milliseconds: durationMs)
                  : result.duration,
            );
            await localDataSourceHome.saveLastListen(
              uid,
              episode,
              progress,
              duration: entity.duration,
            );
            return Right(entity);
          }
        }
      }

      return Right(result);
    } catch (e) {
      try {
        final localResult = await localDataSourceHome.getLastListen(uid);
        return Right(localResult);
      } catch (innerException) {
        return Left(failureFromException(e));
      }
    }
  }

  @override
  Future<Either<Failure, EpisodeModel?>> getPodcastDeep(
    String uid,
    String type,
    String channelId,
  ) async {
    try {
      final right = await remoteDataSource.getPodcastDeep(uid, type, channelId);
      return Right(right);
    } on ServerFailure catch (failure) {
      return Left(ServerFailure(failure.message));
    } catch (e) {
      return Left(failureFromException(e));
    }
  }

  @override
  Future<Either<Failure, void>> saveSearchHistory(String query) async {
    try {
      await localDataSourceHome.saveSearchHistory(query);
      return const Right(null);
    } catch (e) {
      return Left(failureFromException(e));
    }
  }

  @override
  Future<Either<Failure, List<String>>> getSearchHistory() async {
    try {
      final result = await localDataSourceHome.getSearchHistory();
      return Right(result);
    } catch (e) {
      return Left(failureFromException(e));
    }
  }

  @override
  Future<Either<Failure, void>> clearSearchHistory() async {
    try {
      await localDataSourceHome.clearSearchHistory();
      return const Right(null);
    } catch (e) {
      return Left(failureFromException(e));
    }
  }

  @override
  Future<Either<Failure, void>> removeSearchQuery(String query) async {
    try {
      await localDataSourceHome.removeSearchQuery(query);
      return const Right(null);
    } catch (e) {
      return Left(failureFromException(e));
    }
  }

  static int _asMillis(dynamic value) {
    if (value is int) return value < 0 ? 0 : value;
    if (value is num) {
      final n = value.round();
      return n < 0 ? 0 : n;
    }
    return 0;
  }
}
