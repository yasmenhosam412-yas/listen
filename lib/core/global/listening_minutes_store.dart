import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Seconds listened per local day. Free UI uses [last7Seconds]; Continue+
/// Insights uses [last30Seconds].
class ListeningSnapshot {
  const ListeningSnapshot({
    required this.last7Seconds,
    required this.last30Seconds,
    required this.dailyGoalMinutes,
  });

  final List<int> last7Seconds;
  final List<int> last30Seconds;
  final int dailyGoalMinutes;

  static const empty = ListeningSnapshot(
    last7Seconds: [0, 0, 0, 0, 0, 0, 0],
    last30Seconds: [
      0, 0, 0, 0, 0, 0, 0, 0, 0, 0,
      0, 0, 0, 0, 0, 0, 0, 0, 0, 0,
      0, 0, 0, 0, 0, 0, 0, 0, 0, 0,
    ],
    dailyGoalMinutes: ListeningMinutesStore.defaultGoalMinutes,
  );

  int get todaySeconds => last7Seconds.isEmpty ? 0 : last7Seconds.last;

  int get weekSeconds => last7Seconds.fold(0, (sum, value) => sum + value);

  int get monthSeconds => last30Seconds.fold(0, (sum, value) => sum + value);

  /// Five listening days, so a rest day does not break the week.
  int get weeklyGoalMinutes => dailyGoalMinutes * 5;

  int get remainingGoalMinutes {
    final left = dailyGoalMinutes - (todaySeconds ~/ 60);
    return left < 0 ? 0 : left;
  }

  /// Days in the last 30 that met or beat the daily minute goal.
  int get daysHitGoal30 {
    if (dailyGoalMinutes <= 0) return 0;
    final targetSeconds = dailyGoalMinutes * 60;
    return last30Seconds.where((s) => s >= targetSeconds).length;
  }

  double get goalHitRate30 {
    if (last30Seconds.isEmpty) return 0;
    return (daysHitGoal30 / last30Seconds.length).clamp(0.0, 1.0);
  }
}

/// Local minutes actually played, plus the listener's daily minute goal.
class ListeningMinutesStore {
  ListeningMinutesStore._();

  static final ListeningMinutesStore instance = ListeningMinutesStore._();

  static const defaultGoalMinutes = 20;
  static const goalChoices = [10, 15, 20, 30, 45, 60];
  static const freeHistoryDays = 7;
  static const premiumHistoryDays = 30;
  static const retentionDays = 90;

  static const _secondsKey = 'listening_seconds_by_day';
  static const _goalKey = 'listening_daily_goal_minutes';

  final ValueNotifier<int> revision = ValueNotifier<int>(0);

  String? _episodeId;
  int? _baselineSeconds;

  /// Adds only the time played since the previous sample for this episode.
  Future<void> recordPosition(String episodeId, int positionSeconds) async {
    final id = episodeId.trim();
    if (id.isEmpty || positionSeconds < 0) return;
    if (_episodeId != id || _baselineSeconds == null) {
      _episodeId = id;
      _baselineSeconds = positionSeconds;
      return;
    }
    final delta = positionSeconds - _baselineSeconds!;
    _baselineSeconds = positionSeconds;
    if (delta <= 0 || delta > 90) return;
    await _addSeconds(delta);
  }

  Future<ListeningSnapshot> snapshot() async {
    final prefs = await SharedPreferences.getInstance();
    final map = _decode(prefs.getString(_secondsKey));
    final now = DateTime.now();
    final last7 = _series(map, now, freeHistoryDays);
    final last30 = _series(map, now, premiumHistoryDays);
    return ListeningSnapshot(
      last7Seconds: last7,
      last30Seconds: last30,
      dailyGoalMinutes: _readGoal(prefs),
    );
  }

  Future<void> setDailyGoal(int minutes) async {
    final goal = goalChoices.contains(minutes) ? minutes : defaultGoalMinutes;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_goalKey, goal);
    revision.value++;
  }

  Future<void> _addSeconds(int delta) async {
    final prefs = await SharedPreferences.getInstance();
    final map = _decode(prefs.getString(_secondsKey));
    final today = DateTime.now();
    final key = _dayKey(today);
    map[key] = (map[key] ?? 0) + delta;
    final cutoff = _dayKey(today.subtract(const Duration(days: retentionDays)));
    map.removeWhere((day, _) => day.compareTo(cutoff) < 0);
    await prefs.setString(_secondsKey, jsonEncode(map));
    revision.value++;
  }

  static List<int> _series(
    Map<String, int> map,
    DateTime now,
    int days,
  ) {
    return List<int>.generate(days, (index) {
      final day = now.subtract(Duration(days: days - 1 - index));
      return map[_dayKey(day)] ?? 0;
    });
  }

  static int _readGoal(SharedPreferences prefs) {
    final stored = prefs.getInt(_goalKey);
    if (stored != null && goalChoices.contains(stored)) return stored;
    return defaultGoalMinutes;
  }

  static Map<String, int> _decode(String? raw) {
    if (raw == null || raw.isEmpty) return {};
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! Map) return {};
      return {
        for (final entry in decoded.entries)
          if (entry.key is String && entry.value is num)
            entry.key as String: (entry.value as num).toInt(),
      };
    } catch (_) {
      return {};
    }
  }

  static String _dayKey(DateTime date) {
    final month = date.month.toString().padLeft(2, '0');
    final day = date.day.toString().padLeft(2, '0');
    return '${date.year}-$month-$day';
  }
}
