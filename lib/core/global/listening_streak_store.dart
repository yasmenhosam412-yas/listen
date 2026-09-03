import 'package:shared_preferences/shared_preferences.dart';

/// Local store for daily listening streaks (profile engagement).
class ListeningStreakInfo {
  final int currentStreak;
  final int longestStreak;
  final bool listenedToday;
  /// Index 0 = six days ago, index 6 = today.
  final List<bool> last7DaysActive;

  const ListeningStreakInfo({
    required this.currentStreak,
    required this.longestStreak,
    required this.listenedToday,
    required this.last7DaysActive,
  });

  static const empty = ListeningStreakInfo(
    currentStreak: 0,
    longestStreak: 0,
    listenedToday: false,
    last7DaysActive: [false, false, false, false, false, false, false],
  );
}

class ListeningStreakStore {
  static const _activeDaysKey = 'listening_active_days';
  static const _longestKey = 'listening_streak_longest';

  static String _dayKey(DateTime date) {
    final y = date.year;
    final m = date.month.toString().padLeft(2, '0');
    final d = date.day.toString().padLeft(2, '0');
    return '$y-$m-$d';
  }

  Future<void> recordListening() async {
    final prefs = await SharedPreferences.getInstance();
    final today = _dayKey(DateTime.now());
    final days = List<String>.from(prefs.getStringList(_activeDaysKey) ?? []);

    if (!days.contains(today)) {
      days.add(today);
      days.sort();
    }

    final trimmed =
        days.length > 120 ? days.sublist(days.length - 120) : days;
    await prefs.setStringList(_activeDaysKey, trimmed);

    final info = _compute(trimmed: trimmed);
    final longest = prefs.getInt(_longestKey) ?? 0;
    if (info.currentStreak > longest) {
      await prefs.setInt(_longestKey, info.currentStreak);
    }
  }

  Future<ListeningStreakInfo> getInfo() async {
    final prefs = await SharedPreferences.getInstance();
    final days = prefs.getStringList(_activeDaysKey) ?? [];
    final longest = prefs.getInt(_longestKey) ?? 0;
    final info = _compute(trimmed: days);
    return ListeningStreakInfo(
      currentStreak: info.currentStreak,
      longestStreak: longest > info.currentStreak ? longest : info.currentStreak,
      listenedToday: info.listenedToday,
      last7DaysActive: info.last7DaysActive,
    );
  }

  ListeningStreakInfo _compute({required List<String> trimmed}) {
    final today = DateTime.now();
    final todayKey = _dayKey(today);
    final activeSet = trimmed.toSet();

    int streak = 0;
    var cursor = today;
    while (activeSet.contains(_dayKey(cursor))) {
      streak++;
      cursor = cursor.subtract(const Duration(days: 1));
    }

    final last7 = List<bool>.generate(7, (i) {
      final day = today.subtract(Duration(days: 6 - i));
      return activeSet.contains(_dayKey(day));
    });

    return ListeningStreakInfo(
      currentStreak: streak,
      longestStreak: streak,
      listenedToday: activeSet.contains(todayKey),
      last7DaysActive: last7,
    );
  }

  Future<void> clear() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_activeDaysKey);
    await prefs.remove(_longestKey);
  }
}
