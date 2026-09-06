import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

enum TopListenersPeriod { today, threeDays, week }

class TopListenerEntry {
  const TopListenerEntry({
    required this.uid,
    required this.username,
    required this.image,
    required this.todayCount,
    required this.threeDayCount,
    required this.weekCount,
  });

  final String uid;
  final String username;
  final String image;
  final int todayCount;
  final int threeDayCount;
  final int weekCount;

  int scoreFor(TopListenersPeriod period) {
    switch (period) {
      case TopListenersPeriod.today:
        return todayCount;
      case TopListenersPeriod.threeDays:
        return threeDayCount;
      case TopListenersPeriod.week:
        return weekCount;
    }
  }

  TopListenerEntry withProfile(String username, String image) {
    return TopListenerEntry(
      uid: uid,
      username: username,
      image: image,
      todayCount: todayCount,
      threeDayCount: threeDayCount,
      weekCount: weekCount,
    );
  }
}

class TopListenersBoard {
  const TopListenersBoard({
    required this.today,
    required this.threeDays,
    required this.week,
    this.me,
  });

  final List<TopListenerEntry> today;
  final List<TopListenerEntry> threeDays;
  final List<TopListenerEntry> week;
  final TopListenerEntry? me;

  List<TopListenerEntry> forPeriod(TopListenersPeriod period) {
    switch (period) {
      case TopListenersPeriod.today:
        return today;
      case TopListenersPeriod.threeDays:
        return threeDays;
      case TopListenersPeriod.week:
        return week;
    }
  }
}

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

  CollectionReference<Map<String, dynamic>> get _completed =>
      _firestore.collection('completed');

  static String dayKey(DateTime date) {
    final y = date.year;
    final m = date.month.toString().padLeft(2, '0');
    final d = date.day.toString().padLeft(2, '0');
    return '$y-$m-$d';
  }

  static DateTime _today() {
    final now = DateTime.now();
    return DateTime(now.year, now.month, now.day);
  }

  Future<void> syncMine() async {
    final uid = FirebaseAuth.instance.currentUser?.uid ?? '';
    if (uid.isEmpty) return;

    try {
      final completedSnap = await _completed.doc(uid).get();
      final entry = _entryFromCompleted(uid, completedSnap.data() ?? const {});
      if (entry == null) return;
      final profile = await _profileFor(uid);
      await _upsertLeaderboard(entry.withProfile(profile.$1, profile.$2));
    } catch (_) {}
  }

  Future<void> recordCompletion(String uid, String episodeUuid) async {
    if (uid.isEmpty || episodeUuid.isEmpty) return;
    try {
      final profile = await _profileFor(uid);
      await _firestore.runTransaction((tx) async {
        final ref = _col.doc(uid);
        final snap = await tx.get(ref);
        final data = snap.data();
        final days = _parseDays(data?['days']);
        final today = dayKey(_today());
        days[today] = (days[today] ?? 0) + 1;
        tx.set(ref, {
          'uid': uid,
          'username': profile.$1,
          'image': profile.$2,
          ..._payloadFromDays(days),
        }, SetOptions(merge: true));
      });
    } catch (_) {}
  }

  Future<TopListenersBoard> fetchBoard() async {
    final uid = FirebaseAuth.instance.currentUser?.uid ?? '';
    var entries = await _entriesFromLeaderboard();
    if (entries.length < visibleLimit) {
      entries = _merge(entries, await _entriesFromCompleted());
    }

    var today = _ranked(entries, TopListenersPeriod.today);
    var threeDays = _ranked(entries, TopListenersPeriod.threeDays);
    var week = _ranked(entries, TopListenersPeriod.week);

    today = _fill(today, entries, TopListenersPeriod.threeDays);
    today = _fill(today, entries, TopListenersPeriod.week);
    threeDays = _fill(threeDays, entries, TopListenersPeriod.week);
    week = _fill(week, entries, TopListenersPeriod.week);

    final needed = <String>{
      ...today.map((e) => e.uid),
      ...threeDays.map((e) => e.uid),
      ...week.map((e) => e.uid),
      if (uid.isNotEmpty) uid,
    };
    final toHydrate = <String>{};
    for (final id in needed) {
      final e = _find([...today, ...threeDays, ...week, ...entries], id);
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

    today = today.map(hydrate).toList();
    threeDays = threeDays.map(hydrate).toList();
    week = week.map(hydrate).toList();

    TopListenerEntry? me;
    if (uid.isNotEmpty) {
      me = _find([...today, ...threeDays, ...week, ...entries], uid);
      if (me != null) me = hydrate(me);
    }

    final board = TopListenersBoard(
      today: today,
      threeDays: threeDays,
      week: week,
      me: me,
    );
    lastBoard = board;
    return board;
  }

  Future<List<TopListenerEntry>> _entriesFromLeaderboard() async {
    try {
      final snap = await _col
          .orderBy('weekCount', descending: true)
          .limit(20)
          .get();
      return snap.docs
          .map((doc) => _entryFromLeaderboard(doc.id, doc.data()))
          .whereType<TopListenerEntry>()
          .toList();
    } catch (_) {
      try {
        final snap = await _col.limit(30).get();
        return snap.docs
            .map((doc) => _entryFromLeaderboard(doc.id, doc.data()))
            .whereType<TopListenerEntry>()
            .toList();
      } catch (_) {
        return const [];
      }
    }
  }

  Future<List<TopListenerEntry>> _entriesFromCompleted() async {
    try {
      final snap = await _completed.limit(15).get();
      if (snap.docs.isEmpty) return const [];
      final entries = <TopListenerEntry>[];
      for (final doc in snap.docs) {
        final entry = _entryFromCompleted(doc.id, doc.data());
        if (entry != null) entries.add(entry);
      }
      return entries;
    } catch (_) {
      return const [];
    }
  }

  TopListenerEntry? _entryFromCompleted(
    String uid,
    Map<String, dynamic> data,
  ) {
    final raw = data['completedList'] as List<dynamic>? ?? const [];
    final items = <Map<String, dynamic>>[];
    for (final item in raw) {
      if (item is Map) items.add(Map<String, dynamic>.from(item));
    }
    if (items.isEmpty) return null;

    final today = _today();
    final seen = <String>{};
    var todayCount = 0;
    var threeCount = 0;
    var weekCount = 0;

    for (final item in items) {
      final uuid = (item['uuid'] ?? '').toString().trim();
      if (uuid.isEmpty || !seen.add(uuid)) continue;
      final at = _parseDate(item['updatedAt']);
      // Legacy rows without a date still count so the board can fill.
      if (at == null) {
        todayCount++;
        threeCount++;
        weekCount++;
        continue;
      }
      final day = DateTime(at.year, at.month, at.day);
      final diff = today.difference(day).inDays;
      if (diff < 0 || diff > 6) continue;
      weekCount++;
      if (diff <= 2) threeCount++;
      if (diff == 0) todayCount++;
    }

    if (weekCount <= 0 && todayCount <= 0 && threeCount <= 0) return null;
    return TopListenerEntry(
      uid: uid,
      username: 'Listener',
      image: '',
      todayCount: todayCount,
      threeDayCount: threeCount,
      weekCount: weekCount,
    );
  }

  TopListenerEntry? _entryFromLeaderboard(
    String id,
    Map<String, dynamic> data,
  ) {
    final days = _parseDays(data['days']);
    final counts = _scoresFromDays(days);
    final todayCount = _asInt(data['todayCount'], counts.$1);
    final threeDayCount = _asInt(data['threeDayCount'], counts.$2);
    final weekCount = _asInt(data['weekCount'], counts.$3);
    if (todayCount <= 0 && threeDayCount <= 0 && weekCount <= 0) return null;
    final name = (data['username'] ?? '').toString().trim();
    return TopListenerEntry(
      uid: (data['uid'] ?? id).toString(),
      username: name.isNotEmpty ? name : 'Listener',
      image: (data['image'] ?? '').toString(),
      todayCount: todayCount,
      threeDayCount: threeDayCount,
      weekCount: weekCount,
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
      byId[e.uid] = e;
    }
    return byId.values.toList();
  }

  List<TopListenerEntry> _ranked(
    List<TopListenerEntry> entries,
    TopListenersPeriod period,
  ) {
    final ranked = entries
        .where((e) => e.scoreFor(period) > 0)
        .toList()
      ..sort((a, b) {
        final byScore = b.scoreFor(period).compareTo(a.scoreFor(period));
        if (byScore != 0) return byScore;
        return a.uid.compareTo(b.uid);
      });
    if (ranked.length <= visibleLimit) return ranked;
    return ranked.take(visibleLimit).toList();
  }

  List<TopListenerEntry> _fill(
    List<TopListenerEntry> current,
    List<TopListenerEntry> pool,
    TopListenersPeriod fallback,
  ) {
    if (current.length >= visibleLimit) return current;
    final seen = current.map((e) => e.uid).toSet();
    final extra = pool
        .where((e) => !seen.contains(e.uid) && e.scoreFor(fallback) > 0)
        .toList()
      ..sort((a, b) {
        final byScore = b.scoreFor(fallback).compareTo(a.scoreFor(fallback));
        if (byScore != 0) return byScore;
        return a.uid.compareTo(b.uid);
      });
    final next = [...current];
    for (final e in extra) {
      if (next.length >= visibleLimit) break;
      next.add(e);
    }
    return next;
  }

  TopListenerEntry? _find(List<TopListenerEntry> entries, String uid) {
    for (final e in entries) {
      if (e.uid == uid) return e;
    }
    return null;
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
        prev['todayCount'] == entry.todayCount &&
        prev['threeDayCount'] == entry.threeDayCount &&
        prev['weekCount'] == entry.weekCount &&
        prev['username'] == entry.username &&
        prev['image'] == entry.image) {
      return;
    }
    await _col.doc(entry.uid).set({
      'uid': entry.uid,
      'username': entry.username,
      'image': entry.image,
      'todayCount': entry.todayCount,
      'threeDayCount': entry.threeDayCount,
      'weekCount': entry.weekCount,
      'dayKey': dayKey(_today()),
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  int _asInt(dynamic value, int fallback) {
    if (value is num) return value.toInt();
    return int.tryParse('$value') ?? fallback;
  }

  Map<String, dynamic> _payloadFromDays(Map<String, int> days) {
    final trimmed = _trimDays(days);
    final scores = _scoresFromDays(trimmed);
    return {
      'days': trimmed,
      'dayKey': dayKey(_today()),
      'todayCount': scores.$1,
      'threeDayCount': scores.$2,
      'weekCount': scores.$3,
      'updatedAt': FieldValue.serverTimestamp(),
    };
  }

  Map<String, int> _trimDays(Map<String, int> days) {
    final today = _today();
    final kept = <String, int>{};
    for (var i = 0; i < 7; i++) {
      final key = dayKey(today.subtract(Duration(days: i)));
      final n = days[key] ?? 0;
      if (n > 0) kept[key] = n;
    }
    return kept;
  }

  (int, int, int) _scoresFromDays(Map<String, int> days) {
    final today = _today();
    var todayCount = 0;
    var three = 0;
    var week = 0;
    for (var i = 0; i < 7; i++) {
      final n = days[dayKey(today.subtract(Duration(days: i)))] ?? 0;
      week += n;
      if (i == 0) todayCount = n;
      if (i <= 2) three += n;
    }
    return (todayCount, three, week);
  }

  Map<String, int> _parseDays(dynamic raw) {
    if (raw is! Map) return {};
    final days = <String, int>{};
    raw.forEach((key, value) {
      final n = value is num ? value.toInt() : int.tryParse('$value') ?? 0;
      if (n > 0) days[key.toString()] = n;
    });
    return days;
  }

  DateTime? _parseDate(dynamic value) {
    if (value == null) return null;
    if (value is Timestamp) return value.toDate();
    if (value is DateTime) return value;
    return DateTime.tryParse(value.toString());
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
