import 'dart:convert';
import 'package:dio/dio.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:liste/core/routes/app_router.dart';
import 'package:liste/core/routes/routes.dart';
import 'package:shared_preferences/shared_preferences.dart';

class NotificationService {
  static final NotificationService _instance = NotificationService._internal();

  factory NotificationService() => _instance;

  NotificationService._internal();

  final FirebaseMessaging _fcm = FirebaseMessaging.instance;
  final FlutterLocalNotificationsPlugin _localNotifications =
      FlutterLocalNotificationsPlugin();
  final Dio _dio = Dio();
  static const String _notificationInboxKey = 'listener_notification_inbox_v1';
  static const String _notificationUnreadCountKey =
      'listener_notification_unread_count_v1';
  static final ValueNotifier<int> unreadCountNotifier = ValueNotifier<int>(0);

  static const AndroidNotificationChannel _channel = AndroidNotificationChannel(
    'high_importance_channel',
    'High Importance Notifications',
    description: 'This channel is used for important notifications.',
    importance: Importance.high,
  );

  Future<void> init() async {
    await syncUnreadCountFromStorage();
    NotificationSettings settings = await _fcm.requestPermission(
      alert: true,
      badge: true,
      sound: true,
    );

    if (settings.authorizationStatus == AuthorizationStatus.authorized) {
      if (kDebugMode) print('User granted permission');
    }

    const AndroidInitializationSettings initializationSettingsAndroid =
        AndroidInitializationSettings('@mipmap/logo');

    await _localNotifications.initialize(
     settings: InitializationSettings(android: initializationSettingsAndroid),
      onDidReceiveNotificationResponse: (details) {
        if (details.payload != null) {
          final data = jsonDecode(details.payload!);
          _handleNotificationData(data);
        }
      },
    );

    await _localNotifications
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >()
        ?.createNotificationChannel(_channel);

    FirebaseMessaging.onMessage.listen((RemoteMessage message) {
      RemoteNotification? notification = message.notification;
      AndroidNotification? android = message.notification?.android;
      final title = notification?.title ?? (message.data['title']?.toString() ?? 'Notification');
      final body = notification?.body ?? (message.data['body']?.toString() ?? '');
      saveNotificationToInbox(
        title: title,
        body: body,
        data: message.data,
      );

      if (notification != null && android != null && !kIsWeb) {
        _localNotifications.show(
          id: notification.hashCode,
          title: notification.title,
          body: notification.body,
          notificationDetails: NotificationDetails(
            android: AndroidNotificationDetails(
              _channel.id,
              _channel.name,
              channelDescription: _channel.description,
              icon: '@mipmap/logo',
            ),
          ),
          payload: jsonEncode(message.data),
        );
      }
    });

    FirebaseMessaging.onMessageOpenedApp.listen((RemoteMessage message) {
      _handleNotificationData(message.data);
    });

    RemoteMessage? initialMessage = await _fcm.getInitialMessage();
    if (initialMessage != null) {
      _handleNotificationData(initialMessage.data);
    }
  }

  void _handleNotificationData(Map<String, dynamic> data) {
    if (data['episodeId'] != null) {
      final episodeId = data['episodeId'];
      AppRouter.instance.router.go(
        "${Routes.listenerHome}?episodeId=$episodeId",
      );
    } else if (data['podcastId'] != null) {
      AppRouter.instance.router.go(
        "${Routes.listenerHome}?podcastId=${data['podcastId']}",
      );
    }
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

  Future<void> subscribeToPodcast(String podcastId) async {
    await _fcm.subscribeToTopic('podcast_$podcastId');
    if (kDebugMode) print("Subscribed to topic: podcast_$podcastId");
  }

  Future<void> unsubscribeFromPodcast(String podcastId) async {
    await _fcm.unsubscribeFromTopic('podcast_$podcastId');
    if (kDebugMode) print("Unsubscribed from topic: podcast_$podcastId");
  }

  Future<void> subscribeToTalker(String userId) async {
    await _fcm.subscribeToTopic('talker_$userId');
    if (kDebugMode) print("Subscribed to topic: talker_$userId");
  }

  Future<void> unsubscribeFromTalker(String userId) async {
    await _fcm.unsubscribeFromTopic('talker_$userId');
    if (kDebugMode) print("Unsubscribed from topic: talker_$userId");
  }

  Future<void> sendNotification({
    required String topic,
    required String title,
    required String body,
    Map<String, dynamic>? data,
  }) async {
    try {
      final response = await _dio.post(
        'http://207.154.231.40:3000/send-notification',
        data: {
          "topic": topic,
          "title": title,
          "body": body,
          "data": data ?? {},
        },
      );

      if (kDebugMode) {
        print("Server Response: ${response.data}");
      }
    } catch (e) {
      if (kDebugMode) print("Error sending notification: $e");
    }
  }
}
