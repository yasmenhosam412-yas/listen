import 'package:liste/screens/listener_flow/user_fav_tab/data/models/fav_model.dart';

abstract class RemoteDataSourceFav{
  Future<List<FavModel>> getUserFav();
  Future<void> toggleFav(String uuid);
}