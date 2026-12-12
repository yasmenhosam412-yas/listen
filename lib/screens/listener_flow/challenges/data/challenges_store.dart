import 'dart:math';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:liste/screens/auth/data/models/user_model.dart';
import 'package:liste/screens/listener_flow/challenges/data/challenge_push.dart';
import 'package:liste/screens/listener_flow/challenges/data/listening_challenge.dart';
import 'package:uuid/uuid.dart';

class ChallengesStore {
  ChallengesStore({FirebaseFirestore? firestore})
      : _firestore = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _firestore;
  static const int maxOpen = 8;
  static const int freeMaxOpen = 2;

  CollectionReference<Map<String, dynamic>> get _col =>
      _firestore.collection('listening_challenges');

  CollectionReference<Map<String, dynamic>> get _users =>
      _firestore.collection('users');

  Stream<List<ListeningChallenge>> watchMine(String uid) {
    if (uid.isEmpty) return Stream.value(const []);
    return _col.where('participantIds', arrayContains: uid).snapshots().asyncMap(
      (snap) async {
        final items = snap.docs
            .map((doc) => ListeningChallenge.fromDoc(doc.id, doc.data()))
            .toList();
        for (final challenge in items) {
          await _resolveIfExpired(challenge);
        }
        items.sort((a, b) {
          final left = b.createdAt ?? DateTime.fromMillisecondsSinceEpoch(0);
          final right = a.createdAt ?? DateTime.fromMillisecondsSinceEpoch(0);
          return left.compareTo(right);
        });
        return items;
      },
    );
  }

  Future<List<UserModel>> searchListeners(String query) async {
    final uid = FirebaseAuth.instance.currentUser?.uid ?? '';
    final users = <UserModel>[];
    final seen = <String>{};
    try {
      QueryDocumentSnapshot<Map<String, dynamic>>? cursor;
      while (true) {
        Query<Map<String, dynamic>> page =
            _users.orderBy(FieldPath.documentId).limit(200);
        if (cursor != null) {
          page = page.startAfterDocument(cursor);
        }
        final snap = await page.get();
        if (snap.docs.isEmpty) break;
        for (final doc in snap.docs) {
          if (doc.id == uid || !seen.add(doc.id)) continue;
          final data = doc.data();
          final name = (data['username'] ?? '').toString().trim();
          final email = (data['email'] ?? '').toString().trim();
          final displayName = name.isNotEmpty
              ? name
              : (email.contains('@') ? email.split('@').first : 'User');
          users.add(
            UserModel(
              id: doc.id,
              username: displayName,
              email: email,
              image: (data['image'] ?? '').toString(),
              type: (data['type'] ?? '').toString(),
              listeningCategories: const [],
            ),
          );
        }
        cursor = snap.docs.last;
        if (snap.docs.length < 200) break;
      }
    } catch (_) {
      try {
        final snap = await _users.get();
        for (final doc in snap.docs) {
          if (doc.id == uid || !seen.add(doc.id)) continue;
          final data = doc.data();
          final name = (data['username'] ?? '').toString().trim();
          final email = (data['email'] ?? '').toString().trim();
          final displayName = name.isNotEmpty
              ? name
              : (email.contains('@') ? email.split('@').first : 'User');
          users.add(
            UserModel(
              id: doc.id,
              username: displayName,
              email: email,
              image: (data['image'] ?? '').toString(),
              type: (data['type'] ?? '').toString(),
              listeningCategories: const [],
            ),
          );
        }
      } catch (_) {
        return [];
      }
    }
    final q = query.trim().toLowerCase();
    final filtered = q.isEmpty
        ? users
        : users
            .where(
              (u) =>
                  u.username.toLowerCase().contains(q) ||
                  u.email.toLowerCase().contains(q),
            )
            .toList();
    filtered.sort(
      (a, b) => a.username.toLowerCase().compareTo(b.username.toLowerCase()),
    );
    return filtered;
  }

