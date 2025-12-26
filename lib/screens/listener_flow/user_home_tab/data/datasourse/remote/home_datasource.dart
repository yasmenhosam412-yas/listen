import 'package:liste/core/utils/enums.dart';
import 'package:liste/screens/listener_flow/user_fav_tab/data/models/fav_model.dart';
import 'package:liste/screens/listener_flow/user_home_tab/data/models/search_responce.dart';
import 'package:liste/screens/listener_flow/user_home_tab/domain/entity/user_catgeories.dart';
import '../../models/popular_content_model.dart';

abstract class HomeDataSource {
  Future<UserCategoriesEntity> getUserProfileCategories(String uid);

  Future<PopularContentModel> getPodcastByCategory(
    List<Genre> categories,
    String lang, {
    int page = 1,
    int limitPerPage = 10,
  });

  Future<List<PodcastSeriesModel>> searchPodcasts(
    String keyword,
    String lang, {
    int page = 1,
    int limitPerPage = 10,
  });
}
