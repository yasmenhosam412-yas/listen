import 'package:dartz/dartz.dart';
import 'package:liste/screens/listener_flow/user_home_tab/data/models/popular_content_model.dart';
import 'package:liste/screens/listener_flow/user_home_tab/domain/entity/last_listen.dart';

import '../../../../../core/errors/failure.dart';
import '../repositiory/home_repository.dart';

class GetLastListenUseCase {
  final HomeRepository homeRepository;

  GetLastListenUseCase({required this.homeRepository});

  Future<Either<Failure, LastListenEntity?>> call(String uid) {
    return homeRepository.getLastListen(uid);
  }
}
