import 'package:dartz/dartz.dart';
import 'package:liste/screens/listener_flow/user_home_tab/data/models/search_responce.dart';

import '../../../../../core/errors/failure.dart';
import '../../../../../core/utils/enums.dart';
import '../../data/models/popular_content_model.dart';
import '../repositiory/home_repository.dart';

class GetPodcastSearch {
  final HomeRepository homeRepository;

  GetPodcastSearch({required this.homeRepository});

  Future<Either<Failure, List<SearchEpisode>>> call(String query,String lang) async {
    return await homeRepository.getSearchPodcast(query,lang);
  }
}
