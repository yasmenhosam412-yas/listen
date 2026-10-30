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

  @override
  Future<Either<Failure, PopularContentModel>> getPodcastByCategory(
    List<Genre> categories,
    String lang, {
    int page = 1,
    int limitPerPage = 10,
    bool forceRefresh = false,
  }) async {
    final String cacheKey =
        "egypt_podcasts_${lang}_${page}_$limitPerPage";

    if (!forceRefresh) {
      final cachedData = await localDataSourceHome.getCachedPodcasts(cacheKey);
      if (cachedData != null &&
          cachedData.podcastSeries.isNotEmpty &&
          await localDataSourceHome.isPodcastsCacheFresh(
            cacheKey,
            _catalogTtl,
          )) {
        return Right(cachedData);
      }
    }

    try {
      final result = await remoteDataSource.getPodcastByCategory(
        categories,
        lang,
        page: page,
        limitPerPage: limitPerPage,
      );

      await localDataSourceHome.cachePodcasts(cacheKey, result);

      return Right(result);
    } on ServerFailure catch (failure) {
      return Left(ServerFailure(failure.message));
    } catch (e) {
      final cachedData = await localDataSourceHome.getCachedPodcasts(cacheKey);
      if (cachedData != null) return Right(cachedData);

      return Left(failureFromException(e));
    }
  }

  @override
  Future<Either<Failure, PopularContentModel>> getPodcastByGenres(
    List<Genre> genres,
    String lang, {
    int page = 1,
    int limitPerPage = 10,
  }) async {
    final genreKey = (genres.map((e) => e.name).toList()..sort()).join('-');
    final cacheKey = "genre_podcasts_${genreKey}_${lang}_${page}_$limitPerPage";

    final cached = await localDataSourceHome.getCachedPodcasts(cacheKey);
    if (cached != null &&
        cached.podcastSeries.isNotEmpty &&
        await localDataSourceHome.isPodcastsCacheFresh(cacheKey, _catalogTtl)) {
      return Right(cached);
    }

    try {
      final result = await remoteDataSource.getPodcastByGenres(
        genres,
        lang,
        page: page,
        limitPerPage: limitPerPage,
      );

      await localDataSourceHome.cachePodcasts(cacheKey, result);

      return Right(result);
    } on ServerFailure catch (failure) {
      return Left(ServerFailure(failure.message));
    } catch (e) {
      final cachedData = await localDataSourceHome.getCachedPodcasts(cacheKey);
      if (cachedData != null) return Right(cachedData);

      return Left(failureFromException(e));
    }
  }

  @override
  Future<Either<Failure, PopularContentModel?>> getCachedPopularPodcasts(
    String lang,
    int page,
  ) async {
    try {
      final String cacheKey = "popular_podcasts_${lang}_$page";
      final cachedData = await localDataSourceHome.getCachedPodcasts(cacheKey);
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
  Future<Either<Failure, List<EpisodeModel>>> getPodcastEpisodes(
    String uuid, {
    int page = 1,
    int limitPerPage = 25,
    bool forceRefresh = false, // 🔵 Added to match interface
  }) async {
    final String cacheKey = "episodes_${uuid}_$page";

    if (!forceRefresh) {
      final cachedData = await localDataSourceHome.getCachedEpisodes(cacheKey);
      // A 1-item cache is usually an episode-uuid stub, not the full series.
      if (cachedData != null &&
          cachedData.length > 1 &&
          await localDataSourceHome.isEpisodesCacheFresh(
            cacheKey,
            _episodeTtl,
          )) {
        return Right(cachedData);
      }
    }

    try {
      final result = await remoteDataSource.getPodcastEpisodes(
        uuid,
        page: page,
        limitPerPage: limitPerPage,
      );

      await localDataSourceHome.cacheEpisodes(cacheKey, result);
      final seriesId = result
          .map((e) => (e.userId ?? '').trim())
          .firstWhere((id) => id.isNotEmpty, orElse: () => '');
      if (seriesId.isNotEmpty && seriesId != uuid && result.length > 1) {
        await localDataSourceHome.cacheEpisodes(
          'episodes_${seriesId}_$page',
          result,
        );
      }

      return Right(result);
    } on ServerFailure catch (failure) {
      return Left(ServerFailure(failure.message));
    } catch (e) {
      final cachedData = await localDataSourceHome.getCachedEpisodes(cacheKey);
      if (cachedData != null) return Right(cachedData);

      return Left(failureFromException(e));
    }
  }

  @override
  Future<Either<Failure, List<EpisodeModel>?>> getCachedEpisodes(
    String uuid,
    int page,
  ) async {
    try {
      final String cacheKey = "episodes_${uuid}_$page";
      final cachedData = await localDataSourceHome.getCachedEpisodes(cacheKey);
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
