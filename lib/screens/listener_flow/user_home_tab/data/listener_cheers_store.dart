import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:liste/core/services/notification_service.dart';
import 'package:liste/core/utils/app_texts.dart';

enum ListenerCheerKind { congrats, support, fire, keepGoing }

class ListenerCheersStore {
  ListenerCheersStore({FirebaseFirestore? firestore})
    : _firestore = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _firestore;

  CollectionReference<Map<String, dynamic>> get _col =>
      _firestore.collection('listener_cheers');

  CollectionReference<Map<String, dynamic>> get _users =>
      _firestore.collection('users');

  static String dayKey(DateTime date) {
    final y = date.year;
    final m = date.month.toString().padLeft(2, '0');
    final d = date.day.toString().padLeft(2, '0');
    return '$y-$m-$d';
  }

  Future<String> send({
    required String toId,
    required String toName,
    required ListenerCheerKind kind,
  }) async {
    final fromId = FirebaseAuth.instance.currentUser?.uid ?? '';
    if (fromId.isEmpty) throw StateError('not_signed_in');
    if (fromId == toId) throw StateError('self');

    final id = '${fromId}_${toId}_${kind.name}_${dayKey(DateTime.now())}';
    final ref = _col.doc(id);
    final existing = await ref.get();
    if (existing.exists) throw StateError('already_sent');

    final fromName = await _myName();
    final title = AppTexts.homeTopListenersCheerNotifTitle;
    final body = _bodyFor(kind, fromName);

    await ref.set({
      'fromId': fromId,
      'fromName': fromName,
      'toId': toId,
      'toName': toName,
      'kind': kind.name,
      'title': title,
      'body': body,
      'createdAt': FieldValue.serverTimestamp(),
    });

    await NotificationService().notifyListenerCheer(
      recipientId: toId,
      cheerId: id,
      title: title,
      body: body,
      cheerKind: kind.name,
    );
    return id;
  }

  static Future<void> syncIncomingIntoInbox() async {
    final uid = FirebaseAuth.instance.currentUser?.uid ?? '';
    if (uid.isEmpty) return;
    QuerySnapshot<Map<String, dynamic>> snap;
    try {
      snap = await FirebaseFirestore.instance
          .collection('listener_cheers')
          .where('toId', isEqualTo: uid)
          .orderBy('createdAt', descending: true)
          .limit(25)
          .get();
    } catch (_) {
      try {
        snap = await FirebaseFirestore.instance
            .collection('listener_cheers')
            .where('toId', isEqualTo: uid)
            .limit(25)
            .get();
      } catch (_) {
        return;
      }
    }

    for (final doc in snap.docs) {
      final data = doc.data();
      if (await NotificationService.shouldSkipStoredNotice(data['createdAt'])) {
        continue;
      }
      final kind = (data['kind'] ?? 'congrats').toString();
      final title = (data['title'] ?? AppTexts.homeTopListenersCheerNotifTitle)
          .toString();
      final body = (data['body'] ?? '').toString();
      if (body.trim().isEmpty) continue;
      await NotificationService.saveNotificationToInbox(
        title: title,
        body: body,
        data: {
          'kind': 'listener_cheer_$kind',
          'type': 'listener_cheer_$kind',
          'cheerId': doc.id,
          'fromId': data['fromId'] ?? '',
        },
        bumpUnread: false,
      );
    }
  }

  String _bodyFor(ListenerCheerKind kind, String fromName) {
    switch (kind) {
      case ListenerCheerKind.congrats:
        return AppTexts.homeTopListenersCheerCongratsBody(fromName);
      case ListenerCheerKind.support:
        return AppTexts.homeTopListenersCheerSupportBody(fromName);
      case ListenerCheerKind.fire:
        return AppTexts.homeTopListenersCheerFireBody(fromName);
      case ListenerCheerKind.keepGoing:
        return AppTexts.homeTopListenersCheerKeepGoingBody(fromName);
    }
  }

  Future<String> _myName() async {
    final auth = FirebaseAuth.instance.currentUser;
    final uid = auth?.uid ?? '';
    var name = '';
    try {
      final doc = await _users.doc(uid).get();
      name = (doc.data()?['username'] ?? '').toString().trim();
    } catch (_) {}
    if (name.isEmpty) name = (auth?.displayName ?? '').trim();
    if (name.isEmpty) {
      final email = (auth?.email ?? '').trim();
      name = email.contains('@') ? email.split('@').first : '';
    }
    if (name.isEmpty) name = 'Listener';
    return name;
  }
}
