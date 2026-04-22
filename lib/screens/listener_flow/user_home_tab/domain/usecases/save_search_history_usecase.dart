import 'package:dartz/dartz.dart';
import 'package:liste/core/errors/failure.dart';
import 'package:liste/screens/listener_flow/user_home_tab/domain/repositiory/home_repository.dart';

class SaveSearchHistoryUseCase {
  final HomeRepository homeRepository;

  SaveSearchHistoryUseCase({required this.homeRepository});

  Future<Either<Failure, void>> call(String query) async {
    return await homeRepository.saveSearchHistory(query);
  }
}