  Future<ListeningChallenge> create({
    required UserModel host,
    required UserModel opponent,
    required int target,
    required int durationHours,
    int maxOpen = ChallengesStore.freeMaxOpen,
    String theme = 'classic',
  }) async {
    final uid = host.id;
    if (uid.isEmpty || opponent.id.isEmpty || uid == opponent.id) {
      throw StateError('invalid_opponent');
    }

    final existing = await _col.where('participantIds', arrayContains: uid).get();
    final open = existing.docs.map(
      (d) => ListeningChallenge.fromDoc(d.id, d.data()),
    );
    final openCount = open
        .where(
          (c) =>
              c.status == ChallengeStatus.pending ||
              c.status == ChallengeStatus.active,
        )
        .length;
    if (openCount >= maxOpen) {
      throw StateError('challenge_limit');
    }
    final already = open.any(
      (c) =>
          (c.status == ChallengeStatus.pending ||
              c.status == ChallengeStatus.active) &&
          (c.hostId == opponent.id || c.opponentId == opponent.id),
    );
    if (already) {
      throw StateError('challenge_already_open');
    }

    final id = const Uuid().v4();
    final now = DateTime.now();
    await _col.doc(id).set({
      'hostId': host.id,
      'hostName': host.username,
      'hostImage': host.image,
      'opponentId': opponent.id,
      'opponentName': opponent.username,
      'opponentImage': opponent.image,
      'target': target,
      'durationHours': durationHours,
      'hostScore': 0,
      'opponentScore': 0,
      'hostEpisodeIds': <String>[],
      'opponentEpisodeIds': <String>[],
      'status': ChallengeStatus.pending.name,
      'winnerId': '',
      'participantIds': [host.id, opponent.id],
      'createdAt': Timestamp.fromDate(now),
      'theme': theme,
    });
    return ListeningChallenge.fromDoc(id, {
      'hostId': host.id,
      'hostName': host.username,
      'hostImage': host.image,
      'opponentId': opponent.id,
      'opponentName': opponent.username,
      'opponentImage': opponent.image,
      'target': target,
      'durationHours': durationHours,
      'hostScore': 0,
      'opponentScore': 0,
      'status': ChallengeStatus.pending.name,
      'winnerId': '',
      'participantIds': [host.id, opponent.id],
      'createdAt': Timestamp.fromDate(now),
    });
  }

  Future<void> accept(String challengeId) async {
    final uid = FirebaseAuth.instance.currentUser?.uid ?? '';
    await _firestore.runTransaction((tx) async {
      final ref = _col.doc(challengeId);
      final snap = await tx.get(ref);
      final data = snap.data();
      if (data == null) return;
      if (data['opponentId'] != uid) return;
      if (data['status'] != ChallengeStatus.pending.name) return;
      final hours = (data['durationHours'] is num)
          ? (data['durationHours'] as num).toInt()
          : 72;
      final now = DateTime.now();
      tx.update(ref, {
        'status': ChallengeStatus.active.name,
        'startedAt': Timestamp.fromDate(now),
        'endsAt': Timestamp.fromDate(now.add(Duration(hours: hours))),
      });
    });
  }

  Future<void> decline(String challengeId) async {
    final uid = FirebaseAuth.instance.currentUser?.uid ?? '';
    await _col.doc(challengeId).update({
      'status': ChallengeStatus.declined.name,
      'resolvedBy': uid,
    });
  }

  Future<void> cancel(String challengeId) async {
    final uid = FirebaseAuth.instance.currentUser?.uid ?? '';
    await _col.doc(challengeId).update({
      'status': ChallengeStatus.cancelled.name,
      'resolvedBy': uid,
    });
  }

