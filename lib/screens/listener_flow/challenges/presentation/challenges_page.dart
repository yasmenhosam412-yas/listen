import 'package:cached_network_image/cached_network_image.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:liste/core/global/get_user_data_by_uid.dart';
import 'package:liste/core/monetization/premium_access.dart';
import 'package:liste/core/utils/app_colors.dart';
import 'package:liste/core/utils/app_texts.dart';
import 'package:liste/core/utils/toasts.dart';
import 'package:liste/screens/auth/data/models/user_model.dart';
import 'package:liste/screens/listener_flow/challenges/data/challenges_store.dart';
import 'package:liste/screens/listener_flow/challenges/data/listening_challenge.dart';
import 'package:liste/screens/listener_flow/challenges/presentation/challenges_cubit.dart';
import 'package:liste/screens/listener_flow/user_home_tab/presentation/screens/widgets/home_page_theme.dart';

Future<void> openChallengesPage(BuildContext context) {
  return Navigator.of(context).push(
    MaterialPageRoute<void>(
      builder: (_) => BlocProvider(
        create: (_) => ChallengesCubit()..watch(),
        child: const ChallengesPage(),
      ),
    ),
  );
}

class ChallengesPage extends StatelessWidget {
  const ChallengesPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Theme(
      data: HomePageTheme.pageTheme(context),
      child: Scaffold(
        backgroundColor: HomePageTheme.canvas,
        appBar: AppBar(
          backgroundColor: HomePageTheme.canvas,
          elevation: 0,
          scrolledUnderElevation: 0,
          iconTheme: IconThemeData(color: HomePageTheme.inkPrimary),
          title: Text(
            AppTexts.challengeDuel,
            style: TextStyle(
              fontWeight: FontWeight.w800,
              color: HomePageTheme.inkPrimary,
            ),
          ),
        ),
        floatingActionButton: FloatingActionButton.extended(
          onPressed: () => _openNewChallenge(context),
          backgroundColor: AppColors.primary2,
          foregroundColor: Colors.white,
          icon: const Icon(Icons.sports_kabaddi_rounded),
          label: Text(AppTexts.challengeNew),
        ),
        body: BlocConsumer<ChallengesCubit, ChallengesState>(
          listenWhen: (p, c) => p.error != c.error || p.successMessage != c.successMessage,
          listener: (context, state) {
            if (state.error != null && state.error!.isNotEmpty) {
              Toasts.displayToast(_errorText(state.error!));
            }
            if (state.successMessage != null &&
                state.successMessage!.isNotEmpty) {
              Toasts.displayToast(_successText(state.successMessage!));
            }
          },
          builder: (context, state) {
            if (state.loading && state.challenges.isEmpty) {
              return Center(
                child: CircularProgressIndicator(color: HomePageTheme.inkPrimary),
              );
            }
            if (state.challenges.isEmpty) {
              return _EmptyChallenges(onStart: () => _openNewChallenge(context));
            }
            return ListView(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 100),
              children: [
                if (state.incoming.isNotEmpty) ...[
                  _SectionTitle(AppTexts.challengeIncoming),
                  const SizedBox(height: 10),
                  for (final item in state.incoming)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: _IncomingCard(challenge: item),
                    ),
                  const SizedBox(height: 8),
                ],
                if (state.live.isNotEmpty) ...[
                  _SectionTitle(AppTexts.challengeActive),
                  const SizedBox(height: 10),
                  for (final item in state.live)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: _LiveCard(challenge: item),
                    ),
                  const SizedBox(height: 8),
                ],
                if (state.outgoingPending.isNotEmpty) ...[
                  _SectionTitle(AppTexts.challengeWaitingTitle),
                  const SizedBox(height: 10),
                  for (final item in state.outgoingPending)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: _WaitingCard(challenge: item),
                    ),
                  const SizedBox(height: 8),
                ],
                if (state.history.isNotEmpty) ...[
                  _SectionTitle(AppTexts.challengeHistory),
                  const SizedBox(height: 10),
                  for (final item in state.history.take(20))
                    Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: _HistoryCard(challenge: item),
                    ),
                ],
              ],
            );
          },
        ),
      ),
    );
  }

  Future<void> _openNewChallenge(BuildContext context) async {
    final cubit = context.read<ChallengesCubit>();
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: HomePageTheme.canvas,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => BlocProvider.value(
        value: cubit,
        child: const NewChallengeSheet(),
      ),
    );
  }

  String _errorText(String code) {
    switch (code) {
      case 'invalid_opponent':
        return AppTexts.challengeCannotSelf;
      case 'challenge_limit':
        return AppTexts.challengeLimit;
      case 'challenge_already_open':
        return AppTexts.challengeAlreadyOpen;
      default:
        return code;
    }
  }

  String _successText(String code) {
    switch (code) {
      case 'challenge_sent':
        return AppTexts.challengeSent;
      case 'challenge_accepted':
        return AppTexts.challengeAccepted;
      case 'challenge_declined':
        return AppTexts.challengeDeclined;
      default:
        return code;
    }
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.text);
  final String text;

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: TextStyle(
        fontSize: 16,
        fontWeight: FontWeight.w800,
        color: HomePageTheme.inkPrimary,
      ),
    );
  }
}

