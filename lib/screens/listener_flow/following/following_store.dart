import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:liste/screens/listener_flow/following/following_topic_sync.dart';
import 'package:liste/screens/listener_flow/user_home_tab/data/models/popular_content_model.dart';
import 'package:liste/screens/listener_flow/wishlist/show_wishlist_store.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Followed talker channels — separate from Listen later ([ShowWishlistStore]).
class FollowingStore {
  FollowingStore._();

  static final FollowingStore instance = FollowingStore._();

  static const _prefsPrefix = 'rawi_following_v1_';
  static const _firestoreCollection = 'following';

  final ValueNotifier<List<ShowWishlistItem>> items =
      ValueNotifier<List<ShowWishlistItem>>(const []);

  bool _loaded = false;
  String _loadedForUid = '';
  Future<void>? _loading;

  static String idFor(PodcastSeriesModel series) {
    final userId = (series.userId ?? '').trim();
    if (userId.isNotEmpty) return userId;
    final uuid = series.uuid.trim();
    if (uuid.isNotEmpty) return uuid;
    return series.name.trim().toLowerCase();
  }

  static String _docId(String id) => id.replaceAll('/', '_');

  bool contains(String id) {
    if (id.isEmpty) return false;
    return items.value.any((item) => item.id == id);
  }

  bool containsSeries(PodcastSeriesModel series) => contains(idFor(series));

  bool containsPublisher(String publisherId) {
    final id = publisherId.trim();
    if (id.isEmpty) return false;
    return items.value.any(
      (item) => item.publisherId == id || item.userId == id || item.id == id,
    );
  }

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
    if (!FollowingTopicSync.isFollowablePublisher(series.userId)) {
      return false;
    }
    await ensureLoaded();
    final item = ShowWishlistItem.fromSeries(series).copyWithId(idFor(series));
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

  /// Persists a discovered RSS feed URL for a followed channel (no FCM change).
  Future<void> rememberRssFeedUrl(String id, String feedUrl) async {
    final trimmedId = id.trim();
    final url = feedUrl.trim();
    if (trimmedId.isEmpty || url.isEmpty) return;
    await ensureLoaded();
    final current = items.value;
    final index = current.indexWhere((item) => item.id == trimmedId);
    if (index < 0) return;
    final existing = current[index];
    if (existing.rssFeedUrl.trim() == url) return;

    final updated = existing.copyWith(rssFeedUrl: url);
    final next = [...current];
    next[index] = updated;
    _apply(next);
    final uid = FirebaseAuth.instance.currentUser?.uid ?? '';
    await _writeLocal(uid, next);
    if (uid.isEmpty) return;
    try {
      await FirebaseFirestore.instance
          .collection('users')
          .doc(uid)
          .collection(_firestoreCollection)
          .doc(_docId(trimmedId))
          .set(updated.toMap(), SetOptions(merge: true));
    } catch (_) {}
  }

  Future<void> _load(String uid) async {
    final local = await _readLocal(uid);
    _apply(local);
    _loaded = true;
    _loadedForUid = uid;

    if (uid.isEmpty) {
      await FollowingTopicSync.syncFromFollowing(local);
      return;
    }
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
      await FollowingTopicSync.syncFromFollowing(merged);
    } catch (_) {
      await FollowingTopicSync.syncFromFollowing(local);
    }
  }

  Future<void> _add(ShowWishlistItem item) async {
    final next = [item, ...items.value.where((e) => e.id != item.id)];
    _apply(next);
    final uid = FirebaseAuth.instance.currentUser?.uid ?? '';
    await _writeLocal(uid, next);
    if (FollowingTopicSync.isFollowablePublisher(item.userId)) {
      await FollowingTopicSync.onFollowed(item.userId);
    }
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
    ShowWishlistItem? removed;
    for (final item in items.value) {
      if (item.id == id) {
        removed = item;
        break;
      }
    }
    final next = items.value.where((e) => e.id != id).toList();
    _apply(next);
    if (removed != null &&
        FollowingTopicSync.isFollowablePublisher(removed.userId)) {
      await FollowingTopicSync.onUnfollowed(removed.userId);
    }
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

extension on ShowWishlistItem {
  ShowWishlistItem copyWithId(String newId) => copyWith(id: newId);
}
