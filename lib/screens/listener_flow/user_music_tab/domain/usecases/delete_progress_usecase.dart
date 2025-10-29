import 'package:dartz/dartz.dart';
import '../../../../../core/errors/failure.dart';
import '../repositiory/music_repo.dart';

class DeleteProgressUseCase{
  final MusicRepository musicRepository;

  DeleteProgressUseCase({required this.musicRepository});
  Future<Either<Failure,void>> call(String uuid) {
    return musicRepository.deleteUserProgresses(uuid);
  }
}