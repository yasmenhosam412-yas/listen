import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:liste/core/utils/enums.dart';
import 'package:liste/screens/listener_flow/user_home_tab/data/models/popular_content_model.dart';

class ClubListenTime {
  const ClubListenTime({
    required this.id,
    required this.weekday,
    required this.hour,
    required this.minute,
    this.label = '',
  });

  final String id;
  final int weekday;
  final int hour;
  final int minute;
  final String label;

  Map<String, dynamic> toMap() => {
        'id': id,
        'weekday': weekday,
        'hour': hour,
        'minute': minute,
        'label': label,
      };

  factory ClubListenTime.fromMap(Map<String, dynamic> map) {
    return ClubListenTime(
      id: map['id']?.toString() ?? '',
      weekday: ((map['weekday'] as num?)?.toInt() ?? 1).clamp(1, 7),
      hour: ((map['hour'] as num?)?.toInt() ?? 20).clamp(0, 23),
      minute: ((map['minute'] as num?)?.toInt() ?? 0).clamp(0, 59),
      label: map['label']?.toString() ?? '',
    );
  }
}

class ClubSuggestion {
  const ClubSuggestion({
    required this.id,
    required this.uuid,
    required this.title,
    required this.mediaUrl,
    this.imageUrl = '',
    this.source = '',
    this.podcastName = '',
    this.userId = '',
    this.contentType = 'podcast',
  });

  final String id;
  final String uuid;
  final String title;
  final String mediaUrl;
  final String imageUrl;
  final String source;
  final String podcastName;
  final String userId;
  final String contentType;

  Map<String, dynamic> toMap() => {
        'id': id,
        'uuid': uuid,
        'title': title,
        'mediaUrl': mediaUrl,
        'imageUrl': imageUrl,
        'source': source,
        'podcastName': podcastName,
        'userId': userId,
        'contentType': contentType,
      };

  factory ClubSuggestion.fromMap(Map<String, dynamic> map) {
    return ClubSuggestion(
      id: map['id']?.toString() ?? '',
      uuid: map['uuid']?.toString() ?? '',
      title: map['title']?.toString() ?? '',
      mediaUrl: map['mediaUrl']?.toString() ?? '',
      imageUrl: map['imageUrl']?.toString() ?? '',
      source: map['source']?.toString() ?? '',
      podcastName: map['podcastName']?.toString() ?? '',
      userId: map['userId']?.toString() ?? '',
      contentType: map['contentType']?.toString() ?? 'podcast',
    );
  }

  factory ClubSuggestion.fromEpisode(EpisodeModel episode, {required String id}) {
    return ClubSuggestion(
      id: id,
      uuid: episode.uuid,
      title: episode.title,
      mediaUrl: episode.mediaUrl,
      imageUrl: episode.imageUrl,
      source: episode.source ?? '',
      podcastName: episode.podcastName,
      userId: episode.userId ?? '',
      contentType: episode.contentType.name,
    );
  }

  EpisodeModel toEpisode() {
    final type = ContentType.values.firstWhere(
      (e) => e.name == contentType,
      orElse: () => ContentType.podcast,
    );
    return EpisodeModel(
      uuid: uuid,
      title: title,
      description: '',
      mediaUrl: mediaUrl,
      imageUrl: imageUrl,
      source: source,
      userId: userId,
      contentType: type,
      podcastName: podcastName,
    );
  }

  bool get isPlayable =>
      uuid.trim().isNotEmpty && mediaUrl.trim().isNotEmpty;
}

class ListeningClub {
  const ListeningClub({
    required this.id,
    required this.name,
    required this.ownerId,
    required this.memberIds,
    this.ownerName = '',
    this.weeklyGoal = 3,
    this.createdAt,
    this.listenTimes = const [],
    this.suggestions = const [],
  });

  final String id;
  final String name;
  final String ownerId;
  final String ownerName;
  final List<String> memberIds;
  final int weeklyGoal;
  final DateTime? createdAt;
  final List<ClubListenTime> listenTimes;
  final List<ClubSuggestion> suggestions;

  bool isOwner(String uid) => uid.isNotEmpty && ownerId == uid;

  bool isMember(String uid) => uid.isNotEmpty && memberIds.contains(uid);

  factory ListeningClub.fromDoc(String id, Map<String, dynamic> data) {
    DateTime? createdAt;
    final rawCreated = data['createdAt'];
    if (rawCreated is Timestamp) {
      createdAt = rawCreated.toDate();
    }
    return ListeningClub(
      id: id,
      name: data['name']?.toString() ?? '',
      ownerId: data['ownerId']?.toString() ?? '',
      ownerName: data['ownerName']?.toString() ?? '',
      memberIds: List<String>.from(
        (data['memberIds'] as List?)?.map((e) => e.toString()) ?? const [],
      ),
      weeklyGoal: (data['weeklyGoal'] as num?)?.toInt() ?? 3,
      createdAt: createdAt,
      listenTimes: _maps(data['listenTimes'])
          .map(ClubListenTime.fromMap)
          .toList()
        ..sort((a, b) {
          final day = a.weekday.compareTo(b.weekday);
          if (day != 0) return day;
          final hour = a.hour.compareTo(b.hour);
          if (hour != 0) return hour;
          return a.minute.compareTo(b.minute);
        }),
      suggestions: _maps(data['suggestions']).map(ClubSuggestion.fromMap).toList(),
    );
  }

  static List<Map<String, dynamic>> _maps(dynamic raw) {
    if (raw is! List) return const [];
    return [
      for (final item in raw)
        if (item is Map) Map<String, dynamic>.from(item),
    ];
  }
}
