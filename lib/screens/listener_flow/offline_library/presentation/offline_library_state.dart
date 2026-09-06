import 'package:equatable/equatable.dart';
import 'package:liste/screens/listener_flow/offline_library/data/downloaded_episode.dart';

class OfflineLibraryState extends Equatable {
  const OfflineLibraryState({
    required this.items,
    required this.progress,
    required this.downloading,
    required this.failed,
    this.ready = false,
  });

  factory OfflineLibraryState.initial() => const OfflineLibraryState(
    items: [],
    progress: {},
    downloading: {},
    failed: {},
  );

  final List<DownloadedEpisode> items;
  final Map<String, double> progress;
  final Set<String> downloading;
  final Set<String> failed;
  final bool ready;

  int get count => items.length;

  /// Saved files plus downloads still in progress.
  int get slotCount {
    final ids = <String>{
      ...items.map((e) => e.uuid),
      ...downloading,
    };
    return ids.length;
  }

  int get totalBytes => items.fold(0, (sum, item) => sum + item.bytes);

  bool isDownloaded(String uuid) => items.any((e) => e.uuid == uuid);

  bool isDownloading(String uuid) => downloading.contains(uuid);

  DownloadedEpisode? itemFor(String uuid) {
    for (final item in items) {
      if (item.uuid == uuid) return item;
    }
    return null;
  }

  OfflineLibraryState copyWith({
    List<DownloadedEpisode>? items,
    Map<String, double>? progress,
    Set<String>? downloading,
    Set<String>? failed,
    bool? ready,
  }) {
    return OfflineLibraryState(
      items: items ?? this.items,
      progress: progress ?? this.progress,
      downloading: downloading ?? this.downloading,
      failed: failed ?? this.failed,
      ready: ready ?? this.ready,
    );
  }

  @override
  List<Object?> get props => [items, progress, downloading, failed, ready];
}
