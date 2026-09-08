import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

class ListenerNote {
  const ListenerNote({
    required this.episodeId,
    required this.body,
    required this.updatedAtMs,
    this.episodeTitle = '',
    this.mediaUrl = '',
    this.imageUrl = '',
    this.source = '',
    this.podcastName = '',
  });

  final String episodeId;
  final String body;
  final int updatedAtMs;
  final String episodeTitle;
  final String mediaUrl;
  final String imageUrl;
  final String source;
  final String podcastName;

  Map<String, dynamic> toMap() => {
        'episodeId': episodeId,
        'body': body,
        'updatedAtMs': updatedAtMs,
        'episodeTitle': episodeTitle,
        'mediaUrl': mediaUrl,
        'imageUrl': imageUrl,
        'source': source,
        'podcastName': podcastName,
      };

  factory ListenerNote.fromMap(Map<String, dynamic> map) {
    return ListenerNote(
      episodeId: map['episodeId']?.toString() ?? '',
      body: map['body']?.toString() ?? '',
      updatedAtMs: (map['updatedAtMs'] as num?)?.toInt() ?? 0,
      episodeTitle: map['episodeTitle']?.toString() ?? '',
      mediaUrl: map['mediaUrl']?.toString() ?? '',
      imageUrl: map['imageUrl']?.toString() ?? '',
      source: map['source']?.toString() ?? '',
      podcastName: map['podcastName']?.toString() ?? '',
    );
  }
}

class ListenerNotesStore {
  static const _key = 'rawi_listener_notes';

  Future<ListenerNote?> get(String episodeId) async {
    final all = await _all();
    return all[episodeId];
  }

  Future<List<ListenerNote>> listAll() async {
    final all = await _all();
    final items = all.values.toList()
      ..sort((a, b) => b.updatedAtMs.compareTo(a.updatedAtMs));
    return items;
  }

  Future<void> delete(String episodeId) async {
    final all = await _all();
    all.remove(episodeId);
    await _save(all);
  }

  Future<void> save(
    String episodeId,
    String body, {
    String episodeTitle = '',
    String mediaUrl = '',
    String imageUrl = '',
    String source = '',
    String podcastName = '',
  }) async {
    final all = await _all();
    final trimmed = body.trim();
    if (trimmed.isEmpty) {
      all.remove(episodeId);
    } else {
      final existing = all[episodeId];
      all[episodeId] = ListenerNote(
        episodeId: episodeId,
        body: trimmed,
        updatedAtMs: DateTime.now().millisecondsSinceEpoch,
        episodeTitle: episodeTitle.trim().isNotEmpty
            ? episodeTitle
            : (existing?.episodeTitle ?? ''),
        mediaUrl: mediaUrl.trim().isNotEmpty
            ? mediaUrl
            : (existing?.mediaUrl ?? ''),
        imageUrl: imageUrl.trim().isNotEmpty
            ? imageUrl
            : (existing?.imageUrl ?? ''),
        source: source.trim().isNotEmpty ? source : (existing?.source ?? ''),
        podcastName: podcastName.trim().isNotEmpty
            ? podcastName
            : (existing?.podcastName ?? ''),
      );
    }
    await _save(all);
  }

  Future<Map<String, ListenerNote>> _all() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_key);
    if (raw == null || raw.isEmpty) return {};
    try {
      final map = jsonDecode(raw) as Map;
      return map.map(
        (key, value) => MapEntry(
          key.toString(),
          ListenerNote.fromMap(Map<String, dynamic>.from(value as Map)),
        ),
      );
    } catch (_) {
      return {};
    }
  }

  Future<void> _save(Map<String, ListenerNote> all) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _key,
      jsonEncode(all.map((k, v) => MapEntry(k, v.toMap()))),
    );
  }
}

class TimestampedNote {
  const TimestampedNote({
    required this.episodeId,
    required this.positionMs,
    required this.body,
    required this.createdAtMs,
    this.episodeTitle = '',
    this.mediaUrl = '',
    this.imageUrl = '',
    this.source = '',
    this.podcastName = '',
  });

  final String episodeId;
  final int positionMs;
  final String body;
  final int createdAtMs;
  final String episodeTitle;
  final String mediaUrl;
  final String imageUrl;
  final String source;
  final String podcastName;

  Map<String, dynamic> toMap() => {
        'episodeId': episodeId,
        'positionMs': positionMs,
        'body': body,
        'createdAtMs': createdAtMs,
        'episodeTitle': episodeTitle,
        'mediaUrl': mediaUrl,
        'imageUrl': imageUrl,
        'source': source,
        'podcastName': podcastName,
      };

