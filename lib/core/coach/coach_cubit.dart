import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:liste/core/utils/enums.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'coach_character.dart';
import 'coach_milestone_rewards.dart';
import 'coach_points_store.dart';
import 'coach_welcome_back_store.dart';

class CoachState {
  const CoachState({
    this.coachId = '',
    this.coachName = '',
    this.coachInterests = const [],
    this.loaded = false,
    this.saving = false,
    this.points = 0,
    this.activePlaylistId = '',
    this.activePlaylistEpisodeIds = const [],
    this.completedPlaylistEpisodeIds = const {},
  });

  final String coachId;
  final String coachName;

  /// Category names the user chose for this coach. Empty uses the character's own.
  final List<String> coachInterests;
  final bool loaded;
  final bool saving;
  final int points;
  final String activePlaylistId;
  final List<String> activePlaylistEpisodeIds;
  final Set<String> completedPlaylistEpisodeIds;

  CoachCharacter get character => CoachCharacter.byId(coachId);

  /// Custom name when the user set one, otherwise the character's name.
  String get displayName {
    final custom = coachName.trim();
    if (custom.isNotEmpty) return custom;
    return character.name;
  }

  bool get hasCoach => coachId.trim().isNotEmpty;

  bool get hasCustomInterests => coachInterests.isNotEmpty;

  /// Topics this coach searches. A custom pick replaces the character defaults.
  List<ListeningCategory> get focusCategories {
    final custom = <ListeningCategory>[];
    for (final name in coachInterests) {
      for (final category in ListeningCategory.values) {
        if (category.name == name) {
          custom.add(category);
          break;
        }
      }
    }
    if (custom.isNotEmpty) return custom;
    return character.focusCategories;
  }

  bool get hasActivePlaylist =>
      activePlaylistId.trim().isNotEmpty &&
      activePlaylistEpisodeIds.isNotEmpty;

  CoachState copyWith({
    String? coachId,
    String? coachName,
    List<String>? coachInterests,
    bool? loaded,
    bool? saving,
    int? points,
    String? activePlaylistId,
    List<String>? activePlaylistEpisodeIds,
    Set<String>? completedPlaylistEpisodeIds,
  }) {
    return CoachState(
      coachId: coachId ?? this.coachId,
      coachName: coachName ?? this.coachName,
      coachInterests: coachInterests ?? this.coachInterests,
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
  static const String _nameKey = 'coach_name';
  static const String _interestsKey = 'coach_interests';
  final CoachPointsStore _pointsStore = CoachPointsStore();

  /// Bumped on every local pick so an in-flight account read cannot
  /// put the previous coach back.
  int _coachEpoch = 0;

  Future<void> _bootstrap() async {
    final prefs = await SharedPreferences.getInstance();
    final local = (prefs.getString(_prefsKey) ?? '').trim();
    final localName = (prefs.getString(_nameKey) ?? '').trim();
    final localInterests = _cleanInterestNames(prefs.getStringList(_interestsKey));
    final points = await _pointsStore.getTotal();
    emit(
      state.copyWith(
        coachId: local,
        coachName: localName,
        coachInterests: localInterests,
        points: points,
        loaded: true,
      ),
    );
    await syncFromRemote();
  }

  Future<void> syncFromRemote() async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return;
    final epoch = _coachEpoch;
    try {
      final doc =
          await FirebaseFirestore.instance.collection('users').doc(uid).get();
      final data = doc.data() ?? const <String, dynamic>{};
      final remote = (data['coachId'] ?? '').toString().trim();
      final remoteName = (data['coachName'] ?? '').toString().trim();
      final remoteInterests = _cleanInterestNames(data['coachInterests']);
      await _pointsStore.hydrateFromRemote();
      final points = await _pointsStore.getTotal();
      if (epoch != _coachEpoch || isClosed) return;
      if (remote.isNotEmpty) {
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString(_prefsKey, remote);
        await prefs.setString(_nameKey, remoteName);
        await prefs.setStringList(_interestsKey, remoteInterests);
        if (epoch != _coachEpoch || isClosed) return;
        emit(
          state.copyWith(
            coachId: remote,
            coachName: remoteName,
            coachInterests: remoteInterests,
            points: points,
            loaded: true,
          ),
        );
      } else {
        emit(state.copyWith(points: points, loaded: true));
      }
    } catch (_) {}
  }

  void hydrate(String? coachId) {
    if (_coachEpoch != 0) return;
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
    if (id.isEmpty || id == state.coachId) return;
    _coachEpoch++;
    emit(
      state.copyWith(
        coachId: id,
        coachName: '',
        coachInterests: const [],
        saving: true,
      ),
    );

    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_prefsKey, id);
    await prefs.setString(_nameKey, '');
    await prefs.setStringList(_interestsKey, const []);

    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid != null) {
      try {
        await FirebaseFirestore.instance.collection('users').doc(uid).set(
          {
            'coachId': id,
            'coachName': '',
            'coachInterests': <String>[],
            'coachPoints': state.points,
          },
          SetOptions(merge: true),
        );
      } catch (_) {}
    }

