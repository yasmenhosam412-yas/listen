import 'package:cloud_firestore/cloud_firestore.dart';

enum ChallengeStatus { pending, active, declined, completed, cancelled }

class ListeningChallenge {
  const ListeningChallenge({
    required this.id,
    required this.hostId,
    required this.hostName,
    required this.hostImage,
    required this.opponentId,
    required this.opponentName,
    required this.opponentImage,
    required this.target,
    required this.durationHours,
    required this.hostScore,
    required this.opponentScore,
    required this.hostEpisodeIds,
    required this.opponentEpisodeIds,
    required this.status,
    required this.winnerId,
    required this.participantIds,
    this.createdAt,
    this.startedAt,
    this.endsAt,
    this.daily = false,
  });

  final String id;
  final String hostId;
  final String hostName;
  final String hostImage;
  final String opponentId;
  final String opponentName;
  final String opponentImage;
  final int target;
  final int durationHours;
  final int hostScore;
  final int opponentScore;
  final List<String> hostEpisodeIds;
  final List<String> opponentEpisodeIds;
  final ChallengeStatus status;
  final String winnerId;
  final List<String> participantIds;
  final DateTime? createdAt;
  final DateTime? startedAt;
  final DateTime? endsAt;
  final bool daily;

  bool get isPending => status == ChallengeStatus.pending;
  bool get isActive => status == ChallengeStatus.active;
  bool get isFinished =>
      status == ChallengeStatus.completed ||
      status == ChallengeStatus.declined ||
      status == ChallengeStatus.cancelled;

  bool isHost(String uid) => uid == hostId;

  String rivalId(String uid) => uid == hostId ? opponentId : hostId;

  String rivalName(String uid) => uid == hostId ? opponentName : hostName;

  String rivalImage(String uid) => uid == hostId ? opponentImage : hostImage;

  int myScore(String uid) => uid == hostId ? hostScore : opponentScore;

  int theirScore(String uid) => uid == hostId ? opponentScore : hostScore;

  bool iWon(String uid) =>
      status == ChallengeStatus.completed && winnerId == uid;

  bool get isDraw => status == ChallengeStatus.completed && winnerId.isEmpty;

  Duration? get timeLeft {
    final end = endsAt;
    if (end == null) return null;
    final left = end.difference(DateTime.now());
    return left.isNegative ? Duration.zero : left;
  }

  factory ListeningChallenge.fromDoc(
    String id,
    Map<String, dynamic> data,
  ) {
    return ListeningChallenge(
      id: id,
      hostId: data['hostId']?.toString() ?? '',
      hostName: data['hostName']?.toString() ?? '',
      hostImage: data['hostImage']?.toString() ?? '',
      opponentId: data['opponentId']?.toString() ?? '',
      opponentName: data['opponentName']?.toString() ?? '',
      opponentImage: data['opponentImage']?.toString() ?? '',
      target: (data['target'] is num)
          ? (data['target'] as num).toInt()
          : int.tryParse('${data['target']}') ?? 5,
      durationHours: (data['durationHours'] is num)
          ? (data['durationHours'] as num).toInt()
          : int.tryParse('${data['durationHours']}') ?? 72,
      hostScore: (data['hostScore'] is num)
          ? (data['hostScore'] as num).toInt()
          : 0,
      opponentScore: (data['opponentScore'] is num)
          ? (data['opponentScore'] as num).toInt()
          : 0,
      hostEpisodeIds: List<String>.from(
        (data['hostEpisodeIds'] as List?)?.map((e) => e.toString()) ??
            const [],
      ),
      opponentEpisodeIds: List<String>.from(
        (data['opponentEpisodeIds'] as List?)?.map((e) => e.toString()) ??
            const [],
      ),
      status: ChallengeStatus.values.firstWhere(
        (s) => s.name == data['status']?.toString(),
        orElse: () => ChallengeStatus.pending,
      ),
      winnerId: data['winnerId']?.toString() ?? '',
      participantIds: List<String>.from(
        (data['participantIds'] as List?)?.map((e) => e.toString()) ??
            const [],
      ),
      createdAt: parseDate(data['createdAt']),
      startedAt: parseDate(data['startedAt']),
      endsAt: parseDate(data['endsAt']),
      daily: data['daily'] == true,
    );
  }

  static DateTime? parseDate(dynamic value) {
    if (value is Timestamp) return value.toDate();
    if (value is DateTime) return value;
    if (value is String) return DateTime.tryParse(value);
    return null;
  }
}
