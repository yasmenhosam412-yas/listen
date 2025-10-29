import 'package:dartz/dartz.dart';
import 'package:liste/core/errors/failure.dart';
import 'package:liste/screens/listener_flow/user_music_tab/data/models/user_progress_model.dart';
import 'package:liste/screens/listener_flow/user_profile_tab/domain/repositiory/pofile_repository.dart';

class SaveCompletedUseCase{
  final ProfileRepository profileRepository;

  SaveCompletedUseCase({required this.profileRepository});

  Future<Either<Failure,void>> call(UserProgressModel userProgress) async{
    return profileRepository.saveUserCompleted(userProgress);

  }
}