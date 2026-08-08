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
    final parts = message.data.entries
        .map((e) => '${e.key}=${e.value}')
        .toList()
      ..sort();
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
      title = _dataString(data, const [
            'title',
            'notification_title',
            'subject',
            'headline',
            'head_line',
          ]) ??
          '';
    }
    if (body.isEmpty) {
      body = _dataString(data, const [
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
    final hasTitle = _dataString(out, const ['title', 'notification_title']) != null;
    final hasBody = _dataString(out, const ['body', 'message', 'content']) != null;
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
    final launchDetails =
        await _localNotifications.getNotificationAppLaunchDetails();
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
            AndroidFlutterLocalNotificationsPlugin>();
    await androidPlugin?.createNotificationChannel(_channel);

    FirebaseMessaging.onMessage.listen((RemoteMessage message) async {
      final tb = extractTitleBodyFromRemoteMessage(message);
      final title = tb.key;
      final body = tb.value;
      final dataForStorage = inboxDataWithText(message, title, body);

      await saveNotificationToInbox(
        title: title,
        body: body,
        data: dataForStorage,
      );

      final isMobile = !kIsWeb &&
          (defaultTargetPlatform == TargetPlatform.android ||
              defaultTargetPlatform == TargetPlatform.iOS);
      if (!isMobile) return;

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
      _handleNotificationData(message.data);
    });

    final RemoteMessage? initialMessage = await _fcm.getInitialMessage();
    if (initialMessage != null) {
      final dedupe = _dedupeKeyForFcmMessage(initialMessage);
      if (prefs.getString(_handledFcmInitialDedupeKey) != dedupe) {
        await prefs.setString(_handledFcmInitialDedupeKey, dedupe);
        _handleNotificationData(initialMessage.data);
      }
    }
  }

  /// Parses `data` stored on each inbox row by [saveNotificationToInbox].
  static Map<String, dynamic> payloadFromInboxRow(Map<String, dynamic> row) {
    final out = <String, dynamic>{};
    final raw = row['data'];
    if (raw is Map) {
      out.addAll(
        raw.map((k, v) => MapEntry(k.toString(), v)),
      );
    } else if (raw is String && raw.trim().isNotEmpty) {
      try {
        final decoded = jsonDecode(raw);
        if (decoded is Map) {
          out.addAll(
            decoded.map((k, v) => MapEntry(k.toString(), v)),
          );
        }
      } catch (_) {}
    }
    // Fall back to top-level keys if nested `data` was missing.
    for (final key in const [
      'episodeId',
      'uuid',
      'channelId',
      'podcastId',
      'type',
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
      final channelRaw = data['channelId'] ?? data['podcastId'];
      final channelId = channelRaw?.toString() ?? '';
      final type = data['type']?.toString() ?? '';
      // Bust GoRouter page reuse when reopening the same episode from inbox.
      final nav = DateTime.now().millisecondsSinceEpoch.toString();

      if (episodeId != null && episodeId.toString().isNotEmpty) {
        AppRouter.instance.router.go(
          Uri(
            path: Routes.listenerHome,
            queryParameters: {
              'episodeId': episodeId.toString(),
              'type': type,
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

  static Future<void> saveNotificationToInbox({
    required String title,
    required String body,
    Map<String, dynamic>? data,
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

    current.insert(0, {
      'title': title,
      'body': body,
      'timestamp': DateTime.now().millisecondsSinceEpoch,
      'data': data ?? <String, dynamic>{},
    });

    if (current.length > 120) {
      current.removeRange(120, current.length);
    }

    await prefs.setString(_notificationInboxKey, jsonEncode(current));
    await prefs.setInt(
      _notificationUnreadCountKey,
      unreadCountNotifier.value + 1,
    );
    unreadCountNotifier.value = unreadCountNotifier.value + 1;
  }

  static Future<List<Map<String, dynamic>>> getInboxNotifications() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_notificationInboxKey);
    if (raw == null || raw.isEmpty) return <Map<String, dynamic>>[];
    try {
      final decoded = jsonDecode(raw) as List<dynamic>;
      return decoded
          .map((e) => Map<String, dynamic>.from(e as Map))
          .toList();
    } catch (_) {
      return <Map<String, dynamic>>[];
    }
  }

  static Future<void> clearInboxNotifications() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_notificationInboxKey);
    await prefs.setInt(_notificationUnreadCountKey, 0);
    unreadCountNotifier.value = 0;
  }

  /// Logout / delete account: inbox + cold-start dedupe so the next user is clean.
  static Future<void> clearListenerNotificationSession() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_handledFcmInitialDedupeKey);
    await prefs.remove(_handledLocalLaunchDedupeKey);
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
      }

      if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
        final androidPlugin = _localNotifications
            .resolvePlatformSpecificImplementation<
                AndroidFlutterLocalNotificationsPlugin>();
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

  /// How many all-users new-episode broadcasts this talker can still send this week.
  Future<int> remainingWeeklyNewEpisodeBroadcasts(String publisherUserId) async {
    try {
      final snap = await FirebaseFirestore.instance
          .collection('podcasts')
          .doc(publisherUserId)
          .get();
      final quota = snap.data()?[EpisodeBroadcastQuota.podcastField];
      final map = quota is Map
          ? Map<String, dynamic>.from(quota)
          : null;
      return EpisodeBroadcastQuota.remainingFromQuota(map);
    } catch (e) {
      if (kDebugMode) {
        print('remainingWeeklyNewEpisodeBroadcasts error: $e');
      }
      return EpisodeBroadcastQuota.maxPerWeek;
    }
  }

  /// transaction on `podcasts/{publisherUserId}`.
  Future<NewEpisodeNotifyResult> queueAllUsersNewEpisode({
    required String publisherUserId,
    required String episodeUuid,
    required String episodeTitle,
    String? podcastDisplayName,
    String? notificationTitle,
    String? notificationBody,
  }) async {
    final name = podcastDisplayName?.trim();
    final label = (name != null && name.isNotEmpty) ? name : 'بودكاست';
    final episode = episodeTitle.trim();
    if (episode.isEmpty) return NewEpisodeNotifyResult.failed;

    final customTitle = notificationTitle?.trim();
    final customBody = notificationBody?.trim();
    final title = (customTitle != null && customTitle.isNotEmpty)
        ? customTitle
        : 'حلقة جديدة من $label';
    final body = (customBody != null && customBody.isNotEmpty)
        ? customBody
        : episode;

    final data = <String, dynamic>{
      'podcastId': publisherUserId,
      'episodeId': episodeUuid,
      'channelId': publisherUserId,
      'type': 'new_episode',
    };

    try {
      final weekKey = EpisodeBroadcastQuota.weekKey();
      // One announcement per episode per week; weekly cap still applies across episodes.
      final docId = '${publisherUserId}_${episodeUuid}_$weekKey';
      final firestore = FirebaseFirestore.instance;
      final broadcastRef =
          firestore.collection(_broadcastCollection).doc(docId);
      final podcastRef = firestore.collection('podcasts').doc(publisherUserId);

      final result = await firestore.runTransaction((tx) async {
        final existing = await tx.get(broadcastRef);
        if (existing.exists) {
          final status = existing.data()?['status']?.toString();
          if (status == 'sent' || status == 'pending') {
            return NewEpisodeNotifyResult.alreadyQueued;
          }
        }

        final podcastSnap = await tx.get(podcastRef);
        final rawQuota =
            podcastSnap.data()?[EpisodeBroadcastQuota.podcastField];
        final quotaMap = rawQuota is Map
            ? Map<String, dynamic>.from(rawQuota)
            : <String, dynamic>{};
        final used = EpisodeBroadcastQuota.countForWeek(quotaMap);
        if (used >= EpisodeBroadcastQuota.maxPerWeek) {
          return NewEpisodeNotifyResult.quotaExceeded;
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

        tx.set(
          podcastRef,
          {
            EpisodeBroadcastQuota.podcastField: {
              'weekKey': weekKey,
              'count': used + 1,
              'updatedAt': FieldValue.serverTimestamp(),
            },
          },
          SetOptions(merge: true),
        );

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

  /// Calls Supabase Edge Function to send FCM for a pending broadcast doc.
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
