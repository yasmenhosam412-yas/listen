import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:liste/core/utils/enums.dart';
import 'package:liste/screens/listener_flow/user_home_tab/data/models/popular_content_model.dart';
import 'package:shared_preferences/shared_preferences.dart';

class ShowWishlistItem {
  const ShowWishlistItem({
    required this.id,
    required this.uuid,
    required this.userId,
    required this.name,
    required this.imageUrl,
    required this.description,
    required this.genres,
    required this.savedAtMs,
    this.episodeCount = 0,
    this.rssFeedUrl = '',
  });

  final String id;
  final String uuid;
  final String userId;
  final String name;
  final String imageUrl;
  final String description;
  final List<String> genres;
  final int savedAtMs;
  final int episodeCount;
  final String rssFeedUrl;

  String get publisherId {
    final uid = userId.trim();
    if (uid.isNotEmpty) return uid;
    final seriesUuid = uuid.trim();
    if (seriesUuid.isNotEmpty) return seriesUuid;
    return id;
  }

  factory ShowWishlistItem.fromSeries(PodcastSeriesModel series) {
    var rss = '';
    var listable = 0;
    for (final episode in series.episodes) {
      final media = episode.mediaUrl.trim();
      if (rss.isEmpty &&
          media.isNotEmpty &&
          (episode.isRssPlaceholder ||
              EpisodeModel.looksLikeRssFeedUrl(media))) {
        rss = media;
      }
      if (episode.isListableEpisode) listable++;
    }
    return ShowWishlistItem(
      id: ShowWishlistStore.idFor(series),
      uuid: series.uuid.trim(),
      userId: (series.userId ?? '').trim(),
      name: series.name.trim(),
      imageUrl: series.imageUrl.trim(),
      description: series.description.trim(),
      genres: series.genres.where((g) => g.trim().isNotEmpty).toList(),
      savedAtMs: DateTime.now().millisecondsSinceEpoch,
      episodeCount: listable,
      rssFeedUrl: rss,
    );
  }

  factory ShowWishlistItem.fromMap(Map<String, dynamic> json) {
    return ShowWishlistItem(
      id: (json['id'] ?? '').toString(),
      uuid: (json['uuid'] ?? '').toString(),
      userId: (json['userId'] ?? '').toString(),
      name: (json['name'] ?? '').toString(),
      imageUrl: (json['imageUrl'] ?? '').toString(),
      description: (json['description'] ?? '').toString(),
      genres: (json['genres'] as List?)
              ?.map((e) => e.toString())
              .where((g) => g.trim().isNotEmpty)
              .toList() ??
          const [],
      savedAtMs: (json['savedAtMs'] as num?)?.toInt() ?? 0,
      episodeCount: (json['episodeCount'] as num?)?.toInt() ?? 0,
      rssFeedUrl: (json['rssFeedUrl'] ?? '').toString(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'uuid': uuid,
      'userId': userId,
      'name': name,
      'imageUrl': imageUrl,
      'description': description,
      'genres': genres,
      'savedAtMs': savedAtMs,
      'episodeCount': episodeCount,
      'rssFeedUrl': rssFeedUrl,
    };
  }

  PodcastSeriesModel toSeries() {
    final feed = rssFeedUrl.trim();
    final episodes = feed.isEmpty
        ? const <EpisodeModel>[]
        : [
            EpisodeModel(
              uuid: '${id}_rss',
              title: '',
              description: '',
              mediaUrl: feed,
              imageUrl: imageUrl,
              contentType: ContentType.rss,
              userId: publisherId,
              podcastName: name,
            ),
          ];
    return PodcastSeriesModel(
      uuid: uuid.isNotEmpty ? uuid : id,
      name: name,
      description: description,
      popularityRank: '0',
      imageUrl: imageUrl,
      episodes: episodes,
      genres: genres,
      userId: publisherId,
    );
  }

  ShowWishlistItem copyWith({
    String? id,
    String? uuid,
    String? userId,
    String? name,
    String? imageUrl,
    String? description,
    List<String>? genres,
    int? savedAtMs,
    int? episodeCount,
    String? rssFeedUrl,
  }) {
    return ShowWishlistItem(
      id: id ?? this.id,
      uuid: uuid ?? this.uuid,
      userId: userId ?? this.userId,
      name: name ?? this.name,
      imageUrl: imageUrl ?? this.imageUrl,
      description: description ?? this.description,
      genres: genres ?? this.genres,
      savedAtMs: savedAtMs ?? this.savedAtMs,
      episodeCount: episodeCount ?? this.episodeCount,
      rssFeedUrl: rssFeedUrl ?? this.rssFeedUrl,
    );
  }
}

class ShowWishlistStore {
  ShowWishlistStore._();

  static final ShowWishlistStore instance = ShowWishlistStore._();

  static const _prefsPrefix = 'rawi_show_wishlist_v1_';
  static const _firestoreCollection = 'show_wishlist';

