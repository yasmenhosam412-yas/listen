import 'package:flutter/material.dart';
import 'package:liste/core/utils/app_colors.dart';
import 'package:liste/core/utils/app_texts.dart';

/// Listening rank tiers driven by completed episode count (matches profile level card).
enum ListenerRank { bronze, silver, gold, platinum, diamond }

class ListenerLevelInfo {
  const ListenerLevelInfo({
    required this.completedCount,
    required this.levelNumber,
    required this.levelStart,
    required this.nextLevelThreshold,
    required this.rank,
    required this.title,
    required this.color,
    required this.icon,
    required this.gradientColors,
  });

  final int completedCount;
  final int levelNumber;
  final int levelStart;
  final int nextLevelThreshold;
  final ListenerRank rank;
  final String title;
  final Color color;
  final IconData icon;
  final List<Color> gradientColors;

  double get progress {
    final span = nextLevelThreshold - levelStart;
    if (span <= 0) return 1;
    return ((completedCount - levelStart) / span).clamp(0.0, 1.0);
  }

  String get rankLabel {
    switch (rank) {
      case ListenerRank.bronze:
        return AppTexts.levelRankBronze;
      case ListenerRank.silver:
        return AppTexts.levelRankSilver;
      case ListenerRank.gold:
        return AppTexts.levelRankGold;
      case ListenerRank.platinum:
        return AppTexts.levelRankPlatinum;
      case ListenerRank.diamond:
        return AppTexts.levelRankDiamond;
    }
  }

  /// Whether [candidate] rank has been earned at this episode count.
  bool hasUnlocked(ListenerRank candidate) =>
      completedCount >= ListenerLevel.minEpisodesFor(candidate);

  static ListenerLevelInfo fromCompleted(int completedCount) {
    final count = completedCount < 0 ? 0 : completedCount;

    final int levelNumber;
    final int levelStart;
    final int nextLevelThreshold;
    if (count < 50) {
      levelNumber = (count ~/ 5) + 1;
      levelStart = (levelNumber - 1) * 5;
      nextLevelThreshold = levelNumber * 5;
    } else {
      levelNumber = 10 + ((count - 50) ~/ 10) + 1;
      levelStart = 50 + (levelNumber - 11) * 10;
      nextLevelThreshold = levelStart + 10;
    }

    final ListenerRank rank;
    final String title;
    final Color color;
    final IconData icon;
    final List<Color> gradientColors;

    if (count >= 50) {
      rank = ListenerRank.diamond;
      title = AppTexts.levelPodcastLegend;
      color = AppColors.redBlood;
      icon = Icons.workspace_premium_rounded;
      gradientColors = [const Color(0xFF450606), AppColors.redBlood];
    } else if (count >= 25) {
      rank = ListenerRank.platinum;
      title = AppTexts.levelPodcastGuru;
      color = AppColors.amber;
      icon = Icons.military_tech_rounded;
      gradientColors = [const Color(0xFF9E6E00), AppColors.amber];
    } else if (count >= 10) {
      rank = ListenerRank.gold;
      title = AppTexts.levelActiveExplorer;
      color = AppColors.primary;
      icon = Icons.explore_rounded;
      gradientColors = [const Color(0xFF0D47A1), AppColors.primary];
    } else if (count >= 3) {
      rank = ListenerRank.silver;
      title = AppTexts.levelSteadyListener;
      color = Colors.blue;
      icon = Icons.headset_rounded;
      gradientColors = [const Color(0xFF1565C0), Colors.blue];
    } else {
      rank = ListenerRank.bronze;
      title = AppTexts.levelNoviceListener;
      color = Colors.grey;
      icon = Icons.shield_outlined;
      gradientColors = [const Color(0xFF424242), Colors.grey];
    }

    return ListenerLevelInfo(
      completedCount: count,
      levelNumber: levelNumber,
      levelStart: levelStart,
      nextLevelThreshold: nextLevelThreshold,
      rank: rank,
      title: title,
      color: color,
      icon: icon,
      gradientColors: gradientColors,
    );
  }
}

class ListenerLevel {
  static const ranks = ListenerRank.values;

  static int minEpisodesFor(ListenerRank rank) {
    switch (rank) {
      case ListenerRank.bronze:
        return 0;
      case ListenerRank.silver:
        return 3;
      case ListenerRank.gold:
        return 10;
      case ListenerRank.platinum:
        return 25;
      case ListenerRank.diamond:
        return 50;
    }
  }

  static String titleFor(ListenerRank rank) {
    switch (rank) {
      case ListenerRank.bronze:
        return AppTexts.levelNoviceListener;
      case ListenerRank.silver:
        return AppTexts.levelSteadyListener;
      case ListenerRank.gold:
        return AppTexts.levelActiveExplorer;
      case ListenerRank.platinum:
        return AppTexts.levelPodcastGuru;
      case ListenerRank.diamond:
        return AppTexts.levelPodcastLegend;
    }
  }

  static String rankLabelFor(ListenerRank rank) {
    switch (rank) {
      case ListenerRank.bronze:
        return AppTexts.levelRankBronze;
      case ListenerRank.silver:
        return AppTexts.levelRankSilver;
      case ListenerRank.gold:
        return AppTexts.levelRankGold;
      case ListenerRank.platinum:
        return AppTexts.levelRankPlatinum;
      case ListenerRank.diamond:
        return AppTexts.levelRankDiamond;
    }
  }

  static IconData iconFor(ListenerRank rank) {
    switch (rank) {
      case ListenerRank.bronze:
        return Icons.shield_outlined;
      case ListenerRank.silver:
        return Icons.headset_rounded;
      case ListenerRank.gold:
        return Icons.explore_rounded;
      case ListenerRank.platinum:
        return Icons.military_tech_rounded;
      case ListenerRank.diamond:
        return Icons.workspace_premium_rounded;
    }
  }

  static Color colorFor(ListenerRank rank) {
    switch (rank) {
      case ListenerRank.bronze:
        return const Color(0xFF8D6E63);
      case ListenerRank.silver:
        return const Color(0xFF78909C);
      case ListenerRank.gold:
        return const Color(0xFFFFB300);
      case ListenerRank.platinum:
        return const Color(0xFF90A4AE);
      case ListenerRank.diamond:
        return AppColors.redBlood;
    }
  }
}