  Future<List<String>> recordCompletion(String uid, String episodeUuid) async {
    if (uid.isEmpty || episodeUuid.isEmpty) return const [];
    QuerySnapshot<Map<String, dynamic>> snap;
    try {
      snap = await _col.where('participantIds', arrayContains: uid).get();
    } catch (_) {
      return const [];
    }
    final wonIds = <String>[];
    for (final doc in snap.docs) {
      var shouldNotify = false;
      var recipientId = '';
      var winnerId = '';
      var actorName = '';
      try {
        await _firestore.runTransaction((tx) async {
          shouldNotify = false;
          recipientId = '';
          winnerId = '';
          actorName = '';
          final fresh = await tx.get(doc.reference);
          final data = fresh.data();
          if (data == null) return;
          if (data['status'] != ChallengeStatus.active.name) return;

          final endsAt = ListeningChallenge.parseDate(data['endsAt']);
          if (endsAt != null && !endsAt.isAfter(DateTime.now())) {
            winnerId = _applyExpiry(tx, doc.reference, data);
            shouldNotify = true;
            recipientId = uid == data['hostId']
                ? (data['opponentId']?.toString() ?? '')
                : (data['hostId']?.toString() ?? '');
            actorName = uid == data['hostId']
                ? (data['hostName']?.toString() ?? '')
                : (data['opponentName']?.toString() ?? '');
            return;
          }

          final isHost = data['hostId']?.toString() == uid;
          if (!isHost && data['opponentId']?.toString() != uid) return;
          final key = isHost ? 'hostEpisodeIds' : 'opponentEpisodeIds';
          final scoreKey = isHost ? 'hostScore' : 'opponentScore';
          final ids = List<String>.from(
            (data[key] as List?)?.map((e) => e.toString()) ?? const [],
          );
          if (ids.contains(episodeUuid)) return;
          ids.add(episodeUuid);
          final score = ids.length;
          final target = (data['target'] is num)
              ? (data['target'] as num).toInt()
              : 5;
          final update = <String, dynamic>{key: ids, scoreKey: score};
          if (score >= target) {
            update['status'] = ChallengeStatus.completed.name;
            update['winnerId'] = uid;
            shouldNotify = true;
            winnerId = uid;
            recipientId = isHost
                ? (data['opponentId']?.toString() ?? '')
                : (data['hostId']?.toString() ?? '');
            actorName = isHost
                ? (data['hostName']?.toString() ?? '')
                : (data['opponentName']?.toString() ?? '');
          }
          tx.update(doc.reference, update);
        });
      } catch (_) {}
      if (shouldNotify && recipientId.isNotEmpty) {
        pushChallengeCompleted(
          recipientId: recipientId,
          challengeId: doc.id,
          winnerId: winnerId,
          rivalName: actorName,
        );
      }
      if (winnerId == uid && winnerId.isNotEmpty) {
        wonIds.add(doc.id);
      }
    }
    return wonIds;
  }

  Future<void> _resolveIfExpired(ListeningChallenge challenge) async {
    if (challenge.status != ChallengeStatus.active) return;
    final end = challenge.endsAt;
    if (end == null || end.isAfter(DateTime.now())) return;
    var shouldNotify = false;
    var recipientId = '';
    var winnerId = '';
    var actorName = '';
    final uid = FirebaseAuth.instance.currentUser?.uid ?? '';
    try {
      await _firestore.runTransaction((tx) async {
        shouldNotify = false;
        recipientId = '';
        winnerId = '';
        actorName = '';
        final ref = _col.doc(challenge.id);
        final snap = await tx.get(ref);
        final data = snap.data();
        if (data == null) return;
        if (data['status'] != ChallengeStatus.active.name) return;
        winnerId = _applyExpiry(tx, ref, data);
        shouldNotify = true;
        recipientId = uid == data['hostId']
            ? (data['opponentId']?.toString() ?? '')
            : (data['hostId']?.toString() ?? '');
        actorName = uid == data['hostId']
            ? (data['hostName']?.toString() ?? '')
            : (data['opponentName']?.toString() ?? '');
      });
    } catch (_) {}
    if (shouldNotify && recipientId.isNotEmpty && recipientId != uid) {
      pushChallengeCompleted(
        recipientId: recipientId,
        challengeId: challenge.id,
        winnerId: winnerId,
        rivalName: actorName,
      );
    }
  }