  final ValueNotifier<List<ShowWishlistItem>> items =
      ValueNotifier<List<ShowWishlistItem>>(const []);

  bool _loaded = false;
  String _loadedForUid = '';
  Future<void>? _loading;

  static String idFor(PodcastSeriesModel series) {
    final uuid = series.uuid.trim();
    if (uuid.isNotEmpty) return uuid;
    final userId = (series.userId ?? '').trim();
    if (userId.isNotEmpty) return userId;
    return series.name.trim().toLowerCase();
  }

  static String _docId(String id) => id.replaceAll('/', '_');

  bool contains(String id) {
    if (id.isEmpty) return false;
    return items.value.any((item) => item.id == id);
  }

  bool containsSeries(PodcastSeriesModel series) => contains(idFor(series));

  Future<void> ensureLoaded() {
    final uid = FirebaseAuth.instance.currentUser?.uid ?? '';
    if (_loaded && _loadedForUid == uid) return Future.value();
    return _loading ??= _load(uid).whenComplete(() => _loading = null);
  }

  void resetMemory() {
    _loaded = false;
    _loadedForUid = '';
    _loading = null;
    items.value = const [];
  }

  Future<bool> toggle(PodcastSeriesModel series) async {
    await ensureLoaded();
    final item = ShowWishlistItem.fromSeries(series);
    if (item.id.isEmpty) return false;
    final exists = contains(item.id);
    if (exists) {
      await _remove(item.id);
      return false;
    }
    await _add(item);
    return true;
  }

  Future<void> remove(String id) async {
    await ensureLoaded();
    await _remove(id);
  }

  Future<void> _load(String uid) async {
    final local = await _readLocal(uid);
    _apply(local);
    _loaded = true;
    _loadedForUid = uid;

    if (uid.isEmpty) return;
    try {
      final snap = await FirebaseFirestore.instance
          .collection('users')
          .doc(uid)
          .collection(_firestoreCollection)
          .get();
      final remote = snap.docs
          .map((doc) {
            final data = Map<String, dynamic>.from(doc.data());
            data['id'] = (data['id'] ?? doc.id).toString();
            return ShowWishlistItem.fromMap(data);
          })
          .where((item) => item.id.isNotEmpty)
          .toList();
      final merged = _merge(local, remote);
      _apply(merged);
      await _writeLocal(uid, merged);
    } catch (_) {}
  }

  Future<void> _add(ShowWishlistItem item) async {
    final next = [item, ...items.value.where((e) => e.id != item.id)];
    _apply(next);
    final uid = FirebaseAuth.instance.currentUser?.uid ?? '';
    await _writeLocal(uid, next);
    if (uid.isEmpty) return;
    try {
      await FirebaseFirestore.instance
          .collection('users')
          .doc(uid)
          .collection(_firestoreCollection)
          .doc(_docId(item.id))
          .set(item.toMap());
    } catch (_) {}
  }

  Future<void> _remove(String id) async {
    final next = items.value.where((e) => e.id != id).toList();
    _apply(next);
    final uid = FirebaseAuth.instance.currentUser?.uid ?? '';
    await _writeLocal(uid, next);
    if (uid.isEmpty) return;
    try {
      await FirebaseFirestore.instance
          .collection('users')
          .doc(uid)
          .collection(_firestoreCollection)
          .doc(_docId(id))
          .delete();
    } catch (_) {}
  }

  void _apply(List<ShowWishlistItem> next) {
    final sorted = List<ShowWishlistItem>.from(next)
      ..sort((a, b) => b.savedAtMs.compareTo(a.savedAtMs));
    items.value = List<ShowWishlistItem>.unmodifiable(sorted);
  }

  List<ShowWishlistItem> _merge(
    List<ShowWishlistItem> local,
    List<ShowWishlistItem> remote,
  ) {
    final byId = <String, ShowWishlistItem>{};
    for (final item in [...local, ...remote]) {
      if (item.id.isEmpty) continue;
      final existing = byId[item.id];
      if (existing == null || item.savedAtMs >= existing.savedAtMs) {
        byId[item.id] = item;
      }
    }
    return byId.values.toList();
  }

  Future<List<ShowWishlistItem>> _readLocal(String uid) async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getStringList(_prefsPrefix + (uid.isEmpty ? 'anon' : uid));
    if (raw == null) return <ShowWishlistItem>[];
    return raw
        .map((s) {
          try {
            return ShowWishlistItem.fromMap(
              Map<String, dynamic>.from(jsonDecode(s) as Map),
            );
          } catch (_) {
            return null;
          }
        })
        .whereType<ShowWishlistItem>()
        .where((item) => item.id.isNotEmpty)
        .toList();
  }

  Future<void> _writeLocal(String uid, List<ShowWishlistItem> list) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(
      _prefsPrefix + (uid.isEmpty ? 'anon' : uid),
      list.map((item) => jsonEncode(item.toMap())).toList(),
    );
  }
}
