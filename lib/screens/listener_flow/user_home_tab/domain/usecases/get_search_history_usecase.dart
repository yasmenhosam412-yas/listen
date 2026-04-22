import 'package:dartz/dartz.dart';
import 'package:liste/core/errors/failure.dart';
import 'package:liste/screens/listener_flow/user_home_tab/domain/repositiory/home_repository.dart';

class GetSearchHistoryUseCase {
  final HomeRepository homeRepository;

  GetSearchHistoryUseCase({required this.homeRepository});

  Future<Either<Failure, List<String>>> call() async {
    return await homeRepository.getSearchHistory();
  }
}
