class UserProgress {
  final String uid;
  final String audioUrl;
  final String uuid;
  final int progress;
  final String imageUrl;
  final String title;
  final DateTime? updatedAt;

  UserProgress({
    required this.uid,
    required this.audioUrl,
    required this.uuid,
    required this.progress,
    required this.imageUrl,
    required this.title,
    this.updatedAt,
  });
}