import 'package:dartz/dartz.dart';
import 'package:flutter/foundation.dart';
import 'package:liste/core/errors/failure.dart';
import 'package:liste/core/utils/enums.dart';
import 'package:liste/screens/auth/data/models/user_model.dart';
import 'package:liste/screens/listener_flow/user_home_tab/data/models/popular_content_model.dart';
import 'package:liste/screens/listener_flow/user_profile_tab/data/datasourse/remote_profile_datasourse.dart';
import 'package:liste/screens/listener_flow/user_profile_tab/data/models/user_plan.dart';
import 'package:liste/screens/listener_flow/user_profile_tab/domain/repositiory/pofile_repository.dart';

import '../../../user_home_tab/data/models/user_progress_model.dart';

class ProfileRepoImpl extends ProfileRepository {
  final RemoteProfileDataSourse remoteProfileDataSourse;

  ProfileRepoImpl({required this.remoteProfileDataSourse});

  @override
  Future<Either<Failure, UserModel>> getAllUserProfile(String uid) async {
    try {
      final response = await remoteProfileDataSourse.getAllUserProfile(uid);
      return Right(response);
    } catch (e) {
      return Left(ServerFailure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, List<EpisodeModel>>> getUserPlan(String uid) async {
    try {
      final response = await remoteProfileDataSourse.getUserPlan(uid);
      return Right(response ?? []);
    } catch (e) {
      return Left(ServerFailure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, String>> saveUserPlan(
    String uid,
    EpisodeModel userPlan,
  ) async {
    try {
      final response = await remoteProfileDataSourse.saveUserPlan(
        userPlan,
        uid,
      );
      return Right(response);
    } catch (e) {
      return Left(ServerFailure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, PopularContentModel>> getPodcastbyCategory(
    List<Genre> categoies,
    String lang, {
    int page = 1,
    int limit = 10,
  }) async {
    try {
      final response = await remoteProfileDataSourse
          .getLastestPodcastsByCategory(
            categoies,
            lang,
            limit: limit,
            page: page,
          );
      return Right(response);
    } catch (e) {
      return Left(ServerFailure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, List<UserProgressModel>>> getUserProgresses() async {
    try {
      final response = await remoteProfileDataSourse.getUserProgresses();
      return Right(response);
    } catch (e) {
      if (kDebugMode) {
        print(e.toString());
      }
      return Left(ServerFailure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, void>> saveUserProgresses(
    UserProgressModel userProgress,
  ) async {
    try {
      final response = await remoteProfileDataSourse.saveUserProgresses(
        userProgress,
      );
      return Right(response);
    } catch (e) {
      return Left(ServerFailure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, List<UserProgressModel>>> getUserCompleted() async {
    try {
      final response = await remoteProfileDataSourse.getUserCompleted();
      return Right(response);
    } catch (e) {
      return Left(ServerFailure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, void>> saveUserCompleted(
    UserProgressModel userProgressModle,
  ) async {
    try {
      final response = await remoteProfileDataSourse.saveUserCompleted(
        userProgressModle,
      );
      return Right(response);
    } catch (e) {
      return Left(ServerFailure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, UserPlan>> editUserPlan(
    String uid,
    UserPlan userPlan,
  ) async {
    try {
      final response = await remoteProfileDataSourse.editUserPlan(
        userPlan,
        uid,
      );
      return Right(response);
    } catch (e) {
      return Left(ServerFailure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, UserModel>> editUserProfile(
    String username,
    String uid,
    String? image,
  ) async {
    try {
      final user = await remoteProfileDataSourse.editUserProfile(
        username,
        uid,
        image,
      );
      return Right(user);
    } catch (e) {
      return Left(ServerFailure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, UserModel>> updateFavouriteCategories(
    String uid,
    List<String> categories,
  ) async {
    try {
      final user = await remoteProfileDataSourse.updateFavouriteCategories(
        uid,
        categories,
      );
      return Right(user);
    } catch (e) {
      return Left(ServerFailure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, void>> editPassword(
    String oldPass,
    String newPass,
  ) async {
    try {
      await remoteProfileDataSourse.editPassword(oldPass, newPass);
      return Right(null);
    } catch (e) {
      return Left(ServerFailure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, List<EpisodeModel>>> getPodcastEpisodes(
    String uuid,
  ) async {
    try {
      final result = await remoteProfileDataSourse.getPodcastEpisodes(uuid);
      return Right(result);
    } catch (e) {
      return Left(ServerFailure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, void>> clearUserProgresses() async {
    try {
      await remoteProfileDataSourse.clearUserProgresses();
      return Right(null);
    } catch (e) {
      return Left(ServerFailure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, String>> deleteUserPlan(
    String episodeUuid,
    String uid,
  ) async {
    try {
      await remoteProfileDataSourse.deleteUserPlan(episodeUuid, uid);
      return Right("Deleted");
    } catch (e) {
      return Left(ServerFailure(e.toString()));
    }
  }
}