  factory TimestampedNote.fromMap(Map<String, dynamic> map) {
    return TimestampedNote(
      episodeId: map['episodeId']?.toString() ?? '',
      positionMs: (map['positionMs'] as num?)?.toInt() ?? 0,
      body: map['body']?.toString() ?? '',
      createdAtMs: (map['createdAtMs'] as num?)?.toInt() ?? 0,
      episodeTitle: map['episodeTitle']?.toString() ?? '',
      mediaUrl: map['mediaUrl']?.toString() ?? '',
      imageUrl: map['imageUrl']?.toString() ?? '',
      source: map['source']?.toString() ?? '',
      podcastName: map['podcastName']?.toString() ?? '',
    );
  }
}

class TimestampedNotesStore {
  static const _key = 'rawi_listener_timed_notes';

  Future<List<TimestampedNote>> forEpisode(String episodeId) async {
    final all = await _all();
    final items = all.where((n) => n.episodeId == episodeId).toList()
      ..sort((a, b) => a.positionMs.compareTo(b.positionMs));
    return items;
  }

  Future<List<TimestampedNote>> listAll() async {
    final items = await _all();
    items.sort((a, b) => b.createdAtMs.compareTo(a.createdAtMs));
    return items;
  }

  Future<void> add(TimestampedNote note) async {
    final all = await _all();
    all.add(note);
    await _save(all);
  }

  Future<void> remove(TimestampedNote note) async {
    final all = await _all();
    all.removeWhere(
      (n) =>
          n.episodeId == note.episodeId &&
          n.positionMs == note.positionMs &&
          n.createdAtMs == note.createdAtMs,
    );
    await _save(all);
  }

  Future<List<TimestampedNote>> _all() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getStringList(_key) ?? const [];
    return raw
        .map((s) {
          try {
            return TimestampedNote.fromMap(
              Map<String, dynamic>.from(jsonDecode(s) as Map),
            );
          } catch (_) {
            return null;
          }
        })
        .whereType<TimestampedNote>()
        .toList();
  }

  Future<void> _save(List<TimestampedNote> all) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(
      _key,
      all.map((n) => jsonEncode(n.toMap())).toList(),
    );
  }
}

class ChapterMark {
  const ChapterMark({
    required this.episodeId,
    required this.positionMs,
    required this.label,
    this.episodeTitle = '',
    this.mediaUrl = '',
    this.imageUrl = '',
    this.source = '',
    this.podcastName = '',
  });

  final String episodeId;
  final int positionMs;
  final String label;
  final String episodeTitle;
  final String mediaUrl;
  final String imageUrl;
  final String source;
  final String podcastName;

  Map<String, dynamic> toMap() => {
        'episodeId': episodeId,
        'positionMs': positionMs,
        'label': label,
        'episodeTitle': episodeTitle,
        'mediaUrl': mediaUrl,
        'imageUrl': imageUrl,
        'source': source,
        'podcastName': podcastName,
      };

  factory ChapterMark.fromMap(Map<String, dynamic> map) {
    return ChapterMark(
      episodeId: map['episodeId']?.toString() ?? '',
      positionMs: (map['positionMs'] as num?)?.toInt() ?? 0,
      label: map['label']?.toString() ?? '',
      episodeTitle: map['episodeTitle']?.toString() ?? '',
      mediaUrl: map['mediaUrl']?.toString() ?? '',
      imageUrl: map['imageUrl']?.toString() ?? '',
      source: map['source']?.toString() ?? '',
      podcastName: map['podcastName']?.toString() ?? '',
    );
  }
}

class ChapterMarksStore {
  static const _key = 'rawi_chapter_marks';

  Future<List<ChapterMark>> forEpisode(String episodeId) async {
    final all = await _all();
    final items = all.where((m) => m.episodeId == episodeId).toList()
      ..sort((a, b) => a.positionMs.compareTo(b.positionMs));
    return items;
  }

  Future<List<ChapterMark>> listAll() async {
    final items = await _all();
    items.sort((a, b) {
      final title = a.episodeTitle.compareTo(b.episodeTitle);
      if (title != 0) return title;
      return a.positionMs.compareTo(b.positionMs);
    });
    return items;
  }

  Future<void> add(ChapterMark mark) async {
    final all = await _all();
    all.add(mark);
    await _save(all);
  }

  Future<void> remove(ChapterMark mark) async {
    final all = await _all();
    all.removeWhere(
      (m) =>
          m.episodeId == mark.episodeId &&
          m.positionMs == mark.positionMs &&
          m.label == mark.label,
    );
    await _save(all);
  }

  Future<List<ChapterMark>> _all() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getStringList(_key) ?? const [];
    return raw
        .map((s) {
          try {
            return ChapterMark.fromMap(
              Map<String, dynamic>.from(jsonDecode(s) as Map),
            );
          } catch (_) {
            return null;
          }
        })
        .whereType<ChapterMark>()
        .toList();
  }

  Future<void> _save(List<ChapterMark> all) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(
      _key,
      all.map((m) => jsonEncode(m.toMap())).toList(),
    );
  }
}
