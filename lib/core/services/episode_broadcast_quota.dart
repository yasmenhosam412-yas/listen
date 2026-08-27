/// Per-talker weekly cap for "new episode" broadcasts to all listeners.
class EpisodeBroadcastQuota {
  EpisodeBroadcastQuota._();

  static const int maxPerWeek = 3;
  static const String podcastField = 'episodeBroadcastQuota';

  /// Monday 00:00 UTC of the week that contains [utc].
  static DateTime startOfUtcWeek([DateTime? now]) {
    final utc = (now ?? DateTime.now()).toUtc();
    final day = DateTime.utc(utc.year, utc.month, utc.day);
    return day.subtract(Duration(days: day.weekday - DateTime.monday));
  }

  /// Stable week id, e.g. `2026-W32` (UTC Monday-based).
  static String weekKey([DateTime? now]) {
    final start = startOfUtcWeek(now);
    final jan1 = DateTime.utc(start.year, 1, 1);
    final week = (start.difference(jan1).inDays ~/ 7) + 1;
    return '${start.year}-W${week.toString().padLeft(2, '0')}';
  }

  static int countForWeek(Map<String, dynamic>? quota, [DateTime? now]) {
    if (quota == null || quota.isEmpty) return 0;
    final key = quota['weekKey']?.toString();
    if (key != weekKey(now)) return 0;
    final raw = quota['count'];
    if (raw is int) return raw;
    if (raw is num) return raw.toInt();
    return int.tryParse(raw?.toString() ?? '') ?? 0;
  }

  static int remainingFromQuota(Map<String, dynamic>? quota, [DateTime? now]) {
    final used = countForWeek(quota, now);
    final left = maxPerWeek - used;
    return left < 0 ? 0 : left;
  }
}

enum NewEpisodeNotifyResult {
  skipped,
  queued,
  alreadyQueued,
  quotaExceeded,
  failed,
}

/// Per-listener daily cap for suggesting an episode to all users.
class ListenerSuggestQuota {
  ListenerSuggestQuota._();

  static const int maxPerDay = 1;
  static const String userField = 'listenerSuggestQuota';

  /// UTC calendar day, e.g. `2026-08-27`.
  static String dayKey([DateTime? now]) {
    final utc = (now ?? DateTime.now()).toUtc();
    final month = utc.month.toString().padLeft(2, '0');
    final day = utc.day.toString().padLeft(2, '0');
    return '${utc.year}-$month-$day';
  }

  static int countForDay(Map<String, dynamic>? quota, [DateTime? now]) {
    if (quota == null || quota.isEmpty) return 0;
    final key = quota['dayKey']?.toString();
    if (key != dayKey(now)) return 0;
    final raw = quota['count'];
    if (raw is int) return raw;
    if (raw is num) return raw.toInt();
    return int.tryParse(raw?.toString() ?? '') ?? 0;
  }

  static int remainingFromQuota(Map<String, dynamic>? quota, [DateTime? now]) {
    final used = countForDay(quota, now);
    final left = maxPerDay - used;
    return left < 0 ? 0 : left;
  }
}