  /// Today's head-to-head for the signed-in listener.
  ///
  /// Each person gets one active daily match. Opening the app pairs them
  /// with another listener who does not already have today's match.
  Future<void> ensureDailyHeadToHead() async {
    final uid = FirebaseAuth.instance.currentUser?.uid ?? '';
    if (uid.isEmpty) return;

    final now = DateTime.now().toUtc();
    final dayKey =
        '${now.year.toString().padLeft(4, '0')}-'
        '${now.month.toString().padLeft(2, '0')}-'
        '${now.day.toString().padLeft(2, '0')}';
    final myLock = _dailyLock(uid, dayKey);

    try {
      final lock = await myLock.get();
      if (lock.exists) return;
      final mine = await _col
          .where('participantIds', arrayContains: uid)
          .limit(20)
          .get();
      final alreadyActive = mine.docs.any((doc) {
        final data = doc.data();
        return data['daily'] == true &&
            data['status'] == ChallengeStatus.active.name;
      });
      if (alreadyActive) return;
    } catch (_) {
      return;
    }

    final me = await _dailyUser(uid);
    if (me == null) return;
    final candidates = await _sampleListeners(exclude: uid);
    if (candidates.isEmpty) return;

    const targets = [3, 5, 7];
    const themes = ['classic', 'gold', 'night'];
    final rng = Random();
    final target = targets[rng.nextInt(targets.length)];
    const durationHours = 24;
    final theme = themes[rng.nextInt(themes.length)];

    for (final opponent in candidates.take(5)) {
      final theirLock = _dailyLock(opponent.id, dayKey);
      final id = const Uuid().v4();
      final started = DateTime.now();
      final ends = started.add(const Duration(hours: durationHours));
      String? createdId;
      try {
        createdId = await _firestore.runTransaction<String?>((tx) async {
          final mineSnap = await tx.get(myLock);
          if (mineSnap.exists) return null;
          final theirsSnap = await tx.get(theirLock);
          if (theirsSnap.exists) return 'taken';
          tx.set(_col.doc(id), {
            'hostId': me.id,
            'hostName': me.name,
            'hostImage': me.image,
            'opponentId': opponent.id,
            'opponentName': opponent.name,
            'opponentImage': opponent.image,
            'target': target,
            'durationHours': durationHours,
            'hostScore': 0,
            'opponentScore': 0,
            'hostEpisodeIds': <String>[],
            'opponentEpisodeIds': <String>[],
            'status': ChallengeStatus.active.name,
            'winnerId': '',
            'participantIds': [me.id, opponent.id],
            'createdAt': Timestamp.fromDate(started),
            'startedAt': Timestamp.fromDate(started),
            'endsAt': Timestamp.fromDate(ends),
            'theme': theme,
            'daily': true,
            'dayKey': dayKey,
          });
          final stamp = {
            'challengeId': id,
            'dayKey': dayKey,
            'createdAt': FieldValue.serverTimestamp(),
          };
          tx.set(myLock, stamp);
          tx.set(theirLock, stamp);
          return id;
        });
      } catch (_) {
        return;
      }
      if (createdId == null) return;
      if (createdId == 'taken') continue;
      pushDailyHeadToHead(
        challengeId: createdId,
        hostId: me.id,
        hostName: me.name,
        opponentId: opponent.id,
        opponentName: opponent.name,
        target: target,
        durationHours: durationHours,
      );
      return;
    }
  }

  DocumentReference<Map<String, dynamic>> _dailyLock(String uid, String dayKey) {
    return _firestore.collection('daily_head_to_head').doc('${uid}_$dayKey');
  }

  Future<_DailyUser?> _dailyUser(String uid) async {
    try {
      final doc = await _users.doc(uid).get();
      final data = doc.data();
      if (data == null) return null;
      return _userFromDoc(uid, data);
    } catch (_) {
      return null;
    }
  }

  Future<List<_DailyUser>> _sampleListeners({required String exclude}) async {
    final alphabet = '0123456789abcdef';
    final rng = Random();
    final seed = List.generate(
      8,
      (_) => alphabet[rng.nextInt(alphabet.length)],
    ).join();

    QuerySnapshot<Map<String, dynamic>> snap;
    try {
      snap = await _users
          .orderBy(FieldPath.documentId)
          .startAt([seed])
          .limit(40)
          .get();
      if (snap.docs.length < 2) {
        snap = await _users.orderBy(FieldPath.documentId).limit(40).get();
      }
    } catch (_) {
      return const [];
    }

    final users = <_DailyUser>[];
    final seen = <String>{};
    for (final doc in snap.docs) {
      if (doc.id == exclude || !seen.add(doc.id)) continue;
      final user = _userFromDoc(doc.id, doc.data());
      if (user == null) continue;
      users.add(user);
    }
    users.shuffle(rng);
    return users;
  }

  _DailyUser? _userFromDoc(String id, Map<String, dynamic> data) {
    final name = (data['username'] ?? '').toString().trim();
    final email = (data['email'] ?? '').toString().trim();
    final displayName = name.isNotEmpty
        ? name
        : (email.contains('@') ? email.split('@').first : '');
    if (displayName.isEmpty) return null;
    return _DailyUser(
      id: id,
      name: displayName,
      image: (data['image'] ?? '').toString(),
    );
  }

  String _applyExpiry(
    Transaction tx,
    DocumentReference<Map<String, dynamic>> ref,
    Map<String, dynamic> data,
  ) {
    final host = (data['hostScore'] is num)
        ? (data['hostScore'] as num).toInt()
        : 0;
    final opponent = (data['opponentScore'] is num)
        ? (data['opponentScore'] as num).toInt()
        : 0;
    String winner = '';
    if (host > opponent) winner = data['hostId']?.toString() ?? '';
    if (opponent > host) winner = data['opponentId']?.toString() ?? '';
    tx.update(ref, {
      'status': ChallengeStatus.completed.name,
      'winnerId': winner,
    });
    return winner;
  }
}

class _DailyUser {
  const _DailyUser({
    required this.id,
    required this.name,
    required this.image,
  });

  final String id;
  final String name;
  final String image;
}
