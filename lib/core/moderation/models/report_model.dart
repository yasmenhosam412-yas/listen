import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:liste/core/moderation/moderation_constants.dart';

class ReportModel {
  final String id;
  final String reporterId;
  final String targetType;
  final String targetId;
  final String targetUserId;
  final String? podcastId;
  final String reason;
  final String details;
  final String status;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  const ReportModel({
    required this.id,
    required this.reporterId,
    required this.targetType,
    required this.targetId,
    required this.targetUserId,
    this.podcastId,
    required this.reason,
    this.details = '',
    this.status = ModerationConstants.statusActive,
    this.createdAt,
    this.updatedAt,
  });

  factory ReportModel.fromJson(Map<String, dynamic> json, {String? id}) {
    DateTime? readTs(dynamic value) {
      if (value is Timestamp) return value.toDate();
      if (value is DateTime) return value;
      return null;
    }

    return ReportModel(
      id: id ?? (json['id'] ?? '').toString(),
      reporterId: (json['reporterId'] ?? '').toString(),
      targetType: (json['targetType'] ?? '').toString(),
      targetId: (json['targetId'] ?? '').toString(),
      targetUserId: (json['targetUserId'] ?? '').toString(),
      podcastId: json['podcastId']?.toString(),
      reason: (json['reason'] ?? '').toString(),
      details: (json['details'] ?? '').toString(),
      status: (json['status'] ?? ModerationConstants.statusActive).toString(),
      createdAt: readTs(json['createdAt']),
      updatedAt: readTs(json['updatedAt']),
    );
  }

  Map<String, dynamic> toCreateJson() {
    return {
      'reporterId': reporterId,
      'targetType': targetType,
      'targetId': targetId,
      'targetUserId': targetUserId,
      if (podcastId != null && podcastId!.isNotEmpty) 'podcastId': podcastId,
      'reason': reason,
      'details': details.trim(),
      'status': ModerationConstants.statusActive,
      'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    };
  }
}
