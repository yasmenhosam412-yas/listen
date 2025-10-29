import 'package:liste/screens/listener_flow/user_music_tab/domain/entity/user_progress.dart';

class UserProgressModel extends UserProgress {
  UserProgressModel({
    required super.uid,
    required super.audioUrl,
    required super.uuid,
    required super.progress,
    required super.imageUrl,
    required super.title,
  });

  Map<String, dynamic> toMap() {
    return {
      'uid': uid,
      'audioUrl': audioUrl,
      'uuid': uuid,
      'progress': progress,
      'imageUrl': imageUrl ?? '',
      'title': title ?? '',
      'updatedAt': DateTime.now().toIso8601String(),
    };
  }

  factory UserProgressModel.fromMap(Map<String, dynamic> map) {
    return UserProgressModel(
      uid: map['uid']?.toString() ?? '',
      audioUrl: map['audioUrl']?.toString() ?? '',
      uuid: map['uuid']?.toString() ?? '',
      progress: (map['progress'] is int)
          ? map['progress']
          : int.tryParse(map['progress']?.toString() ?? '0') ?? 0,
      imageUrl: map['imageUrl']?.toString() ?? '',
      title: map['title']?.toString() ?? '',
    );
  }

  UserProgressModel copyWith({
    String? uid,
    String? audioUrl,
    String? uuid,
    int? progress,
    String? imageUrl,
    String? title,
  }) {
    return UserProgressModel(
      uid: uid ?? this.uid,
      audioUrl: audioUrl ?? this.audioUrl,
      uuid: uuid ?? this.uuid,
      progress: progress ?? this.progress,
      imageUrl: imageUrl ?? this.imageUrl,
      title: title ?? this.title,
    );
  }

}
