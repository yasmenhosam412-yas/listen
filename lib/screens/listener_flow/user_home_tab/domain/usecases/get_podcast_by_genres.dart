import 'package:dartz/dartz.dart';
import 'package:liste/core/errors/failure.dart';
import 'package:liste/core/utils/enums.dart';
import 'package:liste/screens/listener_flow/user_home_tab/data/models/popular_content_model.dart';
import 'package:liste/screens/listener_flow/user_home_tab/domain/repositiory/home_repository.dart';

class GetPodcastByGenres {
  final HomeRepository homeRepository;

  GetPodcastByGenres({required this.homeRepository});

  Future<Either<Failure, PopularContentModel>> call(
    List<Genre> genres,
    String lang, {
    int page = 1,
    int limitPerPage = 20,
  }) async {
    return await homeRepository.getPodcastByGenres(
      genres,
      lang,
      page: page,
      limitPerPage: limitPerPage,
    );
  }
}