    emit(state.copyWith(coachId: id, saving: false, loaded: true));
  }

  /// Empty [name] restores the character's own name.
  Future<bool> renameCoach(String name) async {
    if (!state.hasCoach) return false;
    var trimmed = name.trim();
    if (trimmed.length > 24) trimmed = trimmed.substring(0, 24);
    final stored = trimmed == state.character.name ? '' : trimmed;
    if (stored == state.coachName.trim()) return false;

    _coachEpoch++;
    emit(state.copyWith(coachName: stored, saving: true));

    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_nameKey, stored);

    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid != null) {
      try {
        await FirebaseFirestore.instance.collection('users').doc(uid).set(
          {'coachName': stored},
          SetOptions(merge: true),
        );
      } catch (_) {}
    }

    if (!isClosed) {
      emit(state.copyWith(coachName: stored, saving: false, loaded: true));
    }
    return true;
  }

  /// Empty or the character's own topics restores the defaults.
  Future<bool> setCoachInterests(List<String> names) async {
    if (!state.hasCoach) return false;
    final cleaned = _cleanInterestNames(names);
    final defaults = state.character.focusCategories.map((c) => c.name).toList();
    final stored = cleaned.isEmpty || _sameNames(cleaned, defaults)
        ? <String>[]
        : cleaned;
    if (_sameNames(stored, state.coachInterests)) return false;

    _coachEpoch++;
    emit(state.copyWith(coachInterests: stored, saving: true));

    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(_interestsKey, stored);

    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid != null) {
      try {
        await FirebaseFirestore.instance.collection('users').doc(uid).set(
          {'coachInterests': stored},
          SetOptions(merge: true),
        );
      } catch (_) {}
    }

    if (!isClosed) {
      emit(state.copyWith(coachInterests: stored, saving: false, loaded: true));
    }
    return true;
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
    _coachEpoch = 0;
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_prefsKey);
    await prefs.remove(_nameKey);
    await prefs.remove(_interestsKey);
    await _pointsStore.clear();
    await CoachMilestoneRewards().clear();
    await CoachWelcomeBackStore().clear();
    emit(const CoachState(loaded: true));
  }

  static List<String> _cleanInterestNames(dynamic raw) {
    if (raw is! List) return const [];
    final out = <String>[];
    for (final item in raw) {
      final name = item.toString().trim();
      if (name.isEmpty) continue;
      final known = ListeningCategory.values.any((c) => c.name == name);
      if (!known || out.contains(name)) continue;
      out.add(name);
    }
    return out;
  }

  static bool _sameNames(List<String> a, List<String> b) {
    if (a.length != b.length) return false;
    final left = [...a]..sort();
    final right = [...b]..sort();
    for (var i = 0; i < left.length; i++) {
      if (left[i] != right[i]) return false;
    }
    return true;
  }
}
