import 'dart:async';
import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:liste/core/utils/app_texts.dart';
import 'package:liste/screens/listener_flow/clubs/listening_club_models.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

/// Schedules local reminders for weekly club listen times (at start + 15 min early).
class ClubListenReminders {
  ClubListenReminders._();

  static const _prefsKey = 'club_listen_reminder_ids_v1';
  static const _lead = Duration(minutes: 15);

  static FlutterLocalNotificationsPlugin? _plugin;
  static bool _tzReady = false;
  static bool _attached = false;
  static StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? _clubsSub;

  static bool get isReady => _attached && _plugin != null;

  static Future<void> attach(FlutterLocalNotificationsPlugin plugin) async {
    _plugin = plugin;
    await _ensureTz();
    try {
      final android = plugin.resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin>();
      await android?.requestNotificationsPermission();
      await android?.requestExactAlarmsPermission();
    } catch (_) {}
    _attached = true;
  }

  static Future<void> _ensureTz() async {
    if (_tzReady || kIsWeb) return;
    tzdata.initializeTimeZones();
    try {
      final name = await FlutterTimezone.getLocalTimezone();
      tz.setLocalLocation(tz.getLocation(name));
      _tzReady = true;
      return;
    } catch (e) {
      if (kDebugMode) print('ClubListenReminders tz name failed: $e');
    }

    try {
      final offset = DateTime.now().timeZoneOffset;
      final match = tz.timeZoneDatabase.locations.values.where((loc) {
        try {
          return tz.TZDateTime.now(loc).timeZoneOffset == offset;
        } catch (_) {
          return false;
        }
      });
      if (match.isNotEmpty) {
        tz.setLocalLocation(match.first);
        _tzReady = true;
        return;
      }
    } catch (_) {}

    try {
      tz.setLocalLocation(tz.getLocation('UTC'));
    } catch (_) {}
    _tzReady = true;
  }

  static int _id(String clubId, String timeId, String kind) =>
      Object.hash(clubId, timeId, kind) & 0x7fffffff;

  static tz.TZDateTime _tzFromLocal(DateTime local) => tz.TZDateTime(
        tz.local,
        local.year,
        local.month,
        local.day,
        local.hour,
        local.minute,
        local.second,
      );

  /// Next local DateTime for [time], optionally shifted earlier by [lead].
  static DateTime? nextOccurrence(
    ClubListenTime time, {
    Duration lead = Duration.zero,
  }) {
    final now = DateTime.now();
    for (var i = 0; i < 15; i++) {
      final day = DateTime(now.year, now.month, now.day).add(Duration(days: i));
      if (day.weekday != time.weekday) continue;
      final at = DateTime(
        day.year,
        day.month,
        day.day,
        time.hour,
        time.minute,
      ).subtract(lead);
      if (at.isAfter(now.add(const Duration(seconds: 45)))) return at;
    }
    return null;
  }

  static Future<void> _trackIds(Iterable<int> ids) async {
    final prefs = await SharedPreferences.getInstance();
    final existing = prefs.getStringList(_prefsKey) ?? const <String>[];
    final set = {...existing, ...ids.map((e) => '$e')};
    await prefs.setStringList(_prefsKey, set.toList());
  }

  static Future<void> _untrackIds(Iterable<int> ids) async {
    final prefs = await SharedPreferences.getInstance();
    final existing = prefs.getStringList(_prefsKey) ?? const <String>[];
    final remove = ids.map((e) => '$e').toSet();
    await prefs.setStringList(
      _prefsKey,
      existing.where((e) => !remove.contains(e)).toList(),
    );
  }

  static Future<void> cancelAllTracked() async {
    final plugin = _plugin;
    if (plugin == null) return;
    final prefs = await SharedPreferences.getInstance();
    final existing = prefs.getStringList(_prefsKey) ?? const <String>[];
    for (final raw in existing) {
      final id = int.tryParse(raw);
      if (id != null) await plugin.cancel(id: id);
    }
    await prefs.remove(_prefsKey);
  }

  static Future<void> cancelTime(String clubId, String timeId) async {
    final plugin = _plugin;
    if (plugin == null) return;
    final ids = [
      _id(clubId, timeId, 'at'),
      _id(clubId, timeId, 'm15'),
    ];
    for (final id in ids) {
      await plugin.cancel(id: id);
    }
    await _untrackIds(ids);
  }

  static Future<void> cancelClub(
    String clubId,
    List<ClubListenTime> times,
  ) async {
    for (final time in times) {
      await cancelTime(clubId, time.id);
    }
  }

  static Future<AndroidScheduleMode> _scheduleMode() async {
    try {
      final android = _plugin
          ?.resolvePlatformSpecificImplementation<
              AndroidFlutterLocalNotificationsPlugin>();
      final allowed = await android?.canScheduleExactNotifications();
      if (allowed == true) return AndroidScheduleMode.exactAllowWhileIdle;
    } catch (_) {}
    return AndroidScheduleMode.inexactAllowWhileIdle;
  }

  static Future<void> scheduleTime({
    required ListeningClub club,
    required ClubListenTime time,
  }) async {
    if (kIsWeb) return;
    final plugin = _plugin;
    if (plugin == null || club.id.isEmpty || time.id.isEmpty) {
      if (kDebugMode) {
        print('ClubListenReminders.scheduleTime skipped (plugin not ready)');
      }
      return;
    }
    await _ensureTz();

    await cancelTime(club.id, time.id);

    final clubName = club.name.trim().isEmpty
        ? AppTexts.premiumClubs
        : club.name.trim();
    final clock =
        '${time.hour.toString().padLeft(2, '0')}:${time.minute.toString().padLeft(2, '0')}';
    final label = time.label.trim();
    final mode = await _scheduleMode();

    Future<void> scheduleOne({
      required String kind,
      required DateTime when,
      required String title,
      required String body,
    }) async {
      final id = _id(club.id, time.id, kind);
      final payload = jsonEncode({
        'kind': 'listening_club',
        'type': 'listening_club',
        'contentType': 'listening_club',
        'clubId': club.id,
        'listenTimeId': time.id,
        'open': 'clubs',
        'title': title,
        'body': body,
      });
      try {
        await plugin.zonedSchedule(
          id: id,
          scheduledDate: _tzFromLocal(when),
          notificationDetails: const NotificationDetails(
            android: AndroidNotificationDetails(
              'high_importance_channel',
              'High Importance Notifications',
              channelDescription: 'Important notifications',
              importance: Importance.high,
              priority: Priority.high,
              icon: '@mipmap/logo',
            ),
            iOS: DarwinNotificationDetails(
              presentAlert: true,
              presentBadge: true,
              presentSound: true,
            ),
          ),
          androidScheduleMode: mode,
          matchDateTimeComponents: DateTimeComponents.dayOfWeekAndTime,
          payload: payload,
          title: title,
          body: body,
        );
        await _trackIds([id]);
        if (kDebugMode) {
          print(
            'ClubListenReminders scheduled $kind for ${club.name} at $when',
          );
        }
      } catch (e, st) {
        if (kDebugMode) {
          print('ClubListenReminders schedule failed ($kind): $e\n$st');
        }
      }
    }

    final at = nextOccurrence(time);
    if (at != null) {
      await scheduleOne(
        kind: 'at',
        when: at,
        title: AppTexts.clubListenReminderTitle(clubName),
        body: label.isEmpty
            ? AppTexts.clubListenReminderBody(clock)
            : AppTexts.clubListenReminderBodyLabeled(label, clock),
      );
    }

    final early = nextOccurrence(time, lead: _lead);
    if (early != null) {
      await scheduleOne(
        kind: 'm15',
        when: early,
        title: AppTexts.clubListenReminderSoonTitle(clubName),
        body: AppTexts.clubListenReminderSoonBody(clock),
      );
    }
  }

  static Future<void> scheduleClub(ListeningClub club) async {
    for (final time in club.listenTimes) {
      await scheduleTime(club: club, time: time);
    }
  }

  /// Live sync so every joined device re-schedules when listen times change.
  static void startWatchingClubs() {
    _clubsSub?.cancel();
    final uid = (FirebaseAuth.instance.currentUser?.uid ?? '').trim();
    if (uid.isEmpty || kIsWeb) return;

    _clubsSub = FirebaseFirestore.instance
        .collection('listening_clubs')
        .where('memberIds', arrayContains: uid)
        .snapshots()
        .listen(
      (snap) {
        unawaited(() async {
          for (final doc in snap.docs) {
            final club = ListeningClub.fromDoc(doc.id, doc.data());
            if (club.listenTimes.isEmpty) {
              await cancelClub(club.id, club.listenTimes);
              continue;
            }
            await scheduleClub(club);
          }
        }());
      },
      onError: (Object e, StackTrace st) {
        if (kDebugMode) {
          print('ClubListenReminders club watch failed: $e\n$st');
        }
      },
    );
  }

  static Future<void> stopWatchingClubs() async {
    await _clubsSub?.cancel();
    _clubsSub = null;
  }

  /// Cancels old tracked reminders and schedules all clubs for the signed-in user.
  static Future<void> syncForCurrentUser() async {
    if (kIsWeb) return;
    final uid = (FirebaseAuth.instance.currentUser?.uid ?? '').trim();
    if (uid.isEmpty) return;
    if (_plugin == null) {
      if (kDebugMode) {
        print('ClubListenReminders.sync skipped (plugin not attached yet)');
      }
      return;
    }
    await _ensureTz();

    try {
      await cancelAllTracked();

      final col = FirebaseFirestore.instance.collection('listening_clubs');
      final memberSnap =
          await col.where('memberIds', arrayContains: uid).get();
      final byId = <String, ListeningClub>{};
      for (final doc in memberSnap.docs) {
        byId[doc.id] = ListeningClub.fromDoc(doc.id, doc.data());
      }

      for (final club in byId.values) {
        if (club.listenTimes.isEmpty) continue;
        await scheduleClub(club);
      }
      if (kDebugMode) {
        print(
          'ClubListenReminders synced ${byId.length} clubs for $uid',
        );
      }
    } catch (e, st) {
      if (kDebugMode) {
        print('ClubListenReminders.syncForCurrentUser failed: $e\n$st');
      }
    }
  }
}
