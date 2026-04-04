import 'package:liste/screens/listener_flow/user_fav_tab/data/models/fav_model.dart';
import '../../../user_home_tab/data/models/popular_content_model.dart';

abstract class RemoteDataSourceFav{
  Future<List<FavModel>> getUserFav();
  Future<void> toggleFav(EpisodeModel episode, List<EpisodeModel> series);
}