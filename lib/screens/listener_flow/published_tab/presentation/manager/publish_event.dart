import 'package:equatable/equatable.dart';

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

  const StaticsEvent( {required this.userId, required this.uuid, required this.field,this.username, this.review, this.rate, this.userID});
}
