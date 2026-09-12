import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'coach_character.dart';
import 'coach_milestone_rewards.dart';
import 'coach_points_store.dart';
import 'coach_welcome_back_store.dart';

class CoachState {
  const CoachState({
    this.coachId = '',
    this.loaded = false,
    this.saving = false,
    this.points = 0,
    this.activePlaylistId = '',
    this.activePlaylistEpisodeIds = const [],
    this.completedPlaylistEpisodeIds = const {},
  });

  final String coachId;
  final bool loaded;
  final bool saving;
  final int points;
  final String activePlaylistId;
  final List<String> activePlaylistEpisodeIds;
  final Set<String> completedPlaylistEpisodeIds;

  CoachCharacter get character => CoachCharacter.byId(coachId);

  bool get hasCoach => coachId.trim().isNotEmpty;

  bool get hasActivePlaylist =>
      activePlaylistId.trim().isNotEmpty &&
      activePlaylistEpisodeIds.isNotEmpty;

  CoachState copyWith({
    String? coachId,
    bool? loaded,
    bool? saving,
    int? points,
    String? activePlaylistId,
    List<String>? activePlaylistEpisodeIds,
    Set<String>? completedPlaylistEpisodeIds,
  }) {
    return CoachState(
      coachId: coachId ?? this.coachId,
      loaded: loaded ?? this.loaded,
      saving: saving ?? this.saving,
      points: points ?? this.points,
      activePlaylistId: activePlaylistId ?? this.activePlaylistId,
      activePlaylistEpisodeIds:
          activePlaylistEpisodeIds ?? this.activePlaylistEpisodeIds,
      completedPlaylistEpisodeIds:
          completedPlaylistEpisodeIds ?? this.completedPlaylistEpisodeIds,
    );
  }
}

class CoachCubit extends Cubit<CoachState> {
  CoachCubit() : super(const CoachState()) {
    _bootstrap();
  }

  static const String _prefsKey = 'coach_id';
  final CoachPointsStore _pointsStore = CoachPointsStore();

  Future<void> _bootstrap() async {
    final prefs = await SharedPreferences.getInstance();
    final local = (prefs.getString(_prefsKey) ?? '').trim();
    final points = await _pointsStore.getTotal();
    emit(
      state.copyWith(
        coachId: local,
        points: points,
        loaded: true,
      ),
    );
    await syncFromRemote();
  }

  Future<void> syncFromRemote() async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return;
    try {
      final doc =
          await FirebaseFirestore.instance.collection('users').doc(uid).get();
      final data = doc.data() ?? const <String, dynamic>{};
      final remote = (data['coachId'] ?? '').toString().trim();
      await _pointsStore.hydrateFromRemote();
      final points = await _pointsStore.getTotal();
      if (remote.isNotEmpty) {
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString(_prefsKey, remote);
        emit(state.copyWith(coachId: remote, points: points, loaded: true));
      } else {
        emit(state.copyWith(points: points, loaded: true));
      }
    } catch (_) {}
  }

  void hydrate(String? coachId) {
    final id = (coachId ?? '').trim();
    if (id.isEmpty) return;
    emit(state.copyWith(coachId: id, loaded: true));
    SharedPreferences.getInstance().then((prefs) {
      prefs.setString(_prefsKey, id);
    });
    _pointsStore.hydrateFromRemote().then((_) async {
      final points = await _pointsStore.getTotal();
      if (!isClosed) emit(state.copyWith(points: points));
    });
  }

  Future<void> selectCoach(String coachId) async {
    final id = coachId.trim();
    if (id.isEmpty) return;
    emit(state.copyWith(coachId: id, saving: true));

    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_prefsKey, id);

    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid != null) {
      try {
        await FirebaseFirestore.instance.collection('users').doc(uid).set(
          {
            'coachId': id,
            'coachPoints': state.points,
          },
          SetOptions(merge: true),
        );
      } catch (_) {}
    }

    emit(state.copyWith(coachId: id, saving: false, loaded: true));
  }

  void beginPlaylist({
    required String playlistId,
    required List<String> episodeIds,
  }) {
    final id = playlistId.trim();
    final ids = [
      for (final raw in episodeIds)
        if (raw.trim().isNotEmpty) raw.trim(),
    ];
    if (id.isEmpty || ids.isEmpty) return;
    emit(
      state.copyWith(
        activePlaylistId: id,
        activePlaylistEpisodeIds: ids,
        completedPlaylistEpisodeIds: {},
      ),
    );
  }

  void clearActivePlaylist() {
    if (!state.hasActivePlaylist) return;
    emit(
      state.copyWith(
        activePlaylistId: '',
        activePlaylistEpisodeIds: const [],
        completedPlaylistEpisodeIds: const {},
      ),
    );
  }

  bool isActivePlaylistEpisode(String episodeId) {
    final id = episodeId.trim();
    if (id.isEmpty || !state.hasActivePlaylist) return false;
    return state.activePlaylistEpisodeIds.contains(id);
  }

  Future<CoachPointsAward> awardListenPoints(String episodeId) async {
    final award = await _pointsStore.awardListen(episodeId);
    if (award.granted) {
      emit(state.copyWith(points: award.total));
    }
    return award;
  }

  Future<CoachPointsAward> awardReflectionPoints(String episodeId) async {
    final award = await _pointsStore.awardReflection(episodeId);
    if (award.granted) {
      emit(state.copyWith(points: award.total));
    }
    return award;
  }

  Future<CoachPointsAward> awardChallengePoints(
    String challengeId, {
    int? points,
  }) async {
    final award = await _pointsStore.awardChallenge(
      challengeId,
      points: points,
    );
    if (award.granted) {
      emit(state.copyWith(points: award.total));
    }
    return award;
  }

  /// Marks a coach-playlist episode finished. Awards the playlist bonus once
  /// every stop is done (or the last queued stop finishes).
  Future<CoachPointsAward?> markPlaylistEpisodeFinished(
    String episodeId, {
    required bool isLastInQueue,
  }) async {
    if (!state.hasActivePlaylist) return null;
    final id = episodeId.trim();
    if (id.isEmpty || !state.activePlaylistEpisodeIds.contains(id)) {
      return null;
    }

    final completed = {...state.completedPlaylistEpisodeIds, id};
    emit(state.copyWith(completedPlaylistEpisodeIds: completed));

    final allDone =
        state.activePlaylistEpisodeIds.every(completed.contains);
    final lastStop = state.activePlaylistEpisodeIds.isNotEmpty &&
        state.activePlaylistEpisodeIds.last == id &&
        isLastInQueue;

    if (!allDone && !lastStop) return null;

    final playlistId = state.activePlaylistId;
    final award = await _pointsStore.awardPlaylist(playlistId);
    if (award.granted) {
      emit(state.copyWith(points: award.total));
    }
    clearActivePlaylist();
    return award;
  }

  Future<void> clear() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_prefsKey);
    await _pointsStore.clear();
    await CoachMilestoneRewards().clear();
    await CoachWelcomeBackStore().clear();
    emit(const CoachState(loaded: true));
  }
}
