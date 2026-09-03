class StudioDraft {
  const StudioDraft({
    required this.id,
    required this.path,
    required this.title,
    required this.notes,
    required this.durationSeconds,
    required this.createdAtMs,
    this.effects = const [],
  });

  final String id;
  final String path;
  final String title;
  final String notes;
  final int durationSeconds;
  final int createdAtMs;
  final List<String> effects;

  StudioDraft copyWith({
    String? path,
    String? title,
    String? notes,
    int? durationSeconds,
    List<String>? effects,
  }) {
    return StudioDraft(
      id: id,
      path: path ?? this.path,
      title: title ?? this.title,
      notes: notes ?? this.notes,
      durationSeconds: durationSeconds ?? this.durationSeconds,
      createdAtMs: createdAtMs,
      effects: effects ?? this.effects,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'path': path,
      'title': title,
      'notes': notes,
      'durationSeconds': durationSeconds,
      'createdAtMs': createdAtMs,
      'effects': effects,
    };
  }

  factory StudioDraft.fromMap(Map map) {
    return StudioDraft(
      id: (map['id'] ?? '').toString(),
      path: (map['path'] ?? '').toString(),
      title: (map['title'] ?? '').toString(),
      notes: (map['notes'] ?? '').toString(),
      durationSeconds: (map['durationSeconds'] as num?)?.toInt() ?? 0,
      createdAtMs: (map['createdAtMs'] as num?)?.toInt() ?? 0,
      effects: (map['effects'] as List?)
              ?.map((e) => e.toString())
              .toList() ??
          const [],
    );
  }
}
