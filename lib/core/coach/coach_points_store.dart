import 'dart:async';
import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:liste/screens/listener_flow/user_home_tab/data/listening_leaderboard_store.dart';
import 'package:shared_preferences/shared_preferences.dart';

enum CoachPointReason { listen, reflection, playlist, challenge }

class CoachPointsAward {
  const CoachPointsAward({
    required this.points,
    required this.total,
    required this.reason,
    required this.alreadyAwarded,
  });

  final int points;
  final int total;
  final CoachPointReason reason;
  final bool alreadyAwarded;

  bool get granted => !alreadyAwarded && points > 0;
}

/// Local + Firestore coach XP for listening and reflections.
class CoachPointsStore {
  static const listenPoints = 10;
  static const reflectionPoints = 25;
  static const playlistPoints = 50;
  static const challengePoints = 60;

  static const _totalKey = 'coach_points_total';
  static const _listenKey = 'coach_points_listen_ids';
  static const _reflectKey = 'coach_points_reflect_ids';
  static const _playlistKey = 'coach_points_playlist_ids';
  static const _challengeKey = 'coach_points_challenge_ids';

  Future<int> getTotal() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getInt(_totalKey) ?? 0;
  }

  Future<Set<String>> _ids(String key) async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(key);
    if (raw == null || raw.isEmpty) return {};
    try {
      return Set<String>.from(
        (jsonDecode(raw) as List).map((e) => e.toString()),
      );
    } catch (_) {
      return {};
    }
  }

  Future<void> _saveIds(String key, Set<String> ids) async {
    final prefs = await SharedPreferences.getInstance();
    final trimmed = ids.length > 400
        ? ids.toList().sublist(ids.length - 400).toSet()
        : ids;
    await prefs.setString(key, jsonEncode(trimmed.toList()));
  }

  Future<CoachPointsAward> awardListen(String episodeId) async {
    return _award(
      id: episodeId,
      reason: CoachPointReason.listen,
      amount: listenPoints,
      idsKey: _listenKey,
    );
  }

  Future<CoachPointsAward> awardReflection(String episodeId) async {
    return _award(
      id: episodeId,
      reason: CoachPointReason.reflection,
      amount: reflectionPoints,
      idsKey: _reflectKey,
    );
  }

  Future<CoachPointsAward> awardPlaylist(String playlistId) async {
    return _award(
      id: playlistId,
      reason: CoachPointReason.playlist,
      amount: playlistPoints,
      idsKey: _playlistKey,
    );
  }

  Future<CoachPointsAward> awardChallenge(
    String challengeId, {
    int? points,
  }) async {
    return _award(
      id: challengeId,
      reason: CoachPointReason.challenge,
      amount: points ?? challengePoints,
      idsKey: _challengeKey,
    );
  }

  Future<CoachPointsAward> _award({
    required String id,
    required CoachPointReason reason,
    required int amount,
    required String idsKey,
  }) async {
    final key = id.trim();
    final total = await getTotal();
    if (key.isEmpty) {
      return CoachPointsAward(
        points: 0,
        total: total,
        reason: reason,
        alreadyAwarded: true,
      );
    }

    final ids = await _ids(idsKey);
    if (ids.contains(key)) {
      return CoachPointsAward(
        points: 0,
        total: total,
        reason: reason,
        alreadyAwarded: true,
      );
    }

    ids.add(key);
    final next = total + amount;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_totalKey, next);
    await _saveIds(idsKey, ids);
    // Never block the UI on Firestore sync.
    unawaited(_syncRemote(next));

    return CoachPointsAward(
      points: amount,
      total: next,
      reason: reason,
      alreadyAwarded: false,
    );
  }

  Future<void> hydrateFromRemote() async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return;
    try {
      final doc = await FirebaseFirestore.instance
          .collection('users')
          .doc(uid)
          .get()
          .timeout(const Duration(seconds: 4));
      final remote = (doc.data()?['coachPoints'] as num?)?.toInt() ?? 0;
      final local = await getTotal();
      if (remote <= local) return;
      final prefs = await SharedPreferences.getInstance();
      await prefs.setInt(_totalKey, remote);
    } catch (_) {}
  }

  Future<void> _syncRemote(int total) async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return;
    try {
      await FirebaseFirestore.instance
          .collection('users')
          .doc(uid)
          .set(
            {'coachPoints': total},
            SetOptions(merge: true),
          )
          .timeout(const Duration(seconds: 6));
      unawaited(
        ListeningLeaderboardStore().syncMine(points: total),
      );
    } catch (_) {}
  }

  Future<void> clear() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_totalKey);
    await prefs.remove(_listenKey);
    await prefs.remove(_reflectKey);
    await prefs.remove(_playlistKey);
    await prefs.remove(_challengeKey);
  }
}