class _EmptyChallenges extends StatelessWidget {
  const _EmptyChallenges({required this.onStart});
  final VoidCallback onStart;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(32),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.sports_kabaddi_rounded, size: 56, color: HomePageTheme.inkMuted),
          const SizedBox(height: 16),
          Text(
            AppTexts.challengeEmpty,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontWeight: FontWeight.w800,
              fontSize: 18,
              color: HomePageTheme.inkPrimary,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            AppTexts.challengeDuelHint,
            textAlign: TextAlign.center,
            style: TextStyle(color: HomePageTheme.inkMuted, height: 1.4),
          ),
          const SizedBox(height: 20),
          FilledButton.icon(
            onPressed: onStart,
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.primary2,
              foregroundColor: Colors.white,
            ),
            icon: const Icon(Icons.bolt_rounded),
            label: Text(AppTexts.challengeNew),
          ),
        ],
      ),
    );
  }
}

class _IncomingCard extends StatelessWidget {
  const _IncomingCard({required this.challenge});
  final ListeningChallenge challenge;

  @override
  Widget build(BuildContext context) {
    return _CardShell(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _RivalRow(
            name: challenge.hostName,
            image: challenge.hostImage,
            subtitle: AppTexts.challengeTargetN(challenge.target),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: () =>
                      context.read<ChallengesCubit>().decline(challenge.id),
                  child: Text(AppTexts.challengeDecline),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: FilledButton(
                  onPressed: () =>
                      context.read<ChallengesCubit>().accept(challenge.id),
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.primary2,
                    foregroundColor: Colors.white,
                  ),
                  child: Text(AppTexts.challengeAccept),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _WaitingCard extends StatelessWidget {
  const _WaitingCard({required this.challenge});
  final ListeningChallenge challenge;

  @override
  Widget build(BuildContext context) {
    return _CardShell(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _RivalRow(
            name: challenge.opponentName,
            image: challenge.opponentImage,
            subtitle: AppTexts.challengeWaiting(challenge.opponentName),
          ),
          const SizedBox(height: 10),
          Align(
            alignment: AlignmentDirectional.centerEnd,
            child: TextButton(
              onPressed: () =>
                  context.read<ChallengesCubit>().cancel(challenge.id),
              child: Text(AppTexts.challengeCancel),
            ),
          ),
        ],
      ),
    );
  }
}

class _LiveCard extends StatelessWidget {
  const _LiveCard({required this.challenge});
  final ListeningChallenge challenge;

  @override
  Widget build(BuildContext context) {
    final uid = FirebaseAuth.instance.currentUser?.uid ?? '';
    final mine = challenge.myScore(uid);
    final theirs = challenge.theirScore(uid);
    final target = challenge.target;
    return _CardShell(
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: _ScoreSide(
                  name: AppTexts.challengeYou,
                  image: '',
                  score: mine,
                  target: target,
                  accent: AppColors.primary2,
                  self: true,
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8),
                child: Text(
                  AppTexts.challengeVs,
                  style: TextStyle(
                    fontWeight: FontWeight.w900,
                    color: HomePageTheme.inkMuted,
                  ),
                ),
              ),
              Expanded(
                child: _ScoreSide(
                  name: challenge.rivalName(uid),
                  image: challenge.rivalImage(uid),
                  score: theirs,
                  target: target,
                  accent: Colors.deepOrange,
                  self: false,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            AppTexts.challengeTimeLeft(_formatLeft(challenge.timeLeft)),
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: HomePageTheme.inkMuted,
            ),
          ),
        ],
      ),
    );
  }
}

