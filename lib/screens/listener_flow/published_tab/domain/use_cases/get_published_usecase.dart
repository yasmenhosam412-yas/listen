import 'package:dartz/dartz.dart';
import 'package:liste/core/errors/failure.dart';
import 'package:liste/screens/listener_flow/published_tab/domain/repositories/publsihed_repo.dart';
import 'package:liste/screens/listener_flow/user_home_tab/data/models/popular_content_model.dart';

class GetAllPublishedUseCase {
  final PublishedRepo publishedRepo;

  GetAllPublishedUseCase({required this.publishedRepo});

  Future<Either<Failure, List<PodcastSeriesModel>>> call({String? currentUserId}) async {
    return publishedRepo.getAllPodcasts(currentUserId: currentUserId);
  }
}
