import 'package:shared_preferences/shared_preferences.dart';

/// Local store for daily listening streaks (profile engagement).
class ListeningStreakInfo {
  final int currentStreak;
  final int longestStreak;
  final bool listenedToday;
  /// Index 0 = six days ago, index 6 = today.
  final List<bool> last7DaysActive;
  final int freezesUsedThisMonth;
  final int freezesRemaining;

  const ListeningStreakInfo({
    required this.currentStreak,
    required this.longestStreak,
    required this.listenedToday,
    required this.last7DaysActive,
    this.freezesUsedThisMonth = 0,
    this.freezesRemaining = 0,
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
  static const _freezeDaysKey = 'listening_freeze_days';

  static String _dayKey(DateTime date) {
    final y = date.year;
    final m = date.month.toString().padLeft(2, '0');
    final d = date.day.toString().padLeft(2, '0');
    return '$y-$m-$d';
  }

  static String _monthPrefix(DateTime date) {
    final m = date.month.toString().padLeft(2, '0');
    return '${date.year}-$m';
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

    final info = _compute(
      trimmed: trimmed,
      freezeDays: prefs.getStringList(_freezeDaysKey) ?? const [],
      freezeLimit: 2,
    );
    final longest = prefs.getInt(_longestKey) ?? 0;
    if (info.currentStreak > longest) {
      await prefs.setInt(_longestKey, info.currentStreak);
    }
  }

  Future<bool> useFreeze({required int monthlyLimit}) async {
    if (monthlyLimit <= 0) return false;
    final prefs = await SharedPreferences.getInstance();
    final freezeDays = List<String>.from(
      prefs.getStringList(_freezeDaysKey) ?? const [],
    );
    final now = DateTime.now();
    final prefix = _monthPrefix(now);
    final used = freezeDays.where((d) => d.startsWith(prefix)).length;
    if (used >= monthlyLimit) return false;

    final yesterday = _dayKey(now.subtract(const Duration(days: 1)));
    final active = (prefs.getStringList(_activeDaysKey) ?? const []).toSet();
    if (active.contains(yesterday) || freezeDays.contains(yesterday)) {
      return false;
    }
    freezeDays.add(yesterday);
    await prefs.setStringList(_freezeDaysKey, freezeDays);
    return true;
  }

  Future<ListeningStreakInfo> getInfo({int freezeLimit = 0}) async {
    final prefs = await SharedPreferences.getInstance();
    final days = prefs.getStringList(_activeDaysKey) ?? [];
    final freezeDays = prefs.getStringList(_freezeDaysKey) ?? [];
    final longest = prefs.getInt(_longestKey) ?? 0;
    final info = _compute(
      trimmed: days,
      freezeDays: freezeDays,
      freezeLimit: freezeLimit,
    );
    return ListeningStreakInfo(
      currentStreak: info.currentStreak,
      longestStreak: longest > info.currentStreak ? longest : info.currentStreak,
      listenedToday: info.listenedToday,
      last7DaysActive: info.last7DaysActive,
      freezesUsedThisMonth: info.freezesUsedThisMonth,
      freezesRemaining: info.freezesRemaining,
    );
  }

  ListeningStreakInfo _compute({
    required List<String> trimmed,
    required List<String> freezeDays,
    required int freezeLimit,
  }) {
    final today = DateTime.now();
    final todayKey = _dayKey(today);
    final activeSet = trimmed.toSet();
    final freezeSet = freezeDays.toSet();
    final prefix = _monthPrefix(today);
    final used = freezeDays.where((d) => d.startsWith(prefix)).length;

    int streak = 0;
    var cursor = today;
    if (!activeSet.contains(_dayKey(cursor))) {
      cursor = cursor.subtract(const Duration(days: 1));
    }
    while (true) {
      final key = _dayKey(cursor);
      if (activeSet.contains(key)) {
        streak++;
        cursor = cursor.subtract(const Duration(days: 1));
      } else if (freezeSet.contains(key)) {
        cursor = cursor.subtract(const Duration(days: 1));
      } else {
        break;
      }
    }

    final last7 = List<bool>.generate(7, (i) {
      final day = today.subtract(Duration(days: 6 - i));
      final key = _dayKey(day);
      return activeSet.contains(key) || freezeSet.contains(key);
    });

    return ListeningStreakInfo(
      currentStreak: streak,
      longestStreak: streak,
      listenedToday: activeSet.contains(todayKey),
      last7DaysActive: last7,
      freezesUsedThisMonth: used,
      freezesRemaining: (freezeLimit - used).clamp(0, freezeLimit),
    );
  }

  Future<void> clear() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_activeDaysKey);
    await prefs.remove(_longestKey);
    await prefs.remove(_freezeDaysKey);
  }
}