class _HistoryCard extends StatelessWidget {
  const _HistoryCard({required this.challenge});
  final ListeningChallenge challenge;

  @override
  Widget build(BuildContext context) {
    final uid = FirebaseAuth.instance.currentUser?.uid ?? '';
    final result = challenge.isDraw
        ? AppTexts.challengeDraw
        : challenge.iWon(uid)
            ? AppTexts.challengeWon
            : challenge.status == ChallengeStatus.declined
                ? AppTexts.challengeDeclined
                : challenge.status == ChallengeStatus.cancelled
                    ? AppTexts.challengeCancel
                    : AppTexts.challengeLost;
    return _CardShell(
      child: Row(
        children: [
          Expanded(
            child: _RivalRow(
              name: challenge.rivalName(uid),
              image: challenge.rivalImage(uid),
              subtitle: AppTexts.challengeScore(
                challenge.myScore(uid),
                challenge.theirScore(uid),
              ),
            ),
          ),
          Text(
            result,
            style: TextStyle(
              fontWeight: FontWeight.w800,
              color: challenge.iWon(uid)
                  ? const Color(0xFF2E7D32)
                  : HomePageTheme.inkPrimary,
            ),
          ),
        ],
      ),
    );
  }
}

class _ScoreSide extends StatelessWidget {
  const _ScoreSide({
    required this.name,
    required this.image,
    required this.score,
    required this.target,
    required this.accent,
    required this.self,
  });

  final String name;
  final String image;
  final int score;
  final int target;
  final Color accent;
  final bool self;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        _Avatar(url: image, name: name, self: self),
        const SizedBox(height: 8),
        Text(
          name,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          textAlign: TextAlign.center,
          style: TextStyle(
            fontWeight: FontWeight.w800,
            fontSize: 13,
            color: HomePageTheme.inkPrimary,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          AppTexts.challengeProgress(score, target),
          style: TextStyle(fontWeight: FontWeight.w800, color: accent),
        ),
        const SizedBox(height: 6),
        ClipRRect(
          borderRadius: BorderRadius.circular(99),
          child: LinearProgressIndicator(
            value: target == 0 ? 0 : (score / target).clamp(0.0, 1.0),
            minHeight: 7,
            backgroundColor: accent.withValues(alpha: 0.12),
            valueColor: AlwaysStoppedAnimation(accent),
          ),
        ),
      ],
    );
  }
}

class _RivalRow extends StatelessWidget {
  const _RivalRow({
    required this.name,
    required this.image,
    required this.subtitle,
  });

