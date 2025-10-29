import 'package:liste/screens/listener_flow/user_home_tab/data/models/popular_content_model.dart';

class UserPlan {
  final int daily;
  final int weekly;
  final int monthly;
  final int yearly;
  final List<EpisodeModel> selectedPodcasts;

  UserPlan({
    required this.daily,
    required this.weekly,
    required this.monthly,
    required this.yearly,
    required this.selectedPodcasts,
  });

  Map<String, dynamic> toJson() {
    return {
      'daily': daily,
      'weekly': weekly,
      'monthly': monthly,
      'yearly': yearly,
      'selectedPodcasts': selectedPodcasts.map((p) => p.toJson()).toList(),
    };
  }

  factory UserPlan.fromJson(Map<String, dynamic> json) {
    return UserPlan(
      daily: json['daily'] ?? 0,
      weekly: json['weekly'] ?? 0,
      monthly: json['monthly'] ?? 0,
      yearly: json['yearly'] ?? 0,
      selectedPodcasts: (json['selectedPodcasts'] as List<dynamic>?)
          ?.map((e) => EpisodeModel.fromJson(e))
          .toList() ??
          [],
    );
  }
}
