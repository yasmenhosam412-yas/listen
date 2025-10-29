import 'package:liste/screens/listener_flow/user_home_tab/data/models/popular_content_model.dart';

class LastListenEntity {
  final EpisodeModel episodeModel;
  final String uid;
  final Duration position;

  LastListenEntity( {
    required this.episodeModel,
    required this.uid,
    required this.position,
  });

}
