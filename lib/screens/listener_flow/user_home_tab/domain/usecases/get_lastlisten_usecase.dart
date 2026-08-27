import 'package:dartz/dartz.dart';
import 'package:liste/screens/listener_flow/user_home_tab/domain/entity/last_listen.dart';

import '../../../../../core/errors/failure.dart';
import '../repositiory/home_repository.dart';

class GetLastListenUseCase {
  final HomeRepository homeRepository;

  GetLastListenUseCase({required this.homeRepository});

  Future<Either<Failure, LastListenEntity?>> call(String uid) {
    return homeRepository.getLastListen(uid);
  }

  Future<Either<Failure, List<LastListenEntity>>> history(String uid) {
    return homeRepository.getLastListenHistory(uid);
  }

  Future<Either<Failure, List<LastListenEntity>>> remove(
    String uid,
    String episodeUuid,
  ) {
    return homeRepository.removeLastListen(uid, episodeUuid);
  }

  Future<Either<Failure, void>> clear(String uid) {
    return homeRepository.clearLastListen(uid);
  }
}
