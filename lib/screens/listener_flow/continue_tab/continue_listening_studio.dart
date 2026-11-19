import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:liste/core/global/listening_minutes_store.dart';
import 'package:liste/core/global/listening_streak_store.dart';
import 'package:liste/core/monetization/premium_access.dart';
import 'package:liste/core/utils/app_colors.dart';
import 'package:liste/core/utils/app_texts.dart';
import 'package:liste/screens/listener_flow/user_home_tab/presentation/screens/widgets/home_page_theme.dart';

class ContinueListeningStudio extends StatelessWidget {
  const ContinueListeningStudio({
    super.key,
    required this.streak,
    required this.listening,
    required this.completedToday,
    required this.completedWeek,
    required this.onSetGoal,
    required this.onFinishToday,
    required this.isPremium,
  });

  final ListeningStreakInfo streak;
  final ListeningSnapshot listening;
  final int completedToday;
  final int completedWeek;
  final VoidCallback onSetGoal;
  final VoidCallback onFinishToday;
  final bool isPremium;

  @override
  Widget build(BuildContext context) {
    final todayMin = listening.todaySeconds ~/ 60;
    final goal = listening.dailyGoalMinutes;
    final weekMin = listening.weekSeconds ~/ 60;
    final weekGoal = listening.weeklyGoalMinutes;
    final todayProgress = goal == 0 ? 0.0 : (todayMin / goal).clamp(0.0, 1.0);
    final weekProgress = weekGoal == 0
        ? 0.0
        : (weekMin / weekGoal).clamp(0.0, 1.0);
    final chartSeconds = isPremium
        ? listening.last30Seconds
        : listening.last7Seconds;

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 14),
            decoration: BoxDecoration(
              color: HomePageTheme.inkPrimary,
              borderRadius: BorderRadius.circular(24),
              boxShadow: HomePageTheme.heroShadow,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        AppTexts.continueChartTitle,
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: HomePageTheme.canvas.withValues(alpha: 0.72),
                        ),
                      ),
                    ),
                    Flexible(child: _StreakChip(days: streak.currentStreak)),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '$todayMin',
                            style: TextStyle(
                              fontSize: 40,
                              height: 1,
                              fontWeight: FontWeight.w800,
                              letterSpacing: -1.2,
                              color: HomePageTheme.canvas,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            AppTexts.continueOfGoal(todayMin, goal),
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: HomePageTheme.canvas.withValues(alpha: 0.72),
                            ),
                          ),
                        ],
                      ),
                    ),
                    _GoalRing(
                      progress: todayProgress,
                      color: AppColors.amber,
                      track: HomePageTheme.canvas.withValues(alpha: 0.16),
                      size: 74,
                      child: Icon(
                        todayProgress >= 1
                            ? Icons.check_rounded
                            : Icons.headphones_rounded,
                        color: AppColors.amber,
                        size: 26,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 18),
                _WeekBars(
                  seconds: isPremium
                      ? _downsample30(chartSeconds)
                      : chartSeconds,
                  dayCount: isPremium ? 30 : 7,
                  compact: isPremium,
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          _ContinuePlusActions(
            isPremium: isPremium,
            onFinishToday: onFinishToday,
            onUnlockInsights: () => PremiumAccess.guardListenerCore(context),
            monthMinutes: listening.monthSeconds ~/ 60,
            goalHitDays: listening.daysHitGoal30,
          ),
          const SizedBox(height: 14),
          Text(
            AppTexts.continueGoals,
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w800,
              color: HomePageTheme.inkPrimary,
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: _GoalCard(
                  title: AppTexts.continueGoalDaily,
                  value: AppTexts.continueMinutesShort(todayMin),
                  caption: AppTexts.continueOfGoal(todayMin, goal),
                  progress: todayProgress,
                  accent: AppColors.primary2,
                  onTap: onSetGoal,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _GoalCard(
                  title: AppTexts.continueGoalWeekly,
                  value: AppTexts.continueMinutesShort(weekMin),
                  caption: AppTexts.continueOfGoal(weekMin, weekGoal),
                  progress: weekProgress,
                  accent: AppColors.amberTwo,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          _EpisodeGoals(today: completedToday, week: completedWeek),
        ],
      ),
    );
  }

  /// Collapse 30 daily values into 10 bars for the compact chart.
  static List<int> _downsample30(List<int> seconds) {
    if (seconds.length <= 10) return seconds;
    final out = <int>[];
    final chunk = (seconds.length / 10).ceil();
    for (var i = 0; i < seconds.length; i += chunk) {
      final end = math.min(i + chunk, seconds.length);
      var sum = 0;
      for (var j = i; j < end; j++) {
        sum += seconds[j];
      }
      out.add(sum);
    }
    return out;
  }
}

class _ContinuePlusActions extends StatelessWidget {
  const _ContinuePlusActions({
    required this.isPremium,
    required this.onFinishToday,
    required this.onUnlockInsights,
    required this.monthMinutes,
    required this.goalHitDays,
  });

  final bool isPremium;
  final VoidCallback onFinishToday;
  final VoidCallback onUnlockInsights;
  final int monthMinutes;
  final int goalHitDays;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: HomePageTheme.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: HomePageTheme.hairline),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Icon(Icons.workspace_premium_rounded,
                  size: 18, color: AppColors.amberTwo),
              const SizedBox(width: 6),
              Text(
                AppTexts.premiumBenefitContinue,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w800,
                  color: HomePageTheme.inkPrimary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          FilledButton.tonalIcon(
            onPressed: onFinishToday,
            icon: Icon(
              isPremium ? Icons.flag_rounded : Icons.lock_rounded,
              size: 18,
            ),
            label: Text(AppTexts.continuePlusFinishToday),
          ),
          const SizedBox(height: 6),
          Text(
            AppTexts.continuePlusFinishTodayHint,
            style: TextStyle(
              fontSize: 12,
              height: 1.35,
              color: HomePageTheme.inkMuted,
            ),
          ),
          const SizedBox(height: 12),
          if (isPremium) ...[
            Text(
              AppTexts.continuePlusInsightsMonth(monthMinutes),
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: HomePageTheme.inkPrimary,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              AppTexts.continuePlusGoalHitRate(goalHitDays),
              style: TextStyle(
                fontSize: 12,
                color: HomePageTheme.inkMuted,
              ),
            ),
          ] else
            InkWell(
              onTap: onUnlockInsights,
              borderRadius: BorderRadius.circular(12),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Row(
                  children: [
                    Icon(Icons.lock_rounded,
                        size: 16, color: AppColors.amberTwo),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        AppTexts.continuePlusInsightsLocked,
                        style: TextStyle(
                          fontSize: 12,
                          height: 1.35,
                          fontWeight: FontWeight.w600,
                          color: HomePageTheme.inkMuted,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _StreakChip extends StatelessWidget {
  const _StreakChip({required this.days});

  final int days;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: HomePageTheme.canvas.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(99),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(
            Icons.local_fire_department_rounded,
            size: 14,
            color: AppColors.amber,
          ),
          const SizedBox(width: 4),
          Text(
            AppTexts.streakDaysCount(days),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w800,
              color: HomePageTheme.canvas,
            ),
          ),
        ],
      ),
    );
  }
}

class _WeekBars extends StatelessWidget {
  const _WeekBars({
    required this.seconds,
    this.dayCount = 7,
    this.compact = false,
  });

  final List<int> seconds;
  final int dayCount;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    if (seconds.isEmpty) return SizedBox(height: compact ? 88 : 108);

    final now = DateTime.now();
    final labels = MaterialLocalizations.of(context).narrowWeekdays;
    final peak = seconds.fold<int>(0, math.max);
    final scale = math.max(peak, 60);
    final count = seconds.length;

    return SizedBox(
      height: compact ? 88 : 108,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          for (var i = 0; i < count; i++)
            Expanded(
              child: Padding(
                padding: EdgeInsets.symmetric(horizontal: compact ? 1.5 : 3),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    if (!compact)
                      Text(
                        seconds[i] >= 60
                            ? AppTexts.continueMinutesShort(seconds[i] ~/ 60)
                            : '',
                        maxLines: 1,
                        style: TextStyle(
                          fontSize: 9,
                          fontWeight: FontWeight.w700,
                          color: HomePageTheme.canvas.withValues(alpha: 0.7),
                        ),
                      ),
                    if (!compact) const SizedBox(height: 4),
                    Expanded(
                      child: Align(
                        alignment: Alignment.bottomCenter,
                        child: FractionallySizedBox(
                          heightFactor: (seconds[i] / scale).clamp(0.08, 1.0),
                          widthFactor: 1,
                          child: DecoratedBox(
                            decoration: BoxDecoration(
                              color: i == count - 1
                                  ? AppColors.amber
                                  : HomePageTheme.canvas.withValues(
                                      alpha: seconds[i] > 0 ? 0.55 : 0.16,
                                    ),
                              borderRadius: BorderRadius.circular(8),
                            ),
                          ),
                        ),
                      ),
                    ),
                    if (!compact) ...[
                      const SizedBox(height: 6),
                      Text(
                        labels[now
                                .subtract(Duration(days: dayCount - 1 - i))
                                .weekday %
                            7],
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight:
                              i == count - 1 ? FontWeight.w800 : FontWeight.w600,
                          color: i == count - 1
                              ? AppColors.amber
                              : HomePageTheme.canvas.withValues(alpha: 0.62),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _GoalRing extends StatelessWidget {
  const _GoalRing({
    required this.progress,
    required this.color,
    required this.track,
    required this.size,
    required this.child,
  });

  final double progress;
  final Color color;
  final Color track;
  final double size;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(
        painter: _RingPainter(progress: progress, color: color, track: track),
        child: Center(child: child),
      ),
    );
  }
}

class _RingPainter extends CustomPainter {
  _RingPainter({
    required this.progress,
    required this.color,
    required this.track,
  });

  final double progress;
  final Color color;
  final Color track;

  @override
  void paint(Canvas canvas, Size size) {
    final stroke = 7.0;
    final rect = Offset.zero & size;
    final arc = rect.deflate(stroke / 2);
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.round;
    canvas.drawArc(arc, 0, math.pi * 2, false, paint..color = track);
    canvas.drawArc(
      arc,
      -math.pi / 2,
      math.pi * 2 * progress.clamp(0.0, 1.0),
      false,
      paint..color = color,
    );
  }

  @override
  bool shouldRepaint(covariant _RingPainter oldDelegate) =>
      oldDelegate.progress != progress ||
      oldDelegate.color != color ||
      oldDelegate.track != track;
}

class _GoalCard extends StatelessWidget {
  const _GoalCard({
    required this.title,
    required this.value,
    required this.caption,
    required this.progress,
    required this.accent,
    this.onTap,
  });

  final String title;
  final String value;
  final String caption;
  final double progress;
  final Color accent;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: HomePageTheme.surface,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Ink(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: HomePageTheme.hairline),
          ),
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: HomePageTheme.inkMuted,
                        ),
                      ),
                    ),
                    if (onTap != null)
                      Icon(
                        Icons.tune_rounded,
                        size: 16,
                        color: HomePageTheme.inkMuted,
                      ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  value,
                  style: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.4,
                    color: HomePageTheme.inkPrimary,
                  ),
                ),
                const SizedBox(height: 8),
                ClipRRect(
                  borderRadius: BorderRadius.circular(99),
                  child: LinearProgressIndicator(
                    value: progress,
                    minHeight: 6,
                    backgroundColor: accent.withValues(alpha: 0.14),
                    color: accent,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  caption,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: HomePageTheme.inkMuted,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _EpisodeGoals extends StatelessWidget {
  const _EpisodeGoals({required this.today, required this.week});

  final int today;
  final int week;

  static const int dailyTarget = 1;
  static const int weeklyTarget = 5;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: HomePageTheme.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: HomePageTheme.hairline),
      ),
      child: Column(
        children: [
          _EpisodeBar(
            label: AppTexts.continueEpisodesToday,
            current: today,
            target: dailyTarget,
            color: AppColors.primary2,
          ),
          const SizedBox(height: 12),
          _EpisodeBar(
            label: AppTexts.continueEpisodesWeek,
            current: week,
            target: weeklyTarget,
            color: const Color(0xFF2E7D32),
          ),
        ],
      ),
    );
  }
}

class _EpisodeBar extends StatelessWidget {
  const _EpisodeBar({
    required this.label,
    required this.current,
    required this.target,
    required this.color,
  });

  final String label;
  final int current;
  final int target;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final done = current >= target;
    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                label,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: HomePageTheme.inkPrimary,
                ),
              ),
            ),
            Text(
              '$current/$target',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w800,
                color: done ? color : HomePageTheme.inkMuted,
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        ClipRRect(
          borderRadius: BorderRadius.circular(99),
          child: LinearProgressIndicator(
            value: target == 0 ? 0 : (current / target).clamp(0.0, 1.0),
            minHeight: 6,
            backgroundColor: color.withValues(alpha: 0.12),
            color: color,
          ),
        ),
      ],
    );
  }
}
