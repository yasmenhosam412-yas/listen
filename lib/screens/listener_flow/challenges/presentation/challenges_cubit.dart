import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:liste/screens/auth/data/models/user_model.dart';
import 'package:liste/screens/listener_flow/challenges/data/challenge_push.dart';
import 'package:liste/screens/listener_flow/challenges/data/challenges_store.dart';
import 'package:liste/screens/listener_flow/challenges/data/listening_challenge.dart';

class ChallengesState {
  const ChallengesState({
    this.challenges = const [],
    this.loading = true,
    this.working = false,
    this.error,
    this.successMessage,
  });

  final List<ListeningChallenge> challenges;
  final bool loading;
  final bool working;
  final String? error;
  final String? successMessage;

  List<ListeningChallenge> get incoming => challenges
      .where(
        (c) =>
            c.isPending &&
            c.opponentId == (FirebaseAuth.instance.currentUser?.uid ?? ''),
      )
      .toList();

  List<ListeningChallenge> get outgoingPending => challenges
      .where(
        (c) =>
            c.isPending &&
            c.hostId == (FirebaseAuth.instance.currentUser?.uid ?? ''),
      )
      .toList();

  List<ListeningChallenge> get live =>
      challenges.where((c) => c.isActive).toList();

  List<ListeningChallenge> get history =>
      challenges.where((c) => c.isFinished).toList();

  ChallengesState copyWith({
    List<ListeningChallenge>? challenges,
    bool? loading,
    bool? working,
    String? error,
    String? successMessage,
    bool clearError = false,
    bool clearMessage = false,
  }) {
    return ChallengesState(
      challenges: challenges ?? this.challenges,
      loading: loading ?? this.loading,
      working: working ?? this.working,
      error: clearError ? null : error ?? this.error,
      successMessage:
          clearMessage ? null : successMessage ?? this.successMessage,
    );
  }
}

class ChallengesCubit extends Cubit<ChallengesState> {
  ChallengesCubit({ChallengesStore? store})
      : _store = store ?? ChallengesStore(),
        super(const ChallengesState());

  final ChallengesStore _store;
  StreamSubscription<List<ListeningChallenge>>? _sub;

  String get _uid => FirebaseAuth.instance.currentUser?.uid ?? '';

  void watch() {
    _sub?.cancel();
    final uid = _uid;
    if (uid.isEmpty) {
      emit(const ChallengesState(loading: false));
      return;
    }
    emit(state.copyWith(loading: true, clearError: true));
    _sub = _store.watchMine(uid).listen(
      (items) {
        emit(
          state.copyWith(
            challenges: items,
            loading: false,
            clearError: true,
          ),
        );
      },
      onError: (Object e) {
        emit(
          state.copyWith(
            loading: false,
            error: e.toString(),
          ),
        );
      },
    );
  }

  Future<bool> create({
    required UserModel host,
    required UserModel opponent,
    required int target,
    required int durationHours,
    int maxOpen = 2,
    String theme = 'classic',
  }) async {
    emit(state.copyWith(working: true, clearError: true, clearMessage: true));
    try {
      final created = await _store.create(
        host: host,
        opponent: opponent,
        target: target,
        durationHours: durationHours,
        maxOpen: maxOpen,
        theme: theme,
      );
      pushChallengeInvite(
        recipientId: opponent.id,
        challengeId: created.id,
        hostName: host.username,
      );
      emit(state.copyWith(working: false, successMessage: 'challenge_sent'));
      return true;
    } on StateError catch (e) {
      emit(state.copyWith(working: false, error: e.message));
      return false;
    } catch (e) {
      emit(state.copyWith(working: false, error: e.toString()));
      return false;
    }
  }

  Future<void> accept(String id) async {
    emit(state.copyWith(working: true, clearError: true, clearMessage: true));
    try {
      final challenge = _byId(id);
      await _store.accept(id);
      if (challenge != null) {
        pushChallengeAccepted(
          recipientId: challenge.hostId,
          challengeId: challenge.id,
          opponentName: challenge.opponentName,
        );
      }
      emit(state.copyWith(working: false, successMessage: 'challenge_accepted'));
    } catch (e) {
      emit(state.copyWith(working: false, error: e.toString()));
    }
  }

  Future<void> decline(String id) async {
    emit(state.copyWith(working: true, clearError: true, clearMessage: true));
    try {
      final challenge = _byId(id);
      await _store.decline(id);
      if (challenge != null) {
        pushChallengeDeclined(
          recipientId: challenge.hostId,
          challengeId: challenge.id,
          opponentName: challenge.opponentName,
        );
      }
      emit(state.copyWith(working: false, successMessage: 'challenge_declined'));
    } catch (e) {
      emit(state.copyWith(working: false, error: e.toString()));
    }
  }

  Future<void> cancel(String id) async {
    emit(state.copyWith(working: true, clearError: true));
    try {
      final challenge = _byId(id);
      await _store.cancel(id);
      if (challenge != null) {
        pushChallengeCancelled(
          recipientId: challenge.opponentId,
          challengeId: challenge.id,
          hostName: challenge.hostName,
        );
      }
      emit(state.copyWith(working: false));
    } catch (e) {
      emit(state.copyWith(working: false, error: e.toString()));
    }
  }

  ListeningChallenge? _byId(String id) {
    for (final challenge in state.challenges) {
      if (challenge.id == id) return challenge;
    }
    return null;
  }

  @override
  Future<void> close() {
    _sub?.cancel();
    return super.close();
  }
}
