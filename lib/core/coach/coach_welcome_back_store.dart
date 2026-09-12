import 'package:shared_preferences/shared_preferences.dart';

class CoachWelcomeBackMessage {
  const CoachWelcomeBackMessage({
    required this.title,
    required this.body,
    required this.awayHours,
  });

  final String title;
  final String body;
  final int awayHours;
}

/// Tracks app opens so the coach can greet returning listeners gently.
class CoachWelcomeBackStore {
  static const _lastOpenKey = 'coach_last_app_open_ms';
  static const _shownDayKey = 'coach_welcome_back_shown_day';

  /// Minimum time away before a welcome-back message is eligible.
  static const minAway = Duration(hours: 12);

  Future<void> markOpen() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_lastOpenKey, DateTime.now().millisecondsSinceEpoch);
  }

  Future<Duration?> timeAway() async {
    final prefs = await SharedPreferences.getInstance();
    final ms = prefs.getInt(_lastOpenKey);
    if (ms == null || ms <= 0) return null;
    final away = DateTime.now().difference(
      DateTime.fromMillisecondsSinceEpoch(ms),
    );
    if (away.isNegative) return null;
    return away;
  }

  /// Returns a message once per local day when the user has been away long enough.
  Future<CoachWelcomeBackMessage?> consumeIfDue({
    required String coachName,
    int streak = 0,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    final away = await timeAway();
    await markOpen();

    if (away == null || away < minAway) return null;

    final today = _dayKey(DateTime.now());
    if (prefs.getString(_shownDayKey) == today) return null;
    await prefs.setString(_shownDayKey, today);

    final hours = away.inHours.clamp(12, 24 * 30);
    return CoachWelcomeBackMessage(
      title: coachName,
      body: '', // filled by UI via AppTexts
      awayHours: hours,
    );
  }

  static String _dayKey(DateTime date) {
    final m = date.month.toString().padLeft(2, '0');
    final d = date.day.toString().padLeft(2, '0');
    return '${date.year}-$m-$d';
  }

  Future<void> clear() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_lastOpenKey);
    await prefs.remove(_shownDayKey);
  }
}
