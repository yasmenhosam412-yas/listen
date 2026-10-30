import 'package:dartz/dartz.dart';
import 'package:liste/core/errors/failure.dart';
import 'package:liste/screens/listener_flow/user_home_tab/data/models/popular_content_model.dart';
import 'package:liste/screens/listener_flow/user_home_tab/domain/repositiory/home_repository.dart';

class GetPodcastSeriesUseCase {
  final HomeRepository repository;

  GetPodcastSeriesUseCase(this.repository);

  Future<Either<Failure, PodcastSeriesModel?>> call(String uuid) {
    return repository.getPodcastSeries(uuid);
  }
}
