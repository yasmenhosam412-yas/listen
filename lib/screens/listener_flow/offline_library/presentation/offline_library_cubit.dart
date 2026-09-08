import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:liste/core/monetization/monetization_config.dart';
import 'package:liste/core/utils/enums.dart';
import 'package:liste/screens/listener_flow/offline_library/data/downloaded_episode.dart';
import 'package:liste/screens/listener_flow/offline_library/data/offline_library_store.dart';
import 'package:liste/screens/listener_flow/offline_library/presentation/offline_library_state.dart';
import 'package:liste/screens/listener_flow/user_home_tab/data/models/popular_content_model.dart';

class OfflineLibraryCubit extends Cubit<OfflineLibraryState> {
  OfflineLibraryCubit(this._store) : super(OfflineLibraryState.initial()) {
    _dio = Dio(
      BaseOptions(
        connectTimeout: const Duration(seconds: 30),
        receiveTimeout: const Duration(minutes: 20),
        sendTimeout: const Duration(seconds: 30),
        followRedirects: true,
        maxRedirects: 5,
      ),
    );
    _ready = _init();
  }

  final OfflineLibraryStore _store;
  late final Dio _dio;
  late final Future<void> _ready;
  final Map<String, CancelToken> _cancels = {};

  Future<void> _init() async {
    await _store.init();
    await _reload();
  }

  Future<void> refresh() async {
    await _ready;
    await _reload();
  }

  Future<void> _reload() async {
    final items = _store.getAll();
    final kept = <DownloadedEpisode>[];
    for (final item in items) {
      final exists = await File(item.localPath).exists();
      if (exists) {
        kept.add(item);
      } else {
        await _store.delete(item.uuid);
      }
    }
    emit(state.copyWith(items: kept, ready: true));
  }

  bool canDownload(EpisodeModel episode) {
    if (episode.contentType == ContentType.youtube ||
        episode.contentType == ContentType.video) {
      return false;
    }
    final url = episode.mediaUrl.trim();
    return url.startsWith('http://') || url.startsWith('https://');
  }

  String? localFilePath(String uuid) {
    final item = state.itemFor(uuid);
    if (item == null) return null;
    if (!File(item.localPath).existsSync()) return null;
    return item.localPath;
  }

  String playbackUriFor(EpisodeModel episode) {
    final local = localFilePath(episode.uuid);
    if (local != null) return Uri.file(local).toString();
    return episode.mediaUrl;
  }

  bool atFreeLimit({required bool isPremium}) {
    if (isPremium) return false;
    return state.slotCount >= MonetizationConfig.freeOfflineDownloadLimit;
  }

  Future<bool> download(
    EpisodeModel episode, {
    bool isPremium = false,
  }) async {
    await _ready;
    if (!canDownload(episode)) return false;
    if (state.isDownloaded(episode.uuid) || state.isDownloading(episode.uuid)) {
      return state.isDownloaded(episode.uuid);
    }
    if (atFreeLimit(isPremium: isPremium)) return false;

    final uuid = episode.uuid;
    final mediaUrl = _downloadUrl(episode.mediaUrl, hq: isPremium);
    final ext = OfflineLibraryStore.extensionFromUrl(episode.mediaUrl);
    final destPath = _store.filePathFor(uuid, ext);
    final tempPath = '$destPath.part';
    final cancel = CancelToken();
    _cancels[uuid] = cancel;

    emit(
      state.copyWith(
        downloading: {...state.downloading, uuid},
        progress: {...state.progress, uuid: 0},
        failed: {...state.failed}..remove(uuid),
      ),
    );

    try {
      await _dio.download(
        mediaUrl,
        tempPath,
        cancelToken: cancel,
        onReceiveProgress: (received, total) {
          if (total <= 0 || isClosed) return;
          final p = (received / total).clamp(0.0, 1.0);
          final last = state.progress[uuid] ?? 0;
          if (p - last < 0.02 && p < 1) return;
          emit(state.copyWith(progress: {...state.progress, uuid: p}));
        },
      );

      final temp = File(tempPath);
      if (!await temp.exists()) {
        throw StateError('Download produced no file');
      }
      final dest = File(destPath);
      if (await dest.exists()) await dest.delete();
      await temp.rename(destPath);

      final bytes = await File(destPath).length();
      final saved = DownloadedEpisode(
        uuid: uuid,
        title: episode.title,
        description: episode.description,
        imageUrl: episode.imageUrl,
        remoteMediaUrl: episode.mediaUrl,
        localPath: destPath,
        downloadedAtMs: DateTime.now().millisecondsSinceEpoch,
        bytes: bytes,
        source: episode.source,
        userId: episode.userId,
        contentType: episode.contentType,
      );
      await _store.put(saved);

      final nextProgress = Map<String, double>.from(state.progress)
        ..remove(uuid);
      final nextDownloading = Set<String>.from(state.downloading)..remove(uuid);
      emit(
        state.copyWith(
          items: [saved, ...state.items.where((e) => e.uuid != uuid)],
          progress: nextProgress,
          downloading: nextDownloading,
        ),
      );
      return true;
    } on DioException catch (e) {
      await _cleanupPartial(tempPath);
      if (e.type == DioExceptionType.cancel || isClosed) {
        _finishDownload(uuid, failed: false);
        return false;
      }
      _finishDownload(uuid, failed: true);
      return false;
    } catch (_) {
      await _cleanupPartial(tempPath);
      _finishDownload(uuid, failed: true);
      return false;
    } finally {
      _cancels.remove(uuid);
    }
  }

  Future<void> cancel(String uuid) async {
    _cancels[uuid]?.cancel();
    _cancels.remove(uuid);
    _finishDownload(uuid, failed: false);
  }

  Future<void> remove(String uuid) async {
    await cancel(uuid);
    await _store.delete(uuid);
    emit(
      state.copyWith(items: state.items.where((e) => e.uuid != uuid).toList()),
    );
  }

  Future<void> clearAll() async {
    await _ready;
    for (final token in _cancels.values) {
      token.cancel();
    }
    _cancels.clear();
    await _store.clearAll();
    if (isClosed) return;
    emit(OfflineLibraryState.initial().copyWith(ready: true));
  }

  void _finishDownload(String uuid, {required bool failed}) {
    if (isClosed) return;
    final nextProgress = Map<String, double>.from(state.progress)..remove(uuid);
    final nextDownloading = Set<String>.from(state.downloading)..remove(uuid);
    final nextFailed = Set<String>.from(state.failed);
    if (failed) {
      nextFailed.add(uuid);
    } else {
      nextFailed.remove(uuid);
    }
    emit(
      state.copyWith(
        progress: nextProgress,
        downloading: nextDownloading,
        failed: nextFailed,
      ),
    );
  }

  String _downloadUrl(String url, {required bool hq}) {
    if (hq) return url;
    if (!url.contains('res.cloudinary.com') || !url.contains('/upload/')) {
      return url;
    }
    return url.replaceFirst('/upload/', '/upload/q_auto:eco,br_64k/');
  }

  Future<void> _cleanupPartial(String path) async {
    try {
      final file = File(path);
      if (await file.exists()) await file.delete();
    } catch (_) {}
  }

  @override
  Future<void> close() {
    for (final token in _cancels.values) {
      token.cancel();
    }
    _cancels.clear();
    _dio.close(force: true);
    return super.close();
  }
}
