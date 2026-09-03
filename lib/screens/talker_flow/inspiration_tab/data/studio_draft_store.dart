import 'dart:io';

import 'package:hive/hive.dart';
import 'package:path_provider/path_provider.dart';
import 'package:liste/screens/talker_flow/inspiration_tab/data/studio_draft.dart';

class StudioDraftStore {
  static const boxName = 'studio_drafts';
  static const _maxDrafts = 20;

  Box? _box;
  Directory? _dir;

  Future<void> init() async {
    _box ??= await Hive.openBox(boxName);
    final docs = await getApplicationDocumentsDirectory();
    _dir = Directory('${docs.path}/studio_drafts');
    if (!await _dir!.exists()) {
      await _dir!.create(recursive: true);
    }
    await _pruneMissingFiles();
  }

  List<StudioDraft> getAll() {
    final box = _box;
    if (box == null) return const [];
    final items = <StudioDraft>[];
    for (final value in box.values) {
      if (value is Map) {
        items.add(StudioDraft.fromMap(value));
      }
    }
    items.sort((a, b) => b.createdAtMs.compareTo(a.createdAtMs));
    return items;
  }

  Future<StudioDraft> save({
    required String id,
    required String sourcePath,
    required String title,
    required String notes,
    required int durationSeconds,
    List<String> effects = const [],
    int? createdAtMs,
  }) async {
    await init();
    final dest = File('${_dir!.path}/$id.m4a');
    final source = File(sourcePath);
    if (source.path != dest.path && await source.exists()) {
      await source.copy(dest.path);
    }
    final draft = StudioDraft(
      id: id,
      path: dest.path,
      title: title,
      notes: notes,
      durationSeconds: durationSeconds,
      createdAtMs: createdAtMs ?? DateTime.now().millisecondsSinceEpoch,
      effects: effects,
    );
    await _box!.put(id, draft.toMap());
    await _trimOldest();
    return draft;
  }

  Future<void> delete(String id) async {
    await init();
    final existing = _box?.get(id);
    await _box?.delete(id);
    if (existing is Map) {
      final path = (existing['path'] ?? '').toString();
      if (path.isNotEmpty) {
        try {
          final file = File(path);
          if (await file.exists()) await file.delete();
        } catch (_) {}
      }
    }
  }

  Future<void> _trimOldest() async {
    final items = getAll();
    if (items.length <= _maxDrafts) return;
    for (final extra in items.skip(_maxDrafts)) {
      await delete(extra.id);
    }
  }

  Future<void> _pruneMissingFiles() async {
    for (final draft in getAll()) {
      try {
        if (!await File(draft.path).exists()) {
          await _box?.delete(draft.id);
        }
      } catch (_) {}
    }
  }
}
