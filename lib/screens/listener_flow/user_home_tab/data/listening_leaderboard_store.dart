import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class TopListenerEntry {
  const TopListenerEntry({
    required this.uid,
    required this.username,
    required this.image,
    required this.points,
  });

  final String uid;
  final String username;
  final String image;
  final int points;

  TopListenerEntry withProfile(String username, String image) {
    return TopListenerEntry(
      uid: uid,
      username: username,
      image: image,
      points: points,
    );
  }
}

class TopListenersBoard {
  const TopListenersBoard({
    required this.entries,
    this.me,
  });

  final List<TopListenerEntry> entries;
  final TopListenerEntry? me;
}

/// Leaderboard ranked by coach points (not episode completion count).
class ListeningLeaderboardStore {
  ListeningLeaderboardStore({FirebaseFirestore? firestore})
    : _firestore = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _firestore;

  static const int visibleLimit = 5;

  static TopListenersBoard? lastBoard;

  CollectionReference<Map<String, dynamic>> get _col =>
      _firestore.collection('listening_leaderboard');

  CollectionReference<Map<String, dynamic>> get _users =>
      _firestore.collection('users');

  /// Push the current user's coach points onto the public board.
  Future<void> syncMine({int? points}) async {
    final uid = FirebaseAuth.instance.currentUser?.uid ?? '';
    if (uid.isEmpty) return;

    try {
      final profile = await _profileFor(uid);
      final resolved = points ?? await _coachPointsFor(uid);
      if (resolved <= 0) {
        // Still upsert 0 so profile stays fresh if they drop off the board.
        await _upsertLeaderboard(
          TopListenerEntry(
            uid: uid,
            username: profile.$1,
            image: profile.$2,
            points: 0,
          ),
        );
        return;
      }
      await _upsertLeaderboard(
        TopListenerEntry(
          uid: uid,
          username: profile.$1,
          image: profile.$2,
          points: resolved,
        ),
      );
    } catch (_) {}
  }

  /// Kept for call sites that used to count listens — now syncs coach points.
  Future<void> recordCompletion(String uid, String episodeUuid) async {
    if (uid.isEmpty) return;
    await syncMine();
  }

  Future<TopListenersBoard> fetchBoard() async {
    final uid = FirebaseAuth.instance.currentUser?.uid ?? '';
    var entries = await _entriesFromLeaderboard();
    if (entries.length < visibleLimit) {
      entries = _merge(entries, await _entriesFromUsers());
    }

    final ranked = _ranked(entries);

    final needed = <String>{
      ...ranked.map((e) => e.uid),
      if (uid.isNotEmpty) uid,
    };
    final toHydrate = <String>{};
    for (final id in needed) {
      final e = _find([...ranked, ...entries], id);
      if (e == null || e.username == 'Listener' || e.image.trim().isEmpty) {
        toHydrate.add(id);
      }
    }
    final profiles = await _profilesFor(toHydrate);

    TopListenerEntry hydrate(TopListenerEntry e) {
      final p = profiles[e.uid];
      if (p == null) return e;
      return e.withProfile(p.$1, p.$2);
    }

    final top = ranked.map(hydrate).toList();

    TopListenerEntry? me;
    if (uid.isNotEmpty) {
      me = _find([...top, ...entries], uid);
      if (me != null) {
        me = hydrate(me);
      } else {
        final points = await _coachPointsFor(uid);
        if (points > 0) {
          final profile = profiles[uid] ?? await _profileFor(uid);
          me = TopListenerEntry(
            uid: uid,
            username: profile.$1,
            image: profile.$2,
            points: points,
          );
        }
      }
    }

    final board = TopListenersBoard(entries: top, me: me);
    lastBoard = board;
    return board;
  }

  Future<List<TopListenerEntry>> _entriesFromLeaderboard() async {
    try {
      final snap = await _col
          .orderBy('coachPoints', descending: true)
          .limit(20)
          .get();
      return snap.docs
          .map((doc) => _entryFromLeaderboard(doc.id, doc.data()))
          .whereType<TopListenerEntry>()
          .toList();
    } catch (_) {
      try {
        final snap = await _col.limit(40).get();
        final entries = snap.docs
            .map((doc) => _entryFromLeaderboard(doc.id, doc.data()))
            .whereType<TopListenerEntry>()
            .toList();
        entries.sort((a, b) => b.points.compareTo(a.points));
        return entries;
      } catch (_) {
        return const [];
      }
    }
  }

  Future<List<TopListenerEntry>> _entriesFromUsers() async {
    try {
      QuerySnapshot<Map<String, dynamic>> snap;
      try {
        snap = await _users
            .orderBy('coachPoints', descending: true)
            .limit(20)
            .get();
      } catch (_) {
        snap = await _users.limit(40).get();
      }
      final entries = <TopListenerEntry>[];
      for (final doc in snap.docs) {
        final entry = _entryFromUser(doc.id, doc.data());
        if (entry != null) entries.add(entry);
      }
      entries.sort((a, b) => b.points.compareTo(a.points));
      return entries;
    } catch (_) {
      return const [];
    }
  }

