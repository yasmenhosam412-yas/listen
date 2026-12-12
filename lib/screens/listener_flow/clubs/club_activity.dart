import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class ClubDayPerson {
  const ClubDayPerson({
    required this.id,
    required this.name,
    this.count = 1,
    this.title = '',
  });

  final String id;
  final String name;
  final int count;
  final String title;
}

class ClubActivity {
  static String dayKey([DateTime? now]) {
    final date = now ?? DateTime.now();
    final m = date.month.toString().padLeft(2, '0');
    final d = date.day.toString().padLeft(2, '0');
    return '${date.year}-$m-$d';
  }

  static DocumentReference<Map<String, dynamic>> dayRef(String clubId) {
    return FirebaseFirestore.instance
        .collection('listening_clubs')
        .doc(clubId)
        .collection('days')
        .doc(dayKey());
  }

  static Stream<DocumentSnapshot<Map<String, dynamic>>> watchToday(String clubId) {
    return dayRef(clubId).snapshots();
  }

  static List<ClubDayPerson> people(dynamic raw, {bool withListen = false}) {
    if (raw is! Map) return const [];
    final people = <ClubDayPerson>[];
    raw.forEach((key, value) {
      if (value is! Map) return;
      final map = Map<String, dynamic>.from(value);
      final name = (map['name'] ?? '').toString().trim();
      if (name.isEmpty) return;
      final episodes = map['episodes'];
      final count = episodes is List
          ? episodes.length
          : ((map['count'] as num?)?.toInt() ?? 1);
      people.add(
        ClubDayPerson(
          id: key.toString(),
          name: name,
          count: count < 1 ? 1 : count,
          title: withListen ? (map['title'] ?? '').toString() : '',
        ),
      );
    });
    people.sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
    return people;
  }

  static Future<void> recordVisit(String clubId) {
    return _write(clubId, listen: false);
  }

  static Future<void> recordListen(
    String clubId, {
    required String episodeId,
    required String episodeTitle,
  }) {
    return _write(
      clubId,
      listen: true,
      episodeId: episodeId,
      episodeTitle: episodeTitle,
    );
  }

  /// Count a finished episode when it was suggested in one of the listener's clubs.
  static Future<void> recordListenIfSuggested({
    required String episodeId,
    required String episodeTitle,
  }) async {
    final uid = FirebaseAuth.instance.currentUser?.uid ?? '';
    final id = episodeId.trim();
    if (uid.isEmpty || id.isEmpty) return;
    QuerySnapshot<Map<String, dynamic>> snap;
    try {
      snap = await FirebaseFirestore.instance
          .collection('listening_clubs')
          .where('memberIds', arrayContains: uid)
          .get();
    } catch (_) {
      return;
    }
    for (final doc in snap.docs) {
      final suggestions = doc.data()['suggestions'];
      if (suggestions is! List) continue;
      final matched = suggestions.any(
        (item) => item is Map && item['uuid']?.toString() == id,
      );
      if (!matched) continue;
      await recordListen(doc.id, episodeId: id, episodeTitle: episodeTitle);
    }
  }

  static Future<void> _write(
    String clubId, {
    required bool listen,
    String episodeId = '',
    String episodeTitle = '',
  }) async {
    final uid = FirebaseAuth.instance.currentUser?.uid ?? '';
    if (uid.isEmpty || clubId.trim().isEmpty) return;
    final name = await _myName();
    final ref = dayRef(clubId);
    try {
      await FirebaseFirestore.instance.runTransaction((tx) async {
        final snap = await tx.get(ref);
        final data = snap.data() ?? <String, dynamic>{};
        final bucketKey = listen ? 'listens' : 'visits';
        final bucket = <String, dynamic>{};
        final existing = data[bucketKey];
        if (existing is Map) {
          existing.forEach((key, value) {
            if (value is Map) {
              bucket[key.toString()] = Map<String, dynamic>.from(value);
            }
          });
        }
        final current = Map<String, dynamic>.from(
          bucket[uid] as Map? ?? const {},
        );
        final episodes = <String>[
          for (final item in (current['episodes'] as List? ?? const []))
            item.toString(),
        ];
        if (listen && episodeId.trim().isNotEmpty && !episodes.contains(episodeId)) {
          episodes.add(episodeId.trim());
        }
        current['name'] = name;
        current['at'] = FieldValue.serverTimestamp();
        if (listen) {
          current['episodes'] = episodes;
          current['count'] = episodes.length;
          if (episodeTitle.trim().isNotEmpty) {
            current['title'] = episodeTitle.trim();
          }
        }
        bucket[uid] = current;
        tx.set(ref, {
          'day': dayKey(),
          bucketKey: bucket,
        }, SetOptions(merge: true));
      });
    } catch (_) {}
  }

  static Future<String> _myName() async {
    final auth = FirebaseAuth.instance.currentUser;
    final uid = auth?.uid ?? '';
    try {
      final doc = await FirebaseFirestore.instance.collection('users').doc(uid).get();
      final name = (doc.data()?['username'] ?? '').toString().trim();
      if (name.isNotEmpty) return name;
    } catch (_) {}
    final display = (auth?.displayName ?? '').trim();
    if (display.isNotEmpty) return display;
    final email = (auth?.email ?? '').trim();
    if (email.contains('@')) return email.split('@').first;
    return 'Listener';
  }
}
