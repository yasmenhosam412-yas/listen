import 'package:equatable/equatable.dart';
import '../../../user_home_tab/data/models/popular_content_model.dart';

class PublishEvent extends Equatable {
  const PublishEvent();

  @override
  List<Object?> get props => [];
}

class GetAllPublishedEvent extends PublishEvent {}

class StaticsEvent extends PublishEvent {
  final String userId;
  final String uuid;
  final String field;
  final String? username;
  final String? review;
  final double? rate;
  final String? userID;
  final EpisodeModel? episode;

  const StaticsEvent({
    required this.userId,
    required this.uuid,
    required this.field,
    this.username,
    this.review,
    this.rate,
    this.userID,
    this.episode,
  });

  @override
  List<Object?> get props => [userId, uuid, field, username, review, rate, userID, episode];
}

class ResetPublishEvent extends PublishEvent {}