  TopListenerEntry? _entryFromUser(String id, Map<String, dynamic> data) {
    final points = _asInt(data['coachPoints'], 0);
    if (points <= 0) return null;
    final name = (data['username'] ?? '').toString().trim();
    return TopListenerEntry(
      uid: id,
      username: name.isNotEmpty ? name : 'Listener',
      image: (data['image'] ?? '').toString(),
      points: points,
    );
  }

  TopListenerEntry? _entryFromLeaderboard(
    String id,
    Map<String, dynamic> data,
  ) {
    final points = _asInt(
      data['coachPoints'],
      _asInt(data['points'], 0),
    );
    if (points <= 0) return null;
    final name = (data['username'] ?? '').toString().trim();
    return TopListenerEntry(
      uid: (data['uid'] ?? id).toString(),
      username: name.isNotEmpty ? name : 'Listener',
      image: (data['image'] ?? '').toString(),
      points: points,
    );
  }

  List<TopListenerEntry> _merge(
    List<TopListenerEntry> primary,
    List<TopListenerEntry> extra,
  ) {
    final byId = <String, TopListenerEntry>{};
    for (final e in extra) {
      byId[e.uid] = e;
    }
    for (final e in primary) {
      final prev = byId[e.uid];
      if (prev == null || e.points >= prev.points) {
        byId[e.uid] = e;
      }
    }
    return byId.values.toList();
  }

  List<TopListenerEntry> _ranked(List<TopListenerEntry> entries) {
    final ranked = entries.where((e) => e.points > 0).toList()
      ..sort((a, b) {
        final byScore = b.points.compareTo(a.points);
        if (byScore != 0) return byScore;
        return a.uid.compareTo(b.uid);
      });
    if (ranked.length <= visibleLimit) return ranked;
    return ranked.take(visibleLimit).toList();
  }

  TopListenerEntry? _find(List<TopListenerEntry> entries, String uid) {
    for (final e in entries) {
      if (e.uid == uid) return e;
    }
    return null;
  }

  Future<int> _coachPointsFor(String uid) async {
    try {
      final doc = await _users.doc(uid).get();
      return _asInt(doc.data()?['coachPoints'], 0);
    } catch (_) {
      return 0;
    }
  }

  Future<Map<String, (String, String)>> _profilesFor(Set<String> uids) async {
    final result = <String, (String, String)>{};
    if (uids.isEmpty) return result;
    final ids = uids.where((id) => id.isNotEmpty).toList();
    for (var i = 0; i < ids.length; i += 10) {
      final chunk = ids.sublist(i, i + 10 > ids.length ? ids.length : i + 10);
      try {
        final snap = await _users
            .where(FieldPath.documentId, whereIn: chunk)
            .get();
        for (final doc in snap.docs) {
          result[doc.id] = _nameAndImage(doc.id, doc.data());
        }
      } catch (_) {
        for (final id in chunk) {
          result[id] = await _profileFor(id);
        }
      }
    }
    for (final id in ids) {
      result.putIfAbsent(id, () => ('Listener', ''));
    }
    return result;
  }

  Future<void> _upsertLeaderboard(TopListenerEntry entry) async {
    final existing = await _col.doc(entry.uid).get();
    final prev = existing.data();
    if (prev != null &&
        prev['coachPoints'] == entry.points &&
        prev['username'] == entry.username &&
        prev['image'] == entry.image) {
      return;
    }
    await _col.doc(entry.uid).set({
      'uid': entry.uid,
      'username': entry.username,
      'image': entry.image,
      'coachPoints': entry.points,
      'points': entry.points,
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  int _asInt(dynamic value, int fallback) {
    if (value is num) return value.toInt();
    return int.tryParse('$value') ?? fallback;
  }

  Future<(String, String)> _profileFor(String uid) async {
    try {
      final doc = await _users.doc(uid).get();
      return _nameAndImage(uid, doc.data());
    } catch (_) {
      return _nameAndImage(uid, null);
    }
  }

  (String, String) _nameAndImage(String uid, Map<String, dynamic>? data) {
    var name = (data?['username'] ?? '').toString().trim();
    final image = (data?['image'] ?? '').toString();
    final auth = FirebaseAuth.instance.currentUser;
    if (name.isEmpty && auth?.uid == uid) {
      name = (auth?.displayName ?? '').trim();
      if (name.isEmpty) {
        final email = (auth?.email ?? '').trim();
        name = email.contains('@') ? email.split('@').first : '';
      }
    }
    if (name.isEmpty) {
      final email = (data?['email'] ?? '').toString().trim();
      name = email.contains('@') ? email.split('@').first : '';
    }
    if (name.isEmpty) name = 'Listener';
    return (name, image);
  }
}
