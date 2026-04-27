import 'package:liste/core/global/get_user_data_by_uid.dart';

class ReviewModel {
  final String comment;
  final double rating;
  final String userId;
  final String username;
  final String talkerReply;
  final int? replyAtMs;

  ReviewModel({
    required this.comment,
    required this.rating,
    required this.userId,
    required this.username,
    this.talkerReply = '',
    this.replyAtMs,
  });

  factory ReviewModel.fromMap(Map<String, dynamic> map) {
    return ReviewModel(
      comment: map['comment'] ?? '',
      rating: (map['rating'] is num) ? (map['rating'] as num).toDouble() : 0.0,
      userId: map['userId'] ?? '',
      username: map['username'] ?? '',
      talkerReply: map['talkerReply'] ?? '',
      replyAtMs: (map['replyAt'] as num?)?.toInt(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'comment': comment,
      'rating': rating,
      'userId': userId,
      'username': username,
      'talkerReply': talkerReply,
      'replyAt': replyAtMs,
    };
  }

  static Future<ReviewModel> fromMapWithUser(Map<String, dynamic> map) async {
    final userId = map['userId'] ?? '';
    final username = await GetUserDataByUID(uid: userId).call();

    return ReviewModel(
      comment: map['comment'] ?? '',
      rating: (map['rating'] is num) ? (map['rating'] as num).toDouble() : 0.0,
      userId: userId,
      username: username?.username ?? "Unknown",
      talkerReply: map['talkerReply'] ?? '',
      replyAtMs: (map['replyAt'] as num?)?.toInt(),
    );
  }
}
