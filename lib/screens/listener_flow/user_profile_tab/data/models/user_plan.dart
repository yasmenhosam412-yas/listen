import 'package:liste/screens/listener_flow/user_home_tab/data/models/popular_content_model.dart';

class UserPlan {
  final EpisodeModel episode;

  UserPlan({required this.episode});

  factory UserPlan.fromJson(Map<String, dynamic> json) {
    return UserPlan(episode: EpisodeModel.fromJson(json['episode']));
  }

  Map<String, dynamic> toJson() {
    return {"episode": episode};
  }
}
