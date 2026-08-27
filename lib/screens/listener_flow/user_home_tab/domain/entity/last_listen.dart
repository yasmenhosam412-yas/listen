import 'package:equatable/equatable.dart';
import 'package:liste/screens/listener_flow/user_home_tab/data/models/popular_content_model.dart';

class LastListenEntity extends Equatable {
  final EpisodeModel episodeModel;
  final String uid;
  final Duration position;
  final Duration? duration;

  const LastListenEntity({
    required this.episodeModel,
    required this.uid,
    required this.position,
    this.duration,
  });

  bool get isPlayable =>
      episodeModel.hasPlayableMedia && episodeModel.title.trim().isNotEmpty;

  double? get progressFraction {
    final total = duration?.inMilliseconds ?? 0;
    if (total <= 0) return null;
    return (position.inMilliseconds / total).clamp(0.0, 1.0);
  }

  LastListenEntity copyWith({
    EpisodeModel? episodeModel,
    String? uid,
    Duration? position,
    Duration? duration,
  }) {
    return LastListenEntity(
      episodeModel: episodeModel ?? this.episodeModel,
      uid: uid ?? this.uid,
      position: position ?? this.position,
      duration: duration ?? this.duration,
    );
  }

  @override
  List<Object?> get props => [
    uid,
    episodeModel.uuid,
    episodeModel.title,
    episodeModel.imageUrl,
    position.inSeconds,
    duration?.inSeconds,
  ];
}
