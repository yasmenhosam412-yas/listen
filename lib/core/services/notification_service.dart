import 'dart:async';
import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart' hide Priority;
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:liste/core/routes/app_router.dart';
import 'package:liste/core/routes/routes.dart';
import 'package:liste/core/services/episode_broadcast_quota.dart';
import 'package:liste/core/services/supabase_bootstrap.dart';
import 'package:liste/core/utils/app_texts.dart';
import 'package:liste/screens/listener_flow/clubs/club_listen_reminders.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class NotificationService {
  static final NotificationService _instance = NotificationService._internal();

  /// FCM topic every listener subscribes to for new published episodes.
  static const String allAppUsersTopic = 'all_users';
  static const String _broadcastCollection = 'notification_broadcasts';

  factory NotificationService() => _instance;

  NotificationService._internal();

  final FirebaseMessaging _fcm = FirebaseMessaging.instance;
  final FlutterLocalNotificationsPlugin _localNotifications =
      FlutterLocalNotificationsPlugin();
  static const String _notificationInboxKey = 'listener_notification_inbox_v1';
  static const String _notificationUnreadCountKey =
      'listener_notification_unread_count_v1';
  static const String _inboxClearedAtKey = 'listener_notification_cleared_at_v1';

  /// Prevents re-running cold-start navigation on every [init] (e.g. Flutter hot
  /// restart): FCM keeps returning the same [getInitialMessage] until process death.
  static const String _handledFcmInitialDedupeKey =
      'notification_handled_fcm_initial_dedupe_v1';
  static const String _handledLocalLaunchDedupeKey =
      'notification_handled_local_launch_dedupe_v1';
  static final ValueNotifier<int> unreadCountNotifier = ValueNotifier<int>(0);

  static String _dedupeKeyForFcmMessage(RemoteMessage message) {
    final mid = message.messageId;
    if (mid != null && mid.isNotEmpty) return 'fcm:$mid';
    final parts =
        message.data.entries.map((e) => '${e.key}=${e.value}').toList()..sort();
    return 'fcm:data:${parts.join('|')}';
  }

  /// Picks first non-empty string value for any of [keys] from FCM [data].
  static String? _dataString(Map<String, dynamic> data, List<String> keys) {
    for (final key in keys) {
      final raw = data[key];
      if (raw == null) continue;
      final s = raw.toString().trim();
      if (s.isNotEmpty) return s;
    }
    return null;
  }

  /// Firebase Console / topics / Admin SDK vary: title may live only in
  /// [notification], only in [data], or under alternate keys.
  static MapEntry<String, String> extractTitleBodyFromRemoteMessage(
    RemoteMessage message,
  ) {
    final n = message.notification;
    String title = (n?.title ?? '').trim();
    String body = (n?.body ?? '').trim();

    final data = message.data;

    if (title.isEmpty) {
      title =
          _dataString(data, const [
            'title',
            'notification_title',
            'subject',
            'headline',
            'head_line',
          ]) ??
          '';
    }
    if (body.isEmpty) {
      body =
          _dataString(data, const [
            'body',
            'message',
            'content',
            'text',
            'body_text',
            'alert',
            'subtitle',
          ]) ??
          '';
    }

    if (title.isEmpty && body.isNotEmpty) {
      final first = body.split(RegExp(r'[\r\n]+')).first.trim();
      title = first.length > 72 ? '${first.substring(0, 69)}…' : first;
    }
    if (title.isEmpty) {
      title = 'Notification';
    }

    return MapEntry(title, body);
  }

  /// Ensures [message.data] includes title/body strings for tray payload + inbox.
  static Map<String, dynamic> inboxDataWithText(
    RemoteMessage message,
    String title,
    String body,
  ) {
    final out = <String, dynamic>{
      for (final e in message.data.entries) e.key: e.value,
    };
    final hasTitle =
        _dataString(out, const ['title', 'notification_title']) != null;
    final hasBody =
        _dataString(out, const ['body', 'message', 'content']) != null;
    if (!hasTitle) out['title'] = title;
    if (!hasBody) out['body'] = body;
    return out;
  }

  /// Title/body for UI when an older inbox row only stored a generic title.
  static String effectiveInboxTitle(Map<String, dynamic> row) {
    var t = row['title']?.toString().trim() ?? '';
    final dataRaw = row['data'];
    if (dataRaw is Map) {
      final d = Map<String, dynamic>.from(
        dataRaw.map((k, v) => MapEntry(k.toString(), v)),
      );
      final fromData = _dataString(d, const [
        'title',
        'notification_title',
        'subject',
        'headline',
      ]);
      if (fromData != null &&
          (t.isEmpty || t == 'Notification' || t == 'notification')) {
        t = fromData;
      }
    }
    return t;
  }

  static String effectiveInboxBody(Map<String, dynamic> row) {
    var b = row['body']?.toString().trim() ?? '';
    final dataRaw = row['data'];
    if (dataRaw is Map) {
      final d = Map<String, dynamic>.from(
        dataRaw.map((k, v) => MapEntry(k.toString(), v)),
      );
      final fromData = _dataString(d, const [
        'body',
        'message',
        'content',
        'text',
        'body_text',
        'alert',
      ]);
      if (fromData != null && b.isEmpty) {
        b = fromData;
      }
    }
    return b;
  }

  static const AndroidNotificationChannel _channel = AndroidNotificationChannel(
    'high_importance_channel',
    'High Importance Notifications',
    description: 'This channel is used for important notifications.',
    importance: Importance.high,
  );

  Future<void> init() async {
    await syncUnreadCountFromStorage();

    // Avoid blocking cold start on the system permission dialog.
    // Request in the background; listeners still work once granted.
    unawaited(_requestPermissionAndSubscribe());

    const AndroidInitializationSettings initializationSettingsAndroid =
        AndroidInitializationSettings('@mipmap/logo');
    const DarwinInitializationSettings initializationSettingsDarwin =
        DarwinInitializationSettings(
          requestAlertPermission: false,
          requestBadgePermission: false,
          requestSoundPermission: false,
        );

    await _localNotifications.initialize(
      settings: InitializationSettings(
        android: initializationSettingsAndroid,
        iOS: initializationSettingsDarwin,
      ),
      onDidReceiveNotificationResponse: (details) {
        final payload = details.payload;
        if (payload != null && payload.isNotEmpty) {
          try {
            final decoded = jsonDecode(payload);
            if (decoded is Map) {
              _handleNotificationData(Map<String, dynamic>.from(decoded));
            }
          } catch (_) {}
        }
      },
    );

    final prefs = await SharedPreferences.getInstance();
    final launchDetails = await _localNotifications
        .getNotificationAppLaunchDetails();
    if (launchDetails?.didNotificationLaunchApp ?? false) {
      final payload = launchDetails!.notificationResponse?.payload;
      if (payload != null && payload.isNotEmpty) {
        final dedupe = 'local_launch:$payload';
        if (prefs.getString(_handledLocalLaunchDedupeKey) != dedupe) {
          await prefs.setString(_handledLocalLaunchDedupeKey, dedupe);
          try {
            final decoded = jsonDecode(payload);
            if (decoded is Map) {
              _handleNotificationData(Map<String, dynamic>.from(decoded));
            }
          } catch (_) {}
        }
      }
    }

    final androidPlugin = _localNotifications
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >();
    await androidPlugin?.createNotificationChannel(_channel);

    FirebaseMessaging.onMessage.listen((RemoteMessage message) async {
      await saveInboxFromRemoteMessage(message);

      if (_isOwnListenerSuggestion(message.data)) return;

      final tb = extractTitleBodyFromRemoteMessage(message);
      final title = tb.key;
      final body = tb.value;
      final dataForStorage = inboxDataWithText(message, title, body);

      final isMobile =
          !kIsWeb &&
          (defaultTargetPlatform == TargetPlatform.android ||
              defaultTargetPlatform == TargetPlatform.iOS);
      if (!isMobile) return;

      // Club alerts are presented via `user_notices` (and OS tray when background).
      // Skip a second local show here to avoid duplicates.
      final kind =
          (message.data['kind'] ?? message.data['type'])?.toString() ?? '';
      if (kind == 'listening_club' ||
          kind == 'club_invite' ||
          kind == 'club_discussion') {
        return;
      }

      // FCM data-only messages have no [notification] / no android block; still show locally.
      final displayTitle = title.trim().isEmpty ? 'Notification' : title.trim();
      final displayBody = body.trim().isEmpty ? ' ' : body.trim();

      try {
        await _localNotifications.show(
          id: _notificationDisplayId(message),
          title: displayTitle,
          body: displayBody,
          notificationDetails: NotificationDetails(
            android: AndroidNotificationDetails(
              _channel.id,
              _channel.name,
              channelDescription: _channel.description,
              icon: '@mipmap/logo',
              channelShowBadge: true,
              importance: Importance.high,
              priority: Priority.high,
            ),
            iOS: const DarwinNotificationDetails(
              presentAlert: true,
              presentBadge: true,
              presentSound: true,
            ),
          ),
          payload: jsonEncode(dataForStorage),
        );
      } catch (e, st) {
        if (kDebugMode) {
          print('Local notification show failed: $e\n$st');
        }
      }
    });

    FirebaseMessaging.onMessageOpenedApp.listen((RemoteMessage message) {
      unawaited(saveInboxFromRemoteMessage(message));
      _handleNotificationData(message.data);
    });

    await ClubListenReminders.attach(_localNotifications);

    FirebaseAuth.instance.authStateChanges().listen((user) {
      if (user == null) {
        unawaited(ClubListenReminders.stopWatchingClubs());
        unawaited(ClubListenReminders.cancelAllTracked());
        unawaited(_stopUserNoticesWatch());
        return;
      }
      unawaited(subscribeToUserInbox(user.uid));
      unawaited(ClubListenReminders.syncForCurrentUser());
      ClubListenReminders.startWatchingClubs();
      unawaited(_startUserNoticesWatch(user.uid));
    });

    final RemoteMessage? initialMessage = await _fcm.getInitialMessage();
    if (initialMessage != null) {
      final dedupe = _dedupeKeyForFcmMessage(initialMessage);
      if (prefs.getString(_handledFcmInitialDedupeKey) != dedupe) {
        await prefs.setString(_handledFcmInitialDedupeKey, dedupe);
        await saveInboxFromRemoteMessage(initialMessage);
        _handleNotificationData(initialMessage.data);
      }
    }

    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid != null && uid.isNotEmpty) {
      unawaited(ClubListenReminders.syncForCurrentUser());
      ClubListenReminders.startWatchingClubs();
      unawaited(_startUserNoticesWatch(uid));
    }
  }

  /// Parses `data` stored on each inbox row by [saveNotificationToInbox].
  static Map<String, dynamic> payloadFromInboxRow(Map<String, dynamic> row) {
    final out = <String, dynamic>{};
    final raw = row['data'];
    if (raw is Map) {
      out.addAll(raw.map((k, v) => MapEntry(k.toString(), v)));
    } else if (raw is String && raw.trim().isNotEmpty) {
      try {
        final decoded = jsonDecode(raw);
        if (decoded is Map) {
          out.addAll(decoded.map((k, v) => MapEntry(k.toString(), v)));
        }
      } catch (_) {}
    }
    // Fall back to top-level keys if nested `data` was missing.
    for (final key in const [
      'episodeId',
      'uuid',
      'articleId',
      'challengeId',
      'clubId',
      'listenTimeId',
      'channelId',
      'podcastId',
      'type',
      'kind',
      'contentType',
      'suggesterId',
      'open',
    ]) {
      final v = row[key];
      if (v != null && v.toString().isNotEmpty && !out.containsKey(key)) {
        out[key] = v;
      }
    }
    return out;
  }

  /// Same routing as opening an FCM payload (episode deep link, podcast, or home).
  static void navigateFromNotificationPayload(Map<String, dynamic> data) {
    void go() {
      final episodeId = data['episodeId'] ?? data['uuid'];
      final challengeId = data['challengeId']?.toString() ?? '';
      final channelRaw = data['channelId'] ?? data['podcastId'];
      final channelId = channelRaw?.toString() ?? '';
      final kind = (data['kind'] ?? data['type'])?.toString() ?? '';
      final contentType = data['contentType']?.toString() ?? '';
      final deepType = contentType.isNotEmpty
          ? contentType
          : (kind == 'listener_suggestion' || kind == 'new_episode'
                ? ''
                : kind);
      // Bust GoRouter page reuse when reopening the same episode from inbox.
      final nav = DateTime.now().millisecondsSinceEpoch.toString();

      if (kind.startsWith('listener_cheer')) {
        AppRouter.instance.router.go(
          Uri(
            path: Routes.listenerHome,
            queryParameters: {'nav': nav},
          ).toString(),
        );
        return;
      }

      final clubId = data['clubId']?.toString() ?? '';
      if (kind == 'listening_club' ||
          kind == 'club_invite' ||
          kind == 'club_discussion' ||
          contentType == 'listening_club' ||
          clubId.isNotEmpty) {
        AppRouter.instance.router.go(
          Uri(
            path: Routes.listenerHome,
            queryParameters: {
              'open': 'clubs',
              if (clubId.isNotEmpty) 'clubId': clubId,
              'nav': nav,
            },
          ).toString(),
        );
        return;
      }

      if (contentType == 'challenge' ||
          kind.startsWith('challenge') ||
          challengeId.isNotEmpty) {
        AppRouter.instance.router.go(
          Uri(
            path: Routes.listenerHome,
            queryParameters: {'open': 'challenges', 'nav': nav},
          ).toString(),
        );
        return;
      }

      if (episodeId != null && episodeId.toString().isNotEmpty) {
        AppRouter.instance.router.go(
          Uri(
            path: Routes.listenerHome,
            queryParameters: {
              'episodeId': episodeId.toString(),
              if (deepType.isNotEmpty) 'type': deepType,
              'channelId': channelId,
              'podcastId': channelId,
              'nav': nav,
            },
          ).toString(),
        );
        return;
      }
      if (channelId.isNotEmpty) {
        AppRouter.instance.router.go(
          Uri(
            path: Routes.listenerHome,
            queryParameters: {
              'podcastId': channelId,
              'channelId': channelId,
              'nav': nav,
            },
          ).toString(),
        );
        return;
      }
      AppRouter.instance.router.go(Routes.listenerHome);
    }

    final binding = WidgetsBinding.instance;
    if (binding.schedulerPhase == SchedulerPhase.idle) {
      go();
    } else {
      binding.addPostFrameCallback((_) => go());
    }
  }

  /// Runs after the first frame so [GoRouter] is attached (cold start / tap).
  void _handleNotificationData(Map<String, dynamic> data) {
    navigateFromNotificationPayload(data);
  }

  static int _notificationDisplayId(RemoteMessage message) {
    final mid = message.messageId;
    if (mid != null && mid.isNotEmpty) return mid.hashCode;
    return message.hashCode;
  }

  static bool _isOwnListenerSuggestion(Map<String, dynamic> data) {
    final type = data['type']?.toString();
    if (type != 'listener_suggestion') return false;
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null || uid.isEmpty) return false;
    final suggester = data['suggesterId']?.toString();
    return suggester != null && suggester == uid;
  }

  static Map<String, dynamic> _flattenInboxData(Map<String, dynamic>? data) {
    final out = <String, dynamic>{};
    if (data == null) return out;
    data.forEach((key, value) {
      out[key.toString()] = value;
    });
    final nested = out['data'];
    if (nested is Map) {
      nested.forEach((key, value) {
        out.putIfAbsent(key.toString(), () => value);
      });
    }
    return out;
  }

  static String _inboxEpisodeId(Map<String, dynamic> data) {
    return (data['episodeId'] ?? data['uuid'])?.toString().trim() ?? '';
  }

  static String _inboxArticleId(Map<String, dynamic> data) {
    return data['articleId']?.toString().trim() ?? '';
  }

  static String _inboxChallengeId(Map<String, dynamic> data) {
    return data['challengeId']?.toString().trim() ?? '';
  }

  static String _inboxClubId(Map<String, dynamic> data) {
    return data['clubId']?.toString().trim() ?? '';
  }

  static String _inboxListenTimeId(Map<String, dynamic> data) {
    return data['listenTimeId']?.toString().trim() ?? '';
  }

  static String _inboxKind(Map<String, dynamic> data) {
    return (data['kind'] ?? data['type'])?.toString().trim() ?? '';
  }

  /// Persists an FCM message into the in-app notifications list.
  static Future<void> saveInboxFromRemoteMessage(RemoteMessage message) async {
    final tb = extractTitleBodyFromRemoteMessage(message);
    await saveNotificationToInbox(
      title: tb.key,
      body: tb.value,
      data: inboxDataWithText(message, tb.key, tb.value),
    );
  }

  static Future<void> saveNotificationToInbox({
    required String title,
    required String body,
    Map<String, dynamic>? data,
    bool bumpUnread = true,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_notificationInboxKey);
    final List<Map<String, dynamic>> current = [];
    if (raw != null && raw.isNotEmpty) {
      try {
        final decoded = jsonDecode(raw) as List<dynamic>;
        for (final item in decoded) {
          current.add(Map<String, dynamic>.from(item as Map));
        }
      } catch (_) {}
    }

    final flat = _flattenInboxData(data);
    final episodeId = _inboxEpisodeId(flat);
    final articleId = _inboxArticleId(flat);
    final commentId = flat['commentId']?.toString().trim() ?? '';
    final challengeId = _inboxChallengeId(flat);
    final clubId = _inboxClubId(flat);
    final listenTimeId = _inboxListenTimeId(flat);
    final kind = _inboxKind(flat);
    final now = DateTime.now().millisecondsSinceEpoch;
    final isDuplicate = current.any((row) {
      final existing = payloadFromInboxRow(row);
      final sameEpisode =
          episodeId.isNotEmpty && _inboxEpisodeId(existing) == episodeId;
      final sameArticle =
          articleId.isNotEmpty && _inboxArticleId(existing) == articleId;
      final existingCommentId = existing['commentId']?.toString().trim() ?? '';
      final differentReply =
          commentId.isNotEmpty &&
          existingCommentId.isNotEmpty &&
          commentId != existingCommentId;
      final sameChallenge =
          challengeId.isNotEmpty && _inboxChallengeId(existing) == challengeId;
      final sameClubTime =
          listenTimeId.isNotEmpty &&
          _inboxListenTimeId(existing) == listenTimeId &&
          _inboxClubId(existing) == clubId;
      final sameKind = kind.isEmpty || _inboxKind(existing) == kind;
      final ts = row['timestamp'];
      final recent =
          ts is int &&
          (now - ts).abs() < const Duration(hours: 12).inMilliseconds;
      final channelId =
          (flat['channelId'] ?? flat['podcastId'])?.toString().trim() ?? '';
      final existingChannelId =
          (existing['channelId'] ?? existing['podcastId'])?.toString().trim() ??
          '';
      final sameChannel =
          kind == 'new_channel' &&
          channelId.isNotEmpty &&
          channelId == existingChannelId;
      if (!differentReply &&
          (sameEpisode ||
              sameArticle ||
              sameChallenge ||
              sameClubTime ||
              sameChannel) &&
          sameKind &&
          recent) {
        return true;
      }
      if (episodeId.isEmpty &&
          articleId.isEmpty &&
          challengeId.isEmpty &&
          clubId.isEmpty &&
          listenTimeId.isEmpty &&
          (row['title']?.toString() ?? '') == title &&
          (row['body']?.toString() ?? '') == body &&
          recent) {
        return true;
      }
      return false;
    });
    if (isDuplicate) return;

    current.insert(0, {
      'title': title,
      'body': body,
      'timestamp': now,
      'data': flat,
      if (episodeId.isNotEmpty) 'episodeId': episodeId,
      if (episodeId.isNotEmpty) 'uuid': episodeId,
      if (articleId.isNotEmpty) 'articleId': articleId,
      if (challengeId.isNotEmpty) 'challengeId': challengeId,
      if (clubId.isNotEmpty) 'clubId': clubId,
      if (listenTimeId.isNotEmpty) 'listenTimeId': listenTimeId,
      if ((flat['channelId'] ?? flat['podcastId']) != null)
        'channelId': flat['channelId'] ?? flat['podcastId'],
      if ((flat['podcastId'] ?? flat['channelId']) != null)
        'podcastId': flat['podcastId'] ?? flat['channelId'],
      if (kind.isNotEmpty) 'type': kind,
      if (kind.isNotEmpty) 'kind': kind,
      if (flat['contentType'] != null) 'contentType': flat['contentType'],
    });

    if (current.length > 120) {
      current.removeRange(120, current.length);
    }

    await prefs.setString(_notificationInboxKey, jsonEncode(current));
    if (bumpUnread) {
      await prefs.setInt(
        _notificationUnreadCountKey,
        unreadCountNotifier.value + 1,
      );
      unreadCountNotifier.value = unreadCountNotifier.value + 1;
    }
  }

  /// Recent listener suggestions from Firestore so the inbox is filled even
  /// when the FCM arrived in the background.
  static Future<void> syncSuggestionBroadcastsIntoInbox() async {
    try {
      QuerySnapshot<Map<String, dynamic>> snap;
      try {
        snap = await FirebaseFirestore.instance
            .collection(_broadcastCollection)
            .where('kind', isEqualTo: 'listener_suggestion')
            .orderBy('createdAt', descending: true)
            .limit(25)
            .get();
      } catch (_) {
        snap = await FirebaseFirestore.instance
            .collection(_broadcastCollection)
            .where('kind', isEqualTo: 'listener_suggestion')
            .limit(25)
            .get();
      }

      for (final doc in snap.docs) {
        final raw = doc.data();
        if (await shouldSkipStoredNotice(raw['createdAt'])) continue;
        final status = raw['status']?.toString();
        if (status != null && status != 'sent' && status != 'pending') continue;
        final dataRaw = raw['data'];
        final data = dataRaw is Map
            ? Map<String, dynamic>.from(dataRaw)
            : <String, dynamic>{};
        data['kind'] = 'listener_suggestion';
        data['type'] = data['type'] ?? 'listener_suggestion';
        if (raw['episodeUuid'] != null) {
          data.putIfAbsent('episodeId', () => raw['episodeUuid']);
          data.putIfAbsent('uuid', () => raw['episodeUuid']);
        }
        final title =
            (raw['title'] ?? AppTexts.listenerSuggestNotificationTitle)
                .toString();
        final body = (raw['body'] ?? '').toString();
        await saveNotificationToInbox(
          title: title,
          body: body,
          data: data,
          bumpUnread: false,
        );
      }
    } catch (e) {
      if (kDebugMode) {
        print('syncSuggestionBroadcastsIntoInbox: $e');
      }
    }
  }

  static Future<List<Map<String, dynamic>>> getInboxNotifications() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_notificationInboxKey);
    if (raw == null || raw.isEmpty) return <Map<String, dynamic>>[];
    try {
      final decoded = jsonDecode(raw) as List<dynamic>;
      return decoded.map((e) => Map<String, dynamic>.from(e as Map)).toList();
    } catch (_) {
      return <Map<String, dynamic>>[];
    }
  }

  static Future<int> _inboxClearedAtMillis() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getInt(_inboxClearedAtKey) ?? 0;
  }

  /// True when [createdAt] is at or before the last Clear all.
  /// A missing timestamp is not treated as cleared, so a brand-new notice
  /// can still arrive before its server time is written.
  static Future<bool> createdBeforeInboxClear(dynamic createdAt) async {
    final clearedAt = await _inboxClearedAtMillis();
    if (clearedAt <= 0) return false;
    final cleared = DateTime.fromMillisecondsSinceEpoch(clearedAt);
    if (createdAt is Timestamp) return !createdAt.toDate().isAfter(cleared);
    if (createdAt is DateTime) return !createdAt.isAfter(cleared);
    return false;
  }

  /// Stored broadcasts and cheers with no time are leftovers from before Clear all.
  static Future<bool> shouldSkipStoredNotice(dynamic createdAt) async {
    if (await _inboxClearedAtMillis() <= 0) return false;
    if (createdAt == null) return true;
    return createdBeforeInboxClear(createdAt);
  }

  static Future<void> clearInboxNotifications() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(
      _inboxClearedAtKey,
      DateTime.now().millisecondsSinceEpoch,
    );
    await prefs.remove(_notificationInboxKey);
    await prefs.setInt(_notificationUnreadCountKey, 0);
    unreadCountNotifier.value = 0;
    try {
      await _instance._localNotifications.cancelAll();
    } catch (e) {
      if (kDebugMode) print('cancel local notifications failed: $e');
    }
    await _deleteUserNotices();
  }

  static Future<void> _deleteUserNotices() async {
    final uid = FirebaseAuth.instance.currentUser?.uid ?? '';
    if (uid.isEmpty) return;
    try {
      final col = FirebaseFirestore.instance
          .collection('user_notices')
          .doc(uid)
          .collection('items');
      while (true) {
        final snap = await col.limit(100).get();
        if (snap.docs.isEmpty) break;
        final batch = FirebaseFirestore.instance.batch();
        for (final doc in snap.docs) {
          batch.delete(doc.reference);
        }
        await batch.commit();
        if (snap.docs.length < 100) break;
      }
    } catch (e) {
      if (kDebugMode) print('clear user notices failed: $e');
    }
  }

  /// Logout / delete account: inbox + cold-start dedupe so the next user is clean.
  static Future<void> clearListenerNotificationSession() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_handledFcmInitialDedupeKey);
    await prefs.remove(_handledLocalLaunchDedupeKey);
    await prefs.remove(_userNoticesSeenKey);
    await clearInboxNotifications();
  }

  static Future<void> markInboxAsRead() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_notificationUnreadCountKey, 0);
    unreadCountNotifier.value = 0;
  }

  static Future<int> syncUnreadCountFromStorage() async {
    final prefs = await SharedPreferences.getInstance();
    final count = prefs.getInt(_notificationUnreadCountKey) ?? 0;
    unreadCountNotifier.value = count;
    return count;
  }

  Future<void> _requestPermissionAndSubscribe() async {
    try {
      final settings = await _fcm.requestPermission(
        alert: true,
        badge: true,
        sound: true,
      );

      if (settings.authorizationStatus == AuthorizationStatus.authorized ||
          settings.authorizationStatus == AuthorizationStatus.provisional) {
        if (kDebugMode) print('User granted permission');
        await subscribeToAllUsersBroadcast();
        final uid = FirebaseAuth.instance.currentUser?.uid;
        if (uid != null) await subscribeToUserInbox(uid);
      }

      if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
        final androidPlugin = _localNotifications
            .resolvePlatformSpecificImplementation<
              AndroidFlutterLocalNotificationsPlugin
            >();
        await androidPlugin?.requestNotificationsPermission();
      }
    } catch (e) {
      if (kDebugMode) print('Notification permission flow failed: $e');
    }
  }

  Future<void> subscribeToAllUsersBroadcast() async {
    await _fcm.subscribeToTopic(allAppUsersTopic);
    if (kDebugMode) print('Subscribed to topic: $allAppUsersTopic');
  }

  Future<void> subscribeToTalker(String userId) async {
    await _fcm.subscribeToTopic('talker_$userId');
    if (kDebugMode) print("Subscribed to topic: talker_$userId");
  }

  Future<void> unsubscribeFromTalker(String userId) async {
    await _fcm.unsubscribeFromTopic('talker_$userId');
    if (kDebugMode) print("Unsubscribed from topic: talker_$userId");
  }

  static String userInboxTopic(String uid) => 'user_$uid';

  Future<void> subscribeToUserInbox(String userId) async {
    if (userId.isEmpty) return;
    try {
      await _fcm.subscribeToTopic(userInboxTopic(userId));
      if (kDebugMode) print('Subscribed to topic: ${userInboxTopic(userId)}');
    } catch (e) {
      if (kDebugMode) print('subscribeToUserInbox failed: $e');
    }
  }

  Future<void> unsubscribeFromUserInbox(String userId) async {
    if (userId.isEmpty) return;
    try {
      await _fcm.unsubscribeFromTopic(userInboxTopic(userId));
    } catch (_) {}
  }

  /// Direct FCM to [recipientId] for like / comment / reply. No-ops if the
  /// actor is the recipient or Supabase is not configured.
  Future<void> notifyEpisodeInteraction({
    required String kind,
    required String recipientId,
    required String publisherId,
    required String episodeId,
    required String title,
    required String body,
  }) {
    return _deliverInteractionNotification(
      kind: kind,
      recipientId: recipientId,
      publisherId: publisherId,
      episodeId: episodeId,
      title: title,
      body: body,
    );
  }

  /// Push to the article author on like / comment, or to the comment
  /// author on reply. Skips self-interactions.
  Future<void> notifyArticleInteraction({
    required String kind,
    required String recipientId,
    required String articleId,
    required String title,
    required String body,
    String commentId = '',
  }) async {
    final replyCommentId = commentId.trim();
    if (kind == 'reply' &&
        replyCommentId.isNotEmpty &&
        recipientId.isNotEmpty) {
      final actorId = FirebaseAuth.instance.currentUser?.uid ?? '';
      if (actorId.isNotEmpty && actorId != recipientId) {
        final data = <String, String>{
          'kind': 'reply',
          'type': 'reply',
          'contentType': 'article',
          'articleId': articleId,
          'commentId': replyCommentId,
          'title': title,
          'body': body,
        };
        try {
          await _fanoutUserNotices(
            recipientIds: [recipientId],
            noticeIdFor: (uid) => 'article_reply_${replyCommentId}_$uid',
            title: title,
            body: body,
            data: data,
          );
        } catch (e) {
          if (kDebugMode) print('article reply notice failed: $e');
        }
      }
    }
    await _deliverInteractionNotification(
      kind: kind,
      recipientId: recipientId,
      publisherId: recipientId,
      articleId: articleId,
      commentId: replyCommentId,
      title: title,
      body: body,
    );
  }

  /// Push a congrats / support boost from one listener to another.
  ///
  /// Uses the user-inbox broadcast path. The interaction edge function only
  /// accepts like / comment / reply on the currently deployed version.
  Future<void> notifyListenerCheer({
    required String recipientId,
    required String cheerId,
    required String title,
    required String body,
    String cheerKind = '',
  }) {
    return _deliverCheerViaUserTopic(
      recipientId: recipientId,
      cheerId: cheerId,
      cheerKind: cheerKind,
      title: title,
      body: body,
    );
  }

  /// Tell a talker that someone started following their channel.
  Future<void> notifyCreatorNewFollower({
    required String creatorUserId,
    String channelName = '',
    String followerName = '',
  }) async {
    final actorId = FirebaseAuth.instance.currentUser?.uid ?? '';
    final recipientId = creatorUserId.trim();
    if (actorId.isEmpty || recipientId.isEmpty || actorId == recipientId) {
      return;
    }

    var name = followerName.trim();
    if (name.isEmpty) {
      try {
        final doc = await FirebaseFirestore.instance
            .collection('users')
            .doc(actorId)
            .get();
        name = (doc.data()?['username'] ?? '').toString().trim();
      } catch (_) {}
    }
    if (name.isEmpty) {
      name = (FirebaseAuth.instance.currentUser?.displayName ?? '').trim();
    }
    if (name.isEmpty) {
      final email = (FirebaseAuth.instance.currentUser?.email ?? '').trim();
      name = email.contains('@') ? email.split('@').first : 'Someone';
    }

    final channel = channelName.trim();
    final title = AppTexts.followNotifTitle;
    final body = channel.isEmpty
        ? AppTexts.followNotifBody(name)
        : AppTexts.followNotifBodyChannel(name, channel);
    final data = <String, String>{
      'kind': 'channel_follow',
      'type': 'channel_follow',
      'contentType': 'channel_follow',
      'channelId': recipientId,
      'podcastId': recipientId,
      'followerId': actorId,
      'title': title,
      'body': body,
    };

    try {
      await _fanoutUserNotices(
        recipientIds: [recipientId],
        noticeIdFor: (uid) => 'follow_${actorId}_$uid',
        title: title,
        body: body,
        data: data,
      );
    } catch (e) {
      if (kDebugMode) print('follow user_notice failed: $e');
    }

    final docId = 'follow_${actorId}_$recipientId';
    try {
      await FirebaseFirestore.instance
          .collection(_broadcastCollection)
          .doc(docId)
          .set({
            'topic': userInboxTopic(recipientId),
            'title': title,
            'body': body,
            'kind': 'channel_follow',
            'publisherUserId': actorId,
            'recipientId': recipientId,
            'data': data,
            'createdAt': FieldValue.serverTimestamp(),
            'status': 'pending',
          }, SetOptions(merge: true));
      await _deliverBroadcastViaSupabase(docId);
    } catch (e, st) {
      if (kDebugMode) {
        print('notifyCreatorNewFollower failed: $e\n$st');
      }
    }
  }

  /// Tell both listeners they were drawn into today's head-to-head.
  Future<void> notifyDailyHeadToHead({
    required String challengeId,
    required String hostId,
    required String hostName,
    required String opponentId,
    required String opponentName,
    required int target,
    required int durationHours,
  }) async {
    if (challengeId.isEmpty || hostId.isEmpty || opponentId.isEmpty) return;
    final title = AppTexts.challengeNotifDailyTitle;
    final pairs = [
      (id: hostId, rival: opponentName),
      (id: opponentId, rival: hostName),
    ];
    for (final person in pairs) {
      final body = AppTexts.challengeNotifDailyBody(
        person.rival,
        target,
        durationHours,
      );
      final data = <String, String>{
        'kind': 'challenge_daily',
        'type': 'challenge',
        'challengeId': challengeId,
        'open': 'challenges',
        'title': title,
        'body': body,
      };
      try {
        await _fanoutUserNotices(
          recipientIds: [person.id],
          noticeIdFor: (uid) => 'daily_h2h_${challengeId}_$uid',
          title: title,
          body: body,
          data: data,
        );
      } catch (e) {
        if (kDebugMode) print('daily head-to-head notice failed: $e');
      }
      await notifyChallenge(
        kind: 'challenge_daily',
        recipientId: person.id,
        challengeId: challengeId,
        title: title,
        body: body,
      );
    }
  }

  /// Push to the other duelist on invite / accept / decline / result.
  Future<void> notifyChallenge({
    required String kind,
    required String recipientId,
    required String challengeId,
    required String title,
    required String body,
  }) {
    return _deliverInteractionNotification(
      kind: kind,
      recipientId: recipientId,
      publisherId: recipientId,
      challengeId: challengeId,
      title: title,
      body: body,
    );
  }

  static const _clubWeekdayEn = <int, String>{
    1: 'Monday',
    2: 'Tuesday',
    3: 'Wednesday',
    4: 'Thursday',
    5: 'Friday',
    6: 'Saturday',
    7: 'Sunday',
  };

  static const _clubWeekdayAr = <int, String>{
    1: 'الاثنين',
    2: 'الثلاثاء',
    3: 'الأربعاء',
    4: 'الخميس',
    5: 'الجمعة',
    6: 'السبت',
    7: 'الأحد',
  };

  /// Notify every club member (including the person who set the time).
  ///
  /// Uses three paths so something always shows:
  /// 1) local tray + inbox on this device
  /// 2) Firestore `user_notices` (works even when FCM/Supabase is down)
  /// 3) FCM topic push for other members' devices
  Future<void> notifyClubListenTime({
    required String clubId,
    required String clubName,
    required String listenTimeId,
    required int weekday,
    required int hour,
    required int minute,
    required List<String> memberIds,
    String label = '',
  }) async {
    final actorId = FirebaseAuth.instance.currentUser?.uid ?? '';
    if (actorId.isEmpty || clubId.isEmpty || listenTimeId.isEmpty) return;

    final allMembers = <String>{
      for (final id in memberIds)
        if (id.trim().isNotEmpty) id.trim(),
      actorId,
    };
    final pushRecipients = {...allMembers}..remove(actorId);

    final name = clubName.trim().isEmpty
        ? 'Listening club · نادي الاستماع'
        : clubName.trim();
    final clock =
        '${hour.toString().padLeft(2, '0')}:${minute.toString().padLeft(2, '0')}';
    final day = weekday.clamp(1, 7);
    final dayEn = _clubWeekdayEn[day] ?? 'Monday';
    final dayAr = _clubWeekdayAr[day] ?? 'الاثنين';
    final schedule =
        'Listen together: $dayEn $clock · نستمع معاً: $dayAr $clock';
    final trimmedLabel = label.trim();
    final body = trimmedLabel.isEmpty ? schedule : '$trimmedLabel\n$schedule';
    final title = AppTexts.clubListenScheduledTitle(name);

    final data = <String, String>{
      'kind': 'listening_club',
      'type': 'listening_club',
      'contentType': 'listening_club',
      'clubId': clubId,
      'listenTimeId': listenTimeId,
      'open': 'clubs',
      'title': title,
      'body': body,
    };

    // Always show on the device that just scheduled the time.
    await saveNotificationToInbox(title: title, body: body, data: data);
    await showTrayNotification(
      id: Object.hash('clubtime_local', listenTimeId, actorId) & 0x7fffffff,
      title: title,
      body: body,
      data: data,
    );
    await _markNoticeSeen('clubtime_${listenTimeId}_$actorId');

    try {
      await _fanoutUserNotices(
        recipientIds: allMembers,
        noticeIdFor: (uid) => 'clubtime_${listenTimeId}_$uid',
        title: title,
        body: body,
        data: data,
      );

      if (pushRecipients.isEmpty) return;

      final firestore = FirebaseFirestore.instance;
      final ids = <String>[];
      var batch = firestore.batch();
      var ops = 0;

      Future<void> commitBatch() async {
        if (ops == 0) return;
        await batch.commit();
        batch = firestore.batch();
        ops = 0;
      }

      for (final recipientId in pushRecipients) {
        final docId = 'clubtime_${listenTimeId}_$recipientId';
        ids.add(docId);
        batch.set(firestore.collection(_broadcastCollection).doc(docId), {
          'topic': userInboxTopic(recipientId),
          'title': title,
          'body': body,
          'kind': 'listening_club',
          'publisherUserId': actorId,
          'clubId': clubId,
          'listenTimeId': listenTimeId,
          'recipientId': recipientId,
          'data': data,
          'createdAt': FieldValue.serverTimestamp(),
          'status': 'pending',
        });
        ops++;
        if (ops >= 400) await commitBatch();
      }
      await commitBatch();

      const chunk = 8;
      for (var i = 0; i < ids.length; i += chunk) {
        final end = i + chunk > ids.length ? ids.length : i + chunk;
        await Future.wait(
          ids.sublist(i, end).map(_deliverBroadcastViaSupabase),
        );
      }
    } catch (e, st) {
      if (kDebugMode) {
        print('notifyClubListenTime failed: $e\n$st');
      }
    }
  }

  /// In-app invite so the recipient opens the club from their inbox.
  Future<void> notifyClubInvite({
    required String clubId,
    required String clubName,
    required String recipientId,
    required String actorName,
  }) async {
    await notifyClubInviteMany(
      clubId: clubId,
      clubName: clubName,
      recipientIds: [recipientId],
      actorName: actorName,
    );
  }

  /// Post-listen discussion question for club members.
  Future<void> notifyClubDiscussion({
    required String clubId,
    required String clubName,
    required String discussionId,
    required String question,
    required String episodeTitle,
    required String episodeUuid,
    required List<String> memberIds,
    required String authorName,
  }) async {
    final actorId = FirebaseAuth.instance.currentUser?.uid ?? '';
    if (actorId.isEmpty || clubId.isEmpty || discussionId.isEmpty) return;

    final recipients = <String>{
      for (final id in memberIds)
        if (id.trim().isNotEmpty && id.trim() != actorId) id.trim(),
    };
    if (recipients.isEmpty) return;

    final name = clubName.trim().isEmpty
        ? 'Listening club · نادي الاستماع'
        : clubName.trim();
    final title = AppTexts.clubDiscussionNotifTitle(name);
    final body = AppTexts.clubDiscussionNotifBody(
      authorName.trim().isEmpty ? 'Someone' : authorName.trim(),
      question.trim(),
    );
    final data = <String, String>{
      'kind': 'club_discussion',
      'type': 'club_discussion',
      'contentType': 'listening_club',
      'clubId': clubId,
      'discussionId': discussionId,
      'episodeUuid': episodeUuid,
      'open': 'clubs',
      'title': title,
      'body': body,
    };

    try {
      await _fanoutUserNotices(
        recipientIds: recipients,
        noticeIdFor: (uid) => 'clubdisc_${discussionId}_$uid',
        title: title,
        body: body,
        data: data,
      );

      final firestore = FirebaseFirestore.instance;
      final ids = <String>[];
      var batch = firestore.batch();
      var ops = 0;

      Future<void> commitBatch() async {
        if (ops == 0) return;
        await batch.commit();
        batch = firestore.batch();
        ops = 0;
      }

      for (final recipientId in recipients) {
        final docId = 'clubdisc_${discussionId}_$recipientId';
        ids.add(docId);
        batch.set(firestore.collection(_broadcastCollection).doc(docId), {
          'topic': userInboxTopic(recipientId),
          'title': title,
          'body': body,
          'kind': 'club_discussion',
          'publisherUserId': actorId,
          'clubId': clubId,
          'discussionId': discussionId,
          'recipientId': recipientId,
          'data': data,
          'createdAt': FieldValue.serverTimestamp(),
          'status': 'pending',
        });
        ops++;
        if (ops >= 400) await commitBatch();
      }
      await commitBatch();

      const chunk = 8;
      for (var i = 0; i < ids.length; i += chunk) {
        final end = i + chunk > ids.length ? ids.length : i + chunk;
        await Future.wait(
          ids.sublist(i, end).map(_deliverBroadcastViaSupabase),
        );
      }
    } catch (e, st) {
      if (kDebugMode) {
        print('notifyClubDiscussion failed: $e\n$st');
      }
    }
  }

  /// Invites many listeners at once (skips actor and empty ids).
  Future<int> notifyClubInviteMany({
    required String clubId,
    required String clubName,
    required List<String> recipientIds,
    required String actorName,
  }) async {
    final actorId = FirebaseAuth.instance.currentUser?.uid ?? '';
    if (actorId.isEmpty || clubId.isEmpty) return 0;

    final recipients = <String>{
      for (final id in recipientIds)
        if (id.trim().isNotEmpty && id.trim() != actorId) id.trim(),
    };
    if (recipients.isEmpty) return 0;

    final name = clubName.trim().isEmpty
        ? 'Listening club · نادي الاستماع'
        : clubName.trim();
    final inviter = actorName.trim().isEmpty ? 'Someone' : actorName.trim();
    final title = AppTexts.clubInviteNotifTitle;
    final body = AppTexts.clubInviteNotifBody(inviter, name);
    final data = <String, String>{
      'kind': 'club_invite',
      'type': 'club_invite',
      'contentType': 'listening_club',
      'clubId': clubId,
      'open': 'clubs',
      'title': title,
      'body': body,
    };

    try {
      // Firestore fan-out so invites still appear when FCM delivery fails.
      final stamp = DateTime.now().millisecondsSinceEpoch;
      await _fanoutUserNotices(
        recipientIds: recipients,
        noticeIdFor: (uid) => 'clubinvite_${clubId}_${uid}_$stamp',
        title: title,
        body: body,
        data: data,
      );

      final firestore = FirebaseFirestore.instance;
      final ids = <String>[];
      var batch = firestore.batch();
      var ops = 0;

      Future<void> commitBatch() async {
        if (ops == 0) return;
        await batch.commit();
        batch = firestore.batch();
        ops = 0;
      }

      for (final recipientId in recipients) {
        final docId = 'clubinvite_${clubId}_${recipientId}_$stamp';
        ids.add(docId);
        batch.set(firestore.collection(_broadcastCollection).doc(docId), {
          'topic': userInboxTopic(recipientId),
          'title': title,
          'body': body,
          'kind': 'club_invite',
          'publisherUserId': actorId,
          'clubId': clubId,
          'recipientId': recipientId,
          'data': data,
          'createdAt': FieldValue.serverTimestamp(),
          'status': 'pending',
        });
        ops++;
        if (ops >= 400) await commitBatch();
      }
      await commitBatch();

      const chunk = 8;
      for (var i = 0; i < ids.length; i += chunk) {
        final end = i + chunk > ids.length ? ids.length : i + chunk;
        await Future.wait(
          ids.sublist(i, end).map(_deliverBroadcastViaSupabase),
        );
      }
      return recipients.length;
    } catch (e, st) {
      if (kDebugMode) {
        print('notifyClubInviteMany failed: $e\n$st');
      }
      rethrow;
    }
  }

  static const _userNoticesSeenKey = 'user_notices_seen_ids_v1';
  StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? _userNoticesSub;

  Future<void> _markNoticeSeen(String noticeId) async {
    if (noticeId.isEmpty) return;
    final prefs = await SharedPreferences.getInstance();
    final seen = {...?prefs.getStringList(_userNoticesSeenKey)};
    if (!seen.add(noticeId)) return;
    final trimmed = seen.length > 250
        ? seen.skip(seen.length - 250).toList()
        : seen.toList();
    await prefs.setStringList(_userNoticesSeenKey, trimmed);
  }

  Future<bool> _claimNoticeId(String noticeId) async {
    if (noticeId.isEmpty) return true;
    final prefs = await SharedPreferences.getInstance();
    final seen = {...?prefs.getStringList(_userNoticesSeenKey)};
    if (!seen.add(noticeId)) return false;
    final trimmed = seen.length > 250
        ? seen.skip(seen.length - 250).toList()
        : seen.toList();
    await prefs.setStringList(_userNoticesSeenKey, trimmed);
    return true;
  }

  Future<void> showTrayNotification({
    required int id,
    required String title,
    required String body,
    Map<String, dynamic>? data,
  }) async {
    if (kIsWeb) return;
    final isMobile =
        defaultTargetPlatform == TargetPlatform.android ||
        defaultTargetPlatform == TargetPlatform.iOS;
    if (!isMobile) return;
    try {
      await _localNotifications.show(
        id: id,
        title: title.trim().isEmpty ? 'Notification' : title.trim(),
        body: body.trim().isEmpty ? ' ' : body.trim(),
        notificationDetails: NotificationDetails(
          android: AndroidNotificationDetails(
            _channel.id,
            _channel.name,
            channelDescription: _channel.description,
            icon: '@mipmap/logo',
            channelShowBadge: true,
            importance: Importance.high,
            priority: Priority.high,
          ),
          iOS: const DarwinNotificationDetails(
            presentAlert: true,
            presentBadge: true,
            presentSound: true,
          ),
        ),
        payload: data == null ? null : jsonEncode(data),
      );
    } catch (e, st) {
      if (kDebugMode) print('showTrayNotification failed: $e\n$st');
    }
  }

  Future<void> _fanoutUserNotices({
    required Iterable<String> recipientIds,
    required String Function(String uid) noticeIdFor,
    required String title,
    required String body,
    required Map<String, String> data,
  }) async {
    final firestore = FirebaseFirestore.instance;
    var batch = firestore.batch();
    var ops = 0;

    Future<void> commit() async {
      if (ops == 0) return;
      await batch.commit();
      batch = firestore.batch();
      ops = 0;
    }

    for (final uid in recipientIds) {
      if (uid.isEmpty) continue;
      final noticeId = noticeIdFor(uid);
      final ref = firestore
          .collection('user_notices')
          .doc(uid)
          .collection('items')
          .doc(noticeId);
      batch.set(ref, {
        'title': title,
        'body': body,
        'kind': data['kind'] ?? '',
        'data': data,
        'createdAt': FieldValue.serverTimestamp(),
      });
      ops++;
      if (ops >= 400) await commit();
    }
    await commit();
  }

  Future<void> _stopUserNoticesWatch() async {
    await _userNoticesSub?.cancel();
    _userNoticesSub = null;
  }

  Future<void> _startUserNoticesWatch(String uid) async {
    await _stopUserNoticesWatch();
    if (uid.isEmpty) return;

    _userNoticesSub = FirebaseFirestore.instance
        .collection('user_notices')
        .doc(uid)
        .collection('items')
        .orderBy('createdAt', descending: true)
        .limit(40)
        .snapshots()
        .listen(
          (snap) async {
            for (final doc in snap.docs) {
              if (!await _claimNoticeId(doc.id)) continue;

              final raw = doc.data();
              final createdAt = raw['createdAt'];
              if (await createdBeforeInboxClear(createdAt)) continue;
              if (createdAt is Timestamp) {
                final age = DateTime.now().difference(createdAt.toDate());
                if (age > const Duration(hours: 48)) continue;
              } else {
                // Server timestamp may still be null on the creating device.
                // Still show — creator already marked their own notice seen.
              }

              final title = raw['title']?.toString() ?? '';
              final body = raw['body']?.toString() ?? '';
              final dataRaw = raw['data'];
              final data = <String, dynamic>{
                if (dataRaw is Map)
                  ...dataRaw.map((k, v) => MapEntry(k.toString(), v)),
              };
              if (title.isEmpty && body.isEmpty) continue;

              await saveNotificationToInbox(
                title: title,
                body: body,
                data: data,
              );
              await showTrayNotification(
                id: Object.hash('user_notice', doc.id) & 0x7fffffff,
                title: title,
                body: body,
                data: data,
              );

              final kind = (data['kind'] ?? raw['kind'])?.toString() ?? '';
              if (kind == 'listening_club' ||
                  kind == 'club_invite' ||
                  kind == 'club_discussion') {
                unawaited(ClubListenReminders.syncForCurrentUser());
              }
            }
          },
          onError: (Object e, StackTrace st) {
            if (kDebugMode) print('user_notices watch failed: $e\n$st');
          },
        );
  }

  Future<bool> _deliverInteractionNotification({
    required String kind,
    required String recipientId,
    required String publisherId,
    required String title,
    required String body,
    String episodeId = '',
    String articleId = '',
    String commentId = '',
    String challengeId = '',
    String cheerId = '',
    String cheerKind = '',
  }) async {
    final actorId = FirebaseAuth.instance.currentUser?.uid;
    if (actorId == null || recipientId.isEmpty) {
      return false;
    }
    if (challengeId.isEmpty && publisherId.isEmpty && cheerId.isEmpty) {
      return false;
    }
    if (episodeId.isEmpty &&
        articleId.isEmpty &&
        challengeId.isEmpty &&
        cheerId.isEmpty) {
      return false;
    }
    if (actorId == recipientId) return false;
    if (!isSupabaseReady) return false;

    final trimmedTitle = title.trim();
    final trimmedBody = body.trim();
    if (trimmedTitle.isEmpty && trimmedBody.isEmpty) return false;

    try {
      final idToken = await FirebaseAuth.instance.currentUser?.getIdToken();
      if (idToken == null || idToken.isEmpty) return false;

      final response = await Supabase.instance.client.functions.invoke(
        'deliver-interaction-notification',
        body: {
          'kind': kind,
          'recipientId': recipientId,
          'publisherId': publisherId,
          if (articleId.isNotEmpty) 'articleId': articleId,
          if (commentId.isNotEmpty) 'commentId': commentId,
          if (episodeId.isNotEmpty) 'episodeId': episodeId,
          if (challengeId.isNotEmpty) 'challengeId': challengeId,
          if (cheerId.isNotEmpty) 'cheerId': cheerId,
          if (cheerKind.isNotEmpty) 'cheerKind': cheerKind,
          'title': trimmedTitle.isEmpty ? 'Notification' : trimmedTitle,
          'body': trimmedBody,
        },
        headers: {'Authorization': 'Bearer $idToken'},
      );
      final ok = response.status >= 200 && response.status < 300;
      if (!ok && kDebugMode) {
        if (kDebugMode) {
          print(
            'deliver-interaction-notification status=${response.status} '
            'data=${response.data}',
          );
        }
      }
      return ok;
    } catch (e, st) {
      if (kDebugMode) {
        print('deliver-interaction-notification error: $e\n$st');
      }
      return false;
    }
  }

  Future<int> remainingWeeklyNewEpisodeBroadcasts(
    String publisherUserId,
  ) async {
    try {
      final snap = await FirebaseFirestore.instance
          .collection('podcasts')
          .doc(publisherUserId)
          .get();
      final quota = snap.data()?[EpisodeBroadcastQuota.podcastField];
      final map = quota is Map ? Map<String, dynamic>.from(quota) : null;
      return EpisodeBroadcastQuota.remainingFromQuota(map);
    } catch (e) {
      if (kDebugMode) {
        print('remainingWeeklyNewEpisodeBroadcasts error: $e');
      }
      return EpisodeBroadcastQuota.maxPerWeek;
    }
  }

  /// Broadcast a new channel to every listener. One notification per talker.
  Future<NewEpisodeNotifyResult> queueAllUsersNewChannel({
    required String publisherUserId,
    required String channelName,
  }) async {
    final name = channelName.trim();
    if (publisherUserId.isEmpty || name.isEmpty) {
      return NewEpisodeNotifyResult.failed;
    }

    const title = 'New channel · قناة جديدة';
    final body = '$name is now on Rawi · $name الآن على راوي';
    final data = <String, dynamic>{
      'podcastId': publisherUserId,
      'channelId': publisherUserId,
      'type': 'new_channel',
      'kind': 'new_channel',
      'contentType': 'channel',
      'title': title,
      'body': body,
    };
    final docId = 'channel_$publisherUserId';

    try {
      final firestore = FirebaseFirestore.instance;
      final broadcastRef = firestore
          .collection(_broadcastCollection)
          .doc(docId);

      final result = await firestore.runTransaction((tx) async {
        final existing = await tx.get(broadcastRef);
        if (existing.exists) {
          final status = existing.data()?['status']?.toString();
          if (status == 'sent' || status == 'pending') {
            return NewEpisodeNotifyResult.alreadyQueued;
          }
        }

        tx.set(broadcastRef, {
          'topic': allAppUsersTopic,
          'title': title,
          'body': body,
          'kind': 'new_channel',
          'data': data,
          'publisherUserId': publisherUserId,
          'createdAt': FieldValue.serverTimestamp(),
          'status': 'pending',
        });
        return NewEpisodeNotifyResult.queued;
      });

      if (result == NewEpisodeNotifyResult.queued ||
          result == NewEpisodeNotifyResult.alreadyQueued) {
        await _deliverBroadcastViaSupabase(docId);
      }
      return result;
    } catch (e, st) {
      if (kDebugMode) {
        print('queueAllUsersNewChannel error: $e\n$st');
      }
      return NewEpisodeNotifyResult.failed;
    }
  }

  /// Queues an FCM broadcast so every listener sees this episode.
  ///
  /// Pass [consumeQuota] `false` for the automatic "episode just published"
  /// broadcast so it does not use the weekly announce allowance.
  Future<NewEpisodeNotifyResult> queueAllUsersNewEpisode({
    required String publisherUserId,
    required String episodeUuid,
    required String episodeTitle,
    String? podcastDisplayName,
    String? notificationTitle,
    String? notificationBody,
    bool consumeQuota = true,
  }) async {
    final name = podcastDisplayName?.trim();
    final label = (name != null && name.isNotEmpty) ? name : 'بودكاست';
    final episode = episodeTitle.trim();
    if (episode.isEmpty) return NewEpisodeNotifyResult.failed;

    final customTitle = notificationTitle?.trim();
    final customBody = notificationBody?.trim();
    final title = (customTitle != null && customTitle.isNotEmpty)
        ? customTitle
        : (consumeQuota
              ? 'حلقة جديدة من $label'
              : 'New episode from $label · حلقة جديدة من $label');
    final body = (customBody != null && customBody.isNotEmpty)
        ? customBody
        : episode;

    final data = <String, dynamic>{
      'podcastId': publisherUserId,
      'episodeId': episodeUuid,
      'channelId': publisherUserId,
      'type': 'new_episode',
      'kind': 'new_episode',
      'title': title,
      'body': body,
    };

    try {
      final weekKey = EpisodeBroadcastQuota.weekKey();
      // One announcement per episode per week; weekly cap still applies across episodes.
      final docId = consumeQuota
          ? '${publisherUserId}_${episodeUuid}_$weekKey'
          : '${publisherUserId}_${episodeUuid}_publish';
      final firestore = FirebaseFirestore.instance;
      final broadcastRef = firestore
          .collection(_broadcastCollection)
          .doc(docId);
      final podcastRef = firestore.collection('podcasts').doc(publisherUserId);

      final result = await firestore.runTransaction((tx) async {
        final existing = await tx.get(broadcastRef);
        if (existing.exists) {
          final status = existing.data()?['status']?.toString();
          if (status == 'sent' || status == 'pending') {
            return NewEpisodeNotifyResult.alreadyQueued;
          }
        }

        if (!consumeQuota) {
          // Auto-publish pings followers only (`talker_{uid}`).
          // Manual announce still uses [allAppUsersTopic] below.
          tx.set(broadcastRef, {
            'topic': 'talker_$publisherUserId',
            'title': title,
            'body': body,
            'kind': 'new_episode',
            'data': data,
            'publisherUserId': publisherUserId,
            'episodeUuid': episodeUuid,
            'createdAt': FieldValue.serverTimestamp(),
            'status': 'pending',
          });
          return NewEpisodeNotifyResult.queued;
        }

        final podcastSnap = await tx.get(podcastRef);
        var used = 0;
        if (podcastSnap.exists) {
          final rawQuota = podcastSnap
              .data()?[EpisodeBroadcastQuota.podcastField];
          final quotaMap = rawQuota is Map
              ? Map<String, dynamic>.from(rawQuota)
              : <String, dynamic>{};
          used = EpisodeBroadcastQuota.countForWeek(quotaMap);
          if (used >= EpisodeBroadcastQuota.maxPerWeek) {
            return NewEpisodeNotifyResult.quotaExceeded;
          }
        }

        tx.set(broadcastRef, {
          'topic': allAppUsersTopic,
          'title': title,
          'body': body,
          'data': data,
          'publisherUserId': publisherUserId,
          'episodeUuid': episodeUuid,
          'createdAt': FieldValue.serverTimestamp(),
          'status': 'pending',
          'weekKey': weekKey,
        });

        if (podcastSnap.exists) {
          tx.update(podcastRef, {
            EpisodeBroadcastQuota.podcastField: {
              'weekKey': weekKey,
              'count': used + 1,
              'updatedAt': FieldValue.serverTimestamp(),
            },
          });
        }

        return NewEpisodeNotifyResult.queued;
      });

      if (result == NewEpisodeNotifyResult.queued) {
        final delivered = await _deliverBroadcastViaSupabase(docId);
        if (!delivered) {
          // Keep Firestore row as pending so it can be retried; still treat as queued
          // for UX (quota already consumed).
          if (kDebugMode) {
            print(
              'Supabase deliver-episode-broadcast failed for $docId '
              '(doc left pending for retry).',
            );
          }
        }
      } else if (result == NewEpisodeNotifyResult.alreadyQueued) {
        // Previous attempt may still be pending — try delivery again.
        await _deliverBroadcastViaSupabase(docId);
      }

      return result;
    } catch (e, st) {
      if (kDebugMode) {
        print('queueAllUsersNewEpisode error: $e\n$st');
      }
      return NewEpisodeNotifyResult.failed;
    }
  }

  /// How many all-users episode suggestions this listener can still send today.
  Future<int> remainingDailyListenerSuggestions(String uid) async {
    try {
      final snap = await FirebaseFirestore.instance
          .collection('users')
          .doc(uid)
          .get();
      final quota = snap.data()?[ListenerSuggestQuota.userField];
      final map = quota is Map ? Map<String, dynamic>.from(quota) : null;
      return ListenerSuggestQuota.remainingFromQuota(map);
    } catch (e) {
      if (kDebugMode) {
        print('remainingDailyListenerSuggestions error: $e');
      }
      return ListenerSuggestQuota.maxPerDay;
    }
  }

  /// Queues an FCM broadcast so every listener sees this episode suggestion.
  Future<NewEpisodeNotifyResult> queueListenerSuggestion({
    required String episodeUuid,
    required String episodeTitle,
    String? channelId,
    String? contentType,
  }) async {
    final suggesterId = FirebaseAuth.instance.currentUser?.uid;
    if (suggesterId == null || suggesterId.isEmpty) {
      return NewEpisodeNotifyResult.failed;
    }
    final episode = episodeTitle.trim();
    if (episodeUuid.trim().isEmpty || episode.isEmpty) {
      return NewEpisodeNotifyResult.failed;
    }

    final title = AppTexts.listenerSuggestNotificationTitle;
    final body = episode;
    final publisher = channelId?.trim() ?? '';
    final data = <String, dynamic>{
      'episodeId': episodeUuid,
      'uuid': episodeUuid,
      if (publisher.isNotEmpty) 'podcastId': publisher,
      if (publisher.isNotEmpty) 'channelId': publisher,
      'type': 'listener_suggestion',
      'kind': 'listener_suggestion',
      if (contentType != null && contentType.trim().isNotEmpty)
        'contentType': contentType.trim(),
      'suggesterId': suggesterId,
      'title': title,
      'body': body,
    };

    try {
      final dayKey = ListenerSuggestQuota.dayKey();
      final docId = 'suggest_${suggesterId}_$dayKey';
      final firestore = FirebaseFirestore.instance;
      final broadcastRef = firestore
          .collection(_broadcastCollection)
          .doc(docId);
      final userRef = firestore.collection('users').doc(suggesterId);

      final result = await firestore.runTransaction((tx) async {
        final existing = await tx.get(broadcastRef);
        if (existing.exists) {
          final status = existing.data()?['status']?.toString();
          if (status == 'sent' || status == 'pending') {
            return NewEpisodeNotifyResult.alreadyQueued;
          }
        }

        final userSnap = await tx.get(userRef);
        final rawQuota = userSnap.data()?[ListenerSuggestQuota.userField];
        final quotaMap = rawQuota is Map
            ? Map<String, dynamic>.from(rawQuota)
            : <String, dynamic>{};
        final used = ListenerSuggestQuota.countForDay(quotaMap);
        if (used >= ListenerSuggestQuota.maxPerDay) {
          return NewEpisodeNotifyResult.quotaExceeded;
        }

        tx.set(broadcastRef, {
          'topic': allAppUsersTopic,
          'title': title,
          'body': body,
          'data': data,
          'kind': 'listener_suggestion',
          'publisherUserId': suggesterId,
          'episodeUuid': episodeUuid,
          'createdAt': FieldValue.serverTimestamp(),
          'status': 'pending',
          'dayKey': dayKey,
        });

        tx.set(userRef, {
          ListenerSuggestQuota.userField: {
            'dayKey': dayKey,
            'count': used + 1,
            'updatedAt': FieldValue.serverTimestamp(),
          },
        }, SetOptions(merge: true));

        return NewEpisodeNotifyResult.queued;
      });

      if (result == NewEpisodeNotifyResult.queued) {
        await saveNotificationToInbox(title: title, body: body, data: data);
        final delivered = await _deliverBroadcastViaSupabase(docId);
        if (!delivered && kDebugMode) {
          if (kDebugMode) {
            print(
              'Supabase deliver-episode-broadcast failed for $docId '
              '(doc left pending for retry).',
            );
          }
        }
      } else if (result == NewEpisodeNotifyResult.alreadyQueued) {
        await _deliverBroadcastViaSupabase(docId);
      }

      return result;
    } catch (e, st) {
      if (kDebugMode) {
        print('queueListenerSuggestion error: $e\n$st');
      }
      return NewEpisodeNotifyResult.failed;
    }
  }

  Future<void> _deliverCheerViaUserTopic({
    required String recipientId,
    required String cheerId,
    required String cheerKind,
    required String title,
    required String body,
  }) async {
    final fromId = FirebaseAuth.instance.currentUser?.uid ?? '';
    if (fromId.isEmpty || recipientId.isEmpty || cheerId.isEmpty) return;

    final trimmedTitle = title.trim().isEmpty
        ? AppTexts.homeTopListenersCheerNotifTitle
        : title.trim();
    final trimmedBody = body.trim();
    if (trimmedBody.isEmpty) return;

    final kind = cheerKind.trim().isEmpty
        ? 'listener_cheer'
        : 'listener_cheer_$cheerKind';
    final docId = 'cheer_$cheerId';
    try {
      await FirebaseFirestore.instance
          .collection(_broadcastCollection)
          .doc(docId)
          .set({
            'topic': userInboxTopic(recipientId),
            'title': trimmedTitle,
            'body': trimmedBody,
            'kind': 'listener_cheer',
            'publisherUserId': fromId,
            'data': {
              'kind': kind,
              'type': kind,
              'cheerId': cheerId,
              'contentType': 'listener_cheer',
              'title': trimmedTitle,
              'body': trimmedBody,
            },
            'createdAt': FieldValue.serverTimestamp(),
            'status': 'pending',
          });
      await _deliverBroadcastViaSupabase(docId);
    } catch (e, st) {
      if (kDebugMode) {
        print('deliver cheer via user topic failed: $e\n$st');
      }
    }
  }

  Future<bool> _deliverBroadcastViaSupabase(String broadcastId) async {
    if (!isSupabaseReady) {
      if (kDebugMode) {
        print(
          'Supabase not configured — cannot deliver broadcast $broadcastId. '
          'Set SUPABASE_URL and SUPABASE_ANON_KEY.',
        );
      }
      return false;
    }

    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) return false;
      final idToken = await user.getIdToken();
      if (idToken == null || idToken.isEmpty) return false;

      final response = await Supabase.instance.client.functions.invoke(
        'deliver-episode-broadcast',
        body: {'broadcastId': broadcastId},
        headers: {'Authorization': 'Bearer $idToken'},
      );

      if (response.status >= 200 && response.status < 300) {
        return true;
      }
      if (kDebugMode) {
        print(
          'deliver-episode-broadcast status=${response.status} data=${response.data}',
        );
      }
      return false;
    } catch (e, st) {
      if (kDebugMode) {
        print('deliver-episode-broadcast error: $e\n$st');
      }
      return false;
    }
  }
}
