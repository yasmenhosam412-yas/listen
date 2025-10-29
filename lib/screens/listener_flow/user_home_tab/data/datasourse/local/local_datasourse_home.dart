import 'package:liste/screens/listener_flow/user_home_tab/data/models/popular_content_model.dart';

import '../../../domain/entity/last_listen.dart';

abstract class LocalDataSourceHome {
  Future<void> saveLastListen(
    String uid,
    EpisodeModel lastEpisode,
    Duration progress,
  );

  Future<LastListenEntity> getLastListen(String uid);
}
