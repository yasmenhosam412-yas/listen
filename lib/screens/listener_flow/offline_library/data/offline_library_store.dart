import 'dart:io';

import 'package:hive/hive.dart';
import 'package:path_provider/path_provider.dart';
import 'package:liste/screens/listener_flow/offline_library/data/downloaded_episode.dart';

class OfflineLibraryStore {
  static const boxName = 'offline_library';

  Box? _box;
  Directory? _audioDir;

  Future<void> init() async {
    _box ??= await Hive.openBox(boxName);
    final docs = await getApplicationDocumentsDirectory();
    _audioDir = Directory('${docs.path}/offline_audio');
    if (!await _audioDir!.exists()) {
      await _audioDir!.create(recursive: true);
    }
  }

  Directory get audioDir {
    final dir = _audioDir;
    if (dir == null) {
      throw StateError('OfflineLibraryStore.init() was not called');
    }
    return dir;
  }

  List<DownloadedEpisode> getAll() {
    final box = _box;
    if (box == null) return const [];
    final items = <DownloadedEpisode>[];
    for (final value in box.values) {
      if (value is Map) {
        items.add(DownloadedEpisode.fromMap(value));
      }
    }
    items.sort((a, b) => b.downloadedAtMs.compareTo(a.downloadedAtMs));
    return items;
  }

  DownloadedEpisode? get(String uuid) {
    final raw = _box?.get(uuid);
    if (raw is Map) return DownloadedEpisode.fromMap(raw);
    return null;
  }

  Future<void> put(DownloadedEpisode episode) async {
    await _box?.put(episode.uuid, episode.toMap());
  }

  Future<void> delete(String uuid) async {
    final existing = get(uuid);
    await _box?.delete(uuid);
    if (existing != null) {
      await _deleteFile(existing.localPath);
    }
  }

  Future<void> clearAll() async {
    await init();
    final items = getAll();
    for (final item in items) {
      await _deleteFile(item.localPath);
    }
    await _box?.clear();
    try {
      if (_audioDir != null && await _audioDir!.exists()) {
        await _audioDir!.delete(recursive: true);
        await _audioDir!.create(recursive: true);
      }
    } catch (_) {}
  }

  Future<void> _deleteFile(String path) async {
    try {
      final file = File(path);
      if (await file.exists()) await file.delete();
    } catch (_) {}
  }

  String filePathFor(String uuid, String extension) {
    final safe = uuid.replaceAll(RegExp(r'[^a-zA-Z0-9._-]'), '_');
    return '${audioDir.path}/$safe.$extension';
  }

  static String extensionFromUrl(String url) {
    final path = Uri.tryParse(url)?.path ?? '';
    final ext = path.split('.').last.toLowerCase();
    const allowed = {'mp3', 'm4a', 'aac', 'wav', 'ogg', 'opus', 'mp4', 'm4b'};
    if (allowed.contains(ext)) return ext;
    return 'mp3';
  }
}
