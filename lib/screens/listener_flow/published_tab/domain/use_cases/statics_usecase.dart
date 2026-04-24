import 'package:dartz/dartz.dart';
import 'package:liste/core/errors/failure.dart';
import 'package:liste/screens/listener_flow/published_tab/domain/repositories/publsihed_repo.dart';
import '../../../user_home_tab/data/models/popular_content_model.dart';

class StaticsUSeCase {
  final PublishedRepo publishedRepo;

  StaticsUSeCase({required this.publishedRepo});

  Future<Either<Failure, void>> call(
    String userId,
    String uuid,
    String field, {
    double? rating,
    String? comment,
    String? username,
    String? userID,
    EpisodeModel? episode,
  }) {
    return publishedRepo.makeStatics(
      userId,
      uuid,
      field,
      comment: comment,
      rating: rating,
      username: username,
      userID: userID,
      episode: episode,
    );
  }
}
