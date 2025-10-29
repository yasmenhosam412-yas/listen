import 'package:dartz/dartz.dart';
import 'package:liste/screens/listener_flow/user_profile_tab/data/models/user_plan.dart';
import 'package:liste/screens/listener_flow/user_profile_tab/domain/repositiory/pofile_repository.dart';

import '../../../../../core/errors/failure.dart';
import '../../../../../core/utils/enums.dart';
import '../../../user_home_tab/data/models/popular_content_model.dart';

class GetPodcastByCategories {
  final ProfileRepository profileRepository;

  GetPodcastByCategories({required this.profileRepository});

  Future<Either<Failure, PopularContentModel>> call(
    List<Genre> catgeoies,
    String lang, {
    int page = 1,
    int limit = 10,
  }) async {
    return profileRepository.getPodcastbyCategory(catgeoies, lang,page: page,limit: limit);
  }
}
