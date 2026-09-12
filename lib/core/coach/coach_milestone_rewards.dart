import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

/// Listening milestones that unlock a badge + coach points once.
class CoachMilestone {
  const CoachMilestone({
    required this.id,
    required this.points,
    required this.episodeGoal,
    this.weekGoal = 0,
    this.streakGoal = 0,
  });

  final String id;
  final int points;
  final int episodeGoal;
  final int weekGoal;
  final int streakGoal;
}

class CoachMilestoneUnlock {
  const CoachMilestoneUnlock({
    required this.milestone,
    required this.awardPoints,
  });

  final CoachMilestone milestone;
  final int awardPoints;
}

/// Tracks episode/week progress and which milestone badges are unlocked.
class CoachMilestoneRewards {
  static const milestones = <CoachMilestone>[
    CoachMilestone(id: 'early_bird', points: 30, episodeGoal: 5),
    CoachMilestone(id: 'enthusiast', points: 50, episodeGoal: 20),
    CoachMilestone(id: 'knowledge_seeker', points: 80, episodeGoal: 50),
    CoachMilestone(id: 'weekly_warrior', points: 40, episodeGoal: 0, weekGoal: 5),
    CoachMilestone(id: 'streak_starter', points: 45, episodeGoal: 0, streakGoal: 7),
  ];

  static const _totalKey = 'coach_milestone_episodes';
  static const _weekCountKey = 'coach_milestone_week_count';
  static const _weekIdKey = 'coach_milestone_week_id';
  static const _badgesKey = 'coach_milestone_badges';
  static const _episodeIdsKey = 'coach_milestone_episode_ids';

  Future<int> getTotalEpisodes() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getInt(_totalKey) ?? 0;
  }

  Future<int> getWeekEpisodes() async {
    final prefs = await SharedPreferences.getInstance();
    await _ensureWeek(prefs);
    return prefs.getInt(_weekCountKey) ?? 0;
  }

  Future<Set<String>> unlockedBadgeIds() async {
    final prefs = await SharedPreferences.getInstance();
    return _ids(prefs, _badgesKey);
  }

  Future<bool> hasBadge(String id) async {
    final badges = await unlockedBadgeIds();
    return badges.contains(id);
  }

  /// Call after a unique episode finish. Returns newly unlocked milestones.
  Future<List<CoachMilestoneUnlock>> onEpisodeCompleted({
    required String episodeId,
    required int currentStreak,
  }) async {
    final id = episodeId.trim();
    if (id.isEmpty) return const [];

    final prefs = await SharedPreferences.getInstance();
    final seen = _ids(prefs, _episodeIdsKey);
    if (!seen.add(id)) return const [];

    await _saveIds(prefs, _episodeIdsKey, seen);
    final total = (prefs.getInt(_totalKey) ?? 0) + 1;
    await prefs.setInt(_totalKey, total);

    await _ensureWeek(prefs);
    final week = (prefs.getInt(_weekCountKey) ?? 0) + 1;
    await prefs.setInt(_weekCountKey, week);

    return _unlockReached(
      prefs: prefs,
      total: total,
      week: week,
      streak: currentStreak,
    );
  }

  Future<List<CoachMilestoneUnlock>> checkStreakOnly(int currentStreak) async {
    final prefs = await SharedPreferences.getInstance();
    final total = prefs.getInt(_totalKey) ?? 0;
    await _ensureWeek(prefs);
    final week = prefs.getInt(_weekCountKey) ?? 0;
    return _unlockReached(
      prefs: prefs,
      total: total,
      week: week,
      streak: currentStreak,
    );
  }

  Future<List<CoachMilestoneUnlock>> _unlockReached({
    required SharedPreferences prefs,
    required int total,
    required int week,
    required int streak,
  }) async {
    final badges = _ids(prefs, _badgesKey);
    final unlocked = <CoachMilestoneUnlock>[];
    for (final milestone in milestones) {
      if (badges.contains(milestone.id)) continue;
      final hit = (milestone.episodeGoal > 0 && total >= milestone.episodeGoal) ||
          (milestone.weekGoal > 0 && week >= milestone.weekGoal) ||
          (milestone.streakGoal > 0 && streak >= milestone.streakGoal);
      if (!hit) continue;
      badges.add(milestone.id);
      unlocked.add(
        CoachMilestoneUnlock(
          milestone: milestone,
          awardPoints: milestone.points,
        ),
      );
    }
    if (unlocked.isNotEmpty) {
      await _saveIds(prefs, _badgesKey, badges);
    }
    return unlocked;
  }

  Future<void> _ensureWeek(SharedPreferences prefs) async {
    final now = DateTime.now();
    final weekId =
        '${now.year}-W${((now.difference(DateTime(now.year, 1, 1)).inDays) / 7).floor()}';
    final current = prefs.getString(_weekIdKey) ?? '';
    if (current == weekId) return;
    await prefs.setString(_weekIdKey, weekId);
    await prefs.setInt(_weekCountKey, 0);
  }

  Set<String> _ids(SharedPreferences prefs, String key) {
    final raw = prefs.getString(key);
    if (raw == null || raw.isEmpty) return {};
    try {
      return Set<String>.from(
        (jsonDecode(raw) as List).map((e) => e.toString()),
      );
    } catch (_) {
      return {};
    }
  }

  Future<void> _saveIds(
    SharedPreferences prefs,
    String key,
    Set<String> ids,
  ) async {
    final trimmed = ids.length > 500
        ? ids.toList().sublist(ids.length - 500).toSet()
        : ids;
    await prefs.setString(key, jsonEncode(trimmed.toList()));
  }

  Future<void> clear() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_totalKey);
    await prefs.remove(_weekCountKey);
    await prefs.remove(_weekIdKey);
    await prefs.remove(_badgesKey);
    await prefs.remove(_episodeIdsKey);
  }
}