  final String name;
  final String image;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        _Avatar(url: image, name: name),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontWeight: FontWeight.w800,
                  fontSize: 15,
                  color: HomePageTheme.inkPrimary,
                ),
              ),
              Text(
                subtitle,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 12,
                  color: HomePageTheme.inkMuted,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _Avatar extends StatelessWidget {
  const _Avatar({required this.url, required this.name, this.self = false});

  final String url;
  final String name;
  final bool self;

  @override
  Widget build(BuildContext context) {
    final me = FirebaseAuth.instance.currentUser;
    final image = self ? (me?.photoURL ?? url) : url;
    return CircleAvatar(
      radius: 22,
      backgroundColor: AppColors.primary2.withValues(alpha: 0.15),
      backgroundImage: image.isNotEmpty ? CachedNetworkImageProvider(image) : null,
      child: image.isEmpty
          ? Text(
              name.isEmpty ? '?' : name.characters.first.toUpperCase(),
              style: const TextStyle(
                fontWeight: FontWeight.w800,
                color: AppColors.primary2,
              ),
            )
          : null,
    );
  }
}

class _CardShell extends StatelessWidget {
  const _CardShell({required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: HomePageTheme.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: HomePageTheme.hairline),
        boxShadow: HomePageTheme.cardShadow,
      ),
      child: child,
    );
  }
}

class NewChallengeSheet extends StatefulWidget {
  const NewChallengeSheet({super.key});

  @override
  State<NewChallengeSheet> createState() => _NewChallengeSheetState();
}

class _NewChallengeSheetState extends State<NewChallengeSheet> {
  final _store = ChallengesStore();
  final _search = TextEditingController();
  List<UserModel> _all = [];
  bool _loadingUsers = true;
  UserModel? _picked;
  int _target = 5;
  int _hours = 72;
  String _theme = 'classic';

  List<UserModel> get _users {
    final q = _search.text.trim().toLowerCase();
    if (q.isEmpty) return _all;
    return _all
        .where(
          (u) =>
              u.username.toLowerCase().contains(q) ||
              u.email.toLowerCase().contains(q),
        )
        .toList();
  }

