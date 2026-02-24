import 'package:dartz/dartz.dart';
import 'package:liste/core/errors/failure.dart';
import 'package:liste/core/utils/enums.dart';
import 'package:liste/screens/listener_flow/user_home_tab/data/models/popular_content_model.dart';
import 'package:liste/screens/listener_flow/user_home_tab/domain/repositiory/home_repository.dart';

class GetPodcastByCategory {
  final HomeRepository homeRepository;

  GetPodcastByCategory({required this.homeRepository});

  Future<Either<Failure, PopularContentModel>> call(
    List<Genre> categories,
    String lang, {
    int page = 1,
    int limitPerPage = 10,
  }) async {
    return await homeRepository.getPodcastByCategory(categories, lang,page: page,limitPerPage: limitPerPage);
  }
}
