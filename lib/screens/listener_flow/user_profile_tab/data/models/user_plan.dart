import 'package:liste/screens/listener_flow/user_home_tab/data/models/popular_content_model.dart';
import '../../../../../core/utils/enums.dart';


class UserPlan {
  final int daily;
  final int weekly;
  final int monthly;
  final int yearly;
  final GoalType goalType;
  final List<SelectedEpisode> selectedPodcasts;
  UserPlan({
    required this.daily,
    required this.weekly,
    required this.monthly,
    required this.yearly,
    required this.goalType,
    required this.selectedPodcasts,
  });

  Map<String, dynamic> toJson() {
    return {
      'daily': daily,
      'weekly': weekly,
      'monthly': monthly,
      'yearly': yearly,
      'goalType': goalType.name,
      'selectedPodcasts': selectedPodcasts.map((e) => e.toJson()).toList(),
    };
  }

  factory UserPlan.fromJson(Map<String, dynamic> json) {
    return UserPlan(
      daily: json['daily'] ?? 0,
      weekly: json['weekly'] ?? 0,
      monthly: json['monthly'] ?? 0,
      yearly: json['yearly'] ?? 0,
      goalType: GoalType.values.firstWhere(
            (e) => e.name == json['goalType'],
        orElse: () {
          if ((json['yearly'] ?? 0) > 0) return GoalType.yearly;
          if ((json['monthly'] ?? 0) > 0) return GoalType.monthly;
          if ((json['weekly'] ?? 0) > 0) return GoalType.weekly;
          return GoalType.daily;
        },
      ),
      selectedPodcasts: (json['selectedPodcasts'] as List<dynamic>?)
          ?.map((e) => SelectedEpisode.fromJson(e))
          .toList() ??
          [],
    );
  }
}


class SelectedEpisode {
  final EpisodeModel episode;
  final bool isSelected;

  SelectedEpisode({required this.episode, required this.isSelected});

  Map<String, dynamic> toJson() {
    return {
      'episode': episode.toJson(),
      'isSelected': isSelected,
    };
  }

  factory SelectedEpisode.fromJson(Map<String, dynamic> json) {
    return SelectedEpisode(
      episode: EpisodeModel.fromJson(json['episode']),
      isSelected: json['isSelected'] ?? false,
    );
  }
}