  @override
  void initState() {
    super.initState();
    _loadUsers();
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  Future<void> _loadUsers() async {
    setState(() => _loadingUsers = true);
    try {
      final users = await _store.searchListeners('');
      if (!mounted) return;
      setState(() {
        _all = users;
        _loadingUsers = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _all = [];
        _loadingUsers = false;
      });
    }
  }

  Future<void> _send() async {
    final opponent = _picked;
    if (opponent == null) return;
    final uid = FirebaseAuth.instance.currentUser?.uid ?? '';
    final profile = await GetUserDataByUID(uid: uid).call();
    if (!mounted) return;
    final host = UserModel(
      id: uid,
      username: (profile?.username ?? '').trim().isNotEmpty
          ? profile!.username.trim()
          : (FirebaseAuth.instance.currentUser?.displayName ?? 'Me'),
      email: profile?.email ?? '',
      image: (profile?.image ?? '').trim().isNotEmpty
          ? profile!.image
          : (FirebaseAuth.instance.currentUser?.photoURL ?? ''),
      type: profile?.type ?? 'listener',
      listeningCategories: profile?.listeningCategories ?? const [],
    );
    final ok = await context.read<ChallengesCubit>().create(
          host: host,
          opponent: opponent,
          target: _target,
          durationHours: _hours,
          maxOpen: PremiumAccess.challengeLimit(
            PremiumAccess.unlocksNonCore(context),
          ),
          theme: _theme,
        );
    if (ok && mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final keyboard = MediaQuery.viewInsetsOf(context).bottom;
    final listHeight = keyboard > 80 ? 168.0 : 320.0;

    return Padding(
      padding: EdgeInsets.only(
        left: 16,
        right: 16,
        top: 8,
        bottom: keyboard + 16,
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          return ConstrainedBox(
            constraints: BoxConstraints(maxHeight: constraints.maxHeight),
            child: SingleChildScrollView(
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Center(
                    child: Container(
                      width: 36,
                      height: 4,
                      margin: const EdgeInsets.only(bottom: 12),
                      decoration: BoxDecoration(
                        color: HomePageTheme.inkMuted.withValues(alpha: 0.35),
                        borderRadius: BorderRadius.circular(99),
                      ),
                    ),
                  ),
                  Text(
                    AppTexts.challengePickOpponent,
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w800,
                      color: HomePageTheme.inkPrimary,
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _search,
                    onChanged: (_) => setState(() {}),
                    textInputAction: TextInputAction.search,
                    decoration: InputDecoration(
                      hintText: AppTexts.challengeSearchUsers,
                      prefixIcon: const Icon(Icons.search_rounded),
                      filled: true,
                      fillColor: HomePageTheme.surface,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: BorderSide(color: HomePageTheme.hairline),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  SizedBox(
                    height: listHeight,
                    child: _loadingUsers
                        ? const Center(child: CircularProgressIndicator())
                        : _users.isEmpty
                            ? Center(child: Text(AppTexts.challengeNoUsers))
                            : ListView.separated(
                                padding: EdgeInsets.zero,
                                itemCount: _users.length,
                                separatorBuilder: (_, __) =>
                                    const SizedBox(height: 6),
                                itemBuilder: (context, index) {
                                  final user = _users[index];
                                  final selected = _picked?.id == user.id;
                                  return ListTile(
                                    selected: selected,
                                    selectedTileColor: AppColors.primary2
                                        .withValues(alpha: 0.1),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                    leading: _Avatar(
                                      url: user.image,
                                      name: user.username,
                                    ),
                                    title: Text(
                                      user.username,
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                    onTap: () => setState(() => _picked = user),
                                  );
                                },
                              ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    AppTexts.challengeTarget,
                    style: TextStyle(
                      fontWeight: FontWeight.w800,
                      color: HomePageTheme.inkPrimary,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [3, 5, 7]
                        .map(
                          (n) => ChoiceChip(
                            label: Text(AppTexts.challengeTargetN(n)),
                            selected: _target == n,
                            onSelected: (_) => setState(() => _target = n),
                          ),
                        )
                        .toList(),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    AppTexts.premiumDuelTheme,
                    style: TextStyle(
                      fontWeight: FontWeight.w800,
                      color: HomePageTheme.inkPrimary,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    children: [
                      for (final theme in ['classic', 'gold', 'night'])
                        ChoiceChip(
                          label: Text(theme),
                          selected: _theme == theme,
                          onSelected: (_) {
                            if (theme != 'classic' &&
                                !PremiumAccess.guard(
                                  context,
                                  toast: AppTexts.premiumDuelThemeLocked,
                                )) {
                              return;
                            }
                            setState(() => _theme = theme);
                          },
                        ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Text(
                    AppTexts.challengeDuration,
                    style: TextStyle(
                      fontWeight: FontWeight.w800,
                      color: HomePageTheme.inkPrimary,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      (24, AppTexts.challengeDurationHours(24)),
                      (72, AppTexts.challengeDurationDays(3)),
                      (168, AppTexts.challengeDurationDays(7)),
                    ]
                        .map(
                          (pair) => ChoiceChip(
                            label: Text(pair.$2),
                            selected: _hours == pair.$1,
                            onSelected: (_) => setState(() => _hours = pair.$1),
                          ),
                        )
                        .toList(),
                  ),
                  const SizedBox(height: 16),
                  FilledButton(
                    onPressed: _picked == null ? null : _send,
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.primary2,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                    ),
                    child: Text(AppTexts.challengeSend),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

String _formatLeft(Duration? left) {
  if (left == null) return '—';
  if (left.inSeconds <= 0) return AppTexts.challengeExpired;
  final days = left.inDays;
  final hours = left.inHours % 24;
  final minutes = left.inMinutes % 60;
  if (days > 0) return AppTexts.challengeTimeLeftDays(days, hours);
  return AppTexts.challengeTimeLeftHours(hours, minutes);
}
