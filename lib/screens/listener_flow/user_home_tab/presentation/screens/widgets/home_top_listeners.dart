import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:skeletonizer/skeletonizer.dart';
import 'package:liste/core/utils/app_colors.dart';
import 'package:liste/core/utils/app_texts.dart';
import 'package:liste/core/utils/network_image_url_optimizer.dart';
import 'package:liste/core/utils/toasts.dart';
import 'package:liste/core/widgets/compact_cached_image.dart';
import 'package:liste/core/widgets/confetti_celebration.dart';
import 'package:liste/screens/listener_flow/user_home_tab/data/listener_cheers_store.dart';
import 'package:liste/screens/listener_flow/user_home_tab/data/listening_leaderboard_store.dart';
import 'package:liste/screens/listener_flow/share/top_listener_share_card.dart';

import 'home_page_theme.dart';

class HomeTopListeners extends StatefulWidget {
  const HomeTopListeners({
    super.key,
    this.padding = const EdgeInsets.fromLTRB(16, 8, 16, 4),
  });

  final EdgeInsetsGeometry padding;

  @override
  State<HomeTopListeners> createState() => _HomeTopListenersState();
}

class _HomeTopListenersState extends State<HomeTopListeners> {
  final _store = ListeningLeaderboardStore();

  TopListenersBoard _board = const TopListenersBoard(entries: []);
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    final cached = ListeningLeaderboardStore.lastBoard;
    if (cached != null) {
      _board = cached;
      _loading = false;
    }
    _load();
  }

  Future<void> _load() async {
    unawaited(_store.syncMine());
    final board = await _store.fetchBoard();
    if (!mounted) return;
    setState(() {
      _board = board;
      _loading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final entries = _board.entries;
    final myUid = FirebaseAuth.instance.currentUser?.uid ?? '';
    final inList = entries.any((e) => e.uid == myUid);
    final me = _board.me;
    final showMe = !inList && me != null && me.points > 0;

    return Padding(
      padding: widget.padding,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: HomePageTheme.surface,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: HomePageTheme.hairline),
          boxShadow: HomePageTheme.cardShadow,
        ),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Container(
                    width: 4,
                    height: 18,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(4),
                      gradient: const LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [AppColors.primary, AppColors.primary2],
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          AppTexts.homeTopListeners,
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                            letterSpacing: -0.2,
                            color: HomePageTheme.inkPrimary,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          AppTexts.homeTopListenersHint,
                          style: TextStyle(
                            fontSize: 12,
                            height: 1.25,
                            color: HomePageTheme.inkMuted,
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (_myShareEntry() != null)
                    IconButton(
                      tooltip: AppTexts.share,
                      visualDensity: VisualDensity.compact,
                      onPressed: () => _shareMyPosition(context),
                      icon: Icon(
                        Icons.ios_share_rounded,
                        color: HomePageTheme.inkMuted,
                        size: 20,
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 12),
              if (_loading)
                const _TopListenersSkeleton()
              else if (entries.isEmpty && !showMe)
                _EmptyBoard()
              else ...[
                for (var i = 0; i < entries.length; i++)
                  _ListenerRow(
                    rank: i + 1,
                    entry: entries[i],
                    isMe: entries[i].uid == myUid,
                    onTap: () => _onTapListener(
                      context,
                      entries[i],
                      isMe: entries[i].uid == myUid,
                      rank: i + 1,
                    ),
                  ),
                if (showMe) ...[
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 6),
                    child: Divider(height: 1, color: HomePageTheme.hairline),
                  ),
                  _ListenerRow(
                    rank: null,
                    entry: me,
                    isMe: true,
                    onTap: () => _onTapListener(
                      context,
                      me,
                      isMe: true,
                    ),
                  ),
                ],
              ],
            ],
          ),
        ),
      ),
    );
  }

  ({TopListenerEntry entry, int? rank})? _myShareEntry() {
    final myUid = FirebaseAuth.instance.currentUser?.uid ?? '';
    if (myUid.isEmpty) return null;
    final entries = _board.entries;
    for (var i = 0; i < entries.length; i++) {
      if (entries[i].uid == myUid) {
        return (entry: entries[i], rank: i + 1);
      }
    }
    final me = _board.me;
    if (me != null && me.uid == myUid && me.points > 0) {
      return (entry: me, rank: null);
    }
    return null;
  }

  void _shareMyPosition(BuildContext context) {
    final mine = _myShareEntry();
    if (mine == null) {
      Toasts.displayToast(AppTexts.homeTopListenersCheerSelf);
      return;
    }
    HapticFeedback.selectionClick();
    showTopListenerShareCard(
      context: context,
      entry: mine.entry,
      rank: mine.rank,
    );
  }

  void _onTapListener(
    BuildContext context,
    TopListenerEntry entry, {
    required bool isMe,
    int? rank,
  }) {
    HapticFeedback.selectionClick();
    if (isMe) {
      showTopListenerShareCard(
        context: context,
        entry: entry,
        rank: rank,
      );
      return;
    }
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: HomePageTheme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (ctx) => _CheerSheet(entry: entry),
    );
  }
}

class _TopListenersSkeleton extends StatelessWidget {
  const _TopListenersSkeleton();

  static const _placeholder = TopListenerEntry(
    uid: 'skeleton',
    username: 'Listener name',
    image: '',
    points: 120,
  );

  @override
  Widget build(BuildContext context) {
    return Skeletonizer(
      child: Column(
        children: [
          for (var i = 0; i < ListeningLeaderboardStore.visibleLimit; i++)
            _ListenerRow(
              rank: i + 1,
              entry: _placeholder,
              isMe: false,
              onTap: () {},
            ),
        ],
      ),
    );
  }
}

class _EmptyBoard extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      height: 72,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: HomePageTheme.canvas,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: HomePageTheme.hairline),
      ),
      child: Text(
        AppTexts.homeTopListenersEmpty,
        textAlign: TextAlign.center,
        style: TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w600,
          color: HomePageTheme.inkMuted,
        ),
      ),
    );
  }
}

class _ListenerRow extends StatelessWidget {
  const _ListenerRow({
    required this.rank,
    required this.entry,
    required this.isMe,
    required this.onTap,
  });

  final int? rank;
  final TopListenerEntry entry;
  final bool isMe;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final medal = _medalColor(rank);

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Material(
        color: isMe
            ? AppColors.primary.withValues(
                alpha: HomePageTheme.isDark ? 0.16 : 0.08,
              )
            : Colors.transparent,
        borderRadius: BorderRadius.circular(14),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(14),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
            child: Row(
              children: [
                SizedBox(
                  width: 28,
                  child: Text(
                    rank == null ? '—' : '$rank',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: rank != null && rank! <= 3 ? 15 : 13,
                      fontWeight: FontWeight.w800,
                      color: medal ?? HomePageTheme.inkMuted,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                _Avatar(image: entry.image, name: entry.username, medal: medal),
                const SizedBox(width: 10),
                Expanded(
                  child: Row(
                    children: [
                      Flexible(
                        child: Text(
                          entry.username,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                            color: HomePageTheme.inkPrimary,
                          ),
                        ),
                      ),
                      if (isMe) ...[
                        const SizedBox(width: 6),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 7,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.primary2.withValues(alpha: 0.14),
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Text(
                            AppTexts.homeTopListenersYou,
                            style: const TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w800,
                              color: AppColors.primary2,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  AppTexts.homeTopListenersPoints(entry.points),
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: HomePageTheme.inkMuted,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Color? _medalColor(int? rank) {
    switch (rank) {
      case 1:
        return const Color(0xFFD4A017);
      case 2:
        return const Color(0xFF8E959C);
      case 3:
        return const Color(0xFFC67B3E);
      default:
        return null;
    }
  }
}

class _Avatar extends StatelessWidget {
  const _Avatar({
    required this.image,
    required this.name,
    required this.medal,
  });

  final String image;
  final String name;
  final Color? medal;

  @override
  Widget build(BuildContext context) {
    final trimmed = name.trim();
    final initial =
        trimmed.isEmpty ? '?' : trimmed.substring(0, 1).toUpperCase();
    final borderColor = medal;

    return Container(
      width: 40,
      height: 40,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: borderColor == null
            ? null
            : Border.all(color: borderColor, width: 2),
      ),
      child: ClipOval(
        child: image.trim().isNotEmpty
            ? CompactCachedImage(
                imageUrl: image,
                width: 40,
                height: 40,
                preset: NetworkImagePreset.mini,
                errorWidget: (_) => _Fallback(initial: initial),
              )
            : _Fallback(initial: initial),
      ),
    );
  }
}

class _Fallback extends StatelessWidget {
  const _Fallback({required this.initial});

  final String initial;

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: AppColors.primary.withValues(alpha: 0.18),
      child: Center(
        child: Text(
          initial,
          style: const TextStyle(
            fontWeight: FontWeight.w800,
            color: AppColors.primary2,
          ),
        ),
      ),
    );
  }
}

class _CheerSheet extends StatefulWidget {
  const _CheerSheet({required this.entry});

  final TopListenerEntry entry;

  @override
  State<_CheerSheet> createState() => _CheerSheetState();
}

class _CheerSheetState extends State<_CheerSheet> {
  final _store = ListenerCheersStore();
  ListenerCheerKind? _sending;

  Future<void> _send(ListenerCheerKind kind) async {
    if (_sending != null) return;
    setState(() => _sending = kind);
    try {
      final id = await _store.send(
        toId: widget.entry.uid,
        toName: widget.entry.username,
        kind: kind,
      );
      if (!mounted) return;
      Navigator.of(context).pop();
      if (kind == ListenerCheerKind.congrats ||
          kind == ListenerCheerKind.fire) {
        showConfettiCelebration(context, episodeUuid: id);
      }
      Toasts.displayToast(AppTexts.homeTopListenersCheerSent);
    } on StateError catch (e) {
      if (!mounted) return;
      setState(() => _sending = null);
      Toasts.displayToast(
        e.message == 'already_sent'
            ? AppTexts.homeTopListenersCheerAlready
            : AppTexts.homeTopListenersCheerFailed,
      );
    } catch (_) {
      if (!mounted) return;
      setState(() => _sending = null);
      Toasts.displayToast(AppTexts.homeTopListenersCheerFailed);
    }
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 10, 20, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: 36,
                height: 4,
                decoration: BoxDecoration(
                  color: HomePageTheme.hairline,
                  borderRadius: BorderRadius.circular(99),
                ),
              ),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                _Avatar(
                  image: widget.entry.image,
                  name: widget.entry.username,
                  medal: null,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        widget.entry.username,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                          color: HomePageTheme.inkPrimary,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        AppTexts.homeTopListenersPoints(widget.entry.points),
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: HomePageTheme.inkMuted,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 18),
            Text(
              AppTexts.homeTopListenersCheerTitle,
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w800,
                color: HomePageTheme.inkPrimary,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              AppTexts.homeTopListenersCheerHint,
              style: TextStyle(
                fontSize: 12,
                color: HomePageTheme.inkMuted,
              ),
            ),
            const SizedBox(height: 14),
            GridView.count(
              crossAxisCount: 2,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              mainAxisSpacing: 10,
              crossAxisSpacing: 10,
              childAspectRatio: 2.4,
              children: [
                _CheerAction(
                  kind: ListenerCheerKind.congrats,
                  icon: Icons.celebration_rounded,
                  color: const Color(0xFFE6B422),
                  busy: _sending == ListenerCheerKind.congrats,
                  enabled: _sending == null,
                  onTap: () => _send(ListenerCheerKind.congrats),
                ),
                _CheerAction(
                  kind: ListenerCheerKind.support,
                  icon: Icons.favorite_rounded,
                  color: const Color(0xFFE53935),
                  busy: _sending == ListenerCheerKind.support,
                  enabled: _sending == null,
                  onTap: () => _send(ListenerCheerKind.support),
                ),
                _CheerAction(
                  kind: ListenerCheerKind.fire,
                  icon: Icons.local_fire_department_rounded,
                  color: const Color(0xFFE85D04),
                  busy: _sending == ListenerCheerKind.fire,
                  enabled: _sending == null,
                  onTap: () => _send(ListenerCheerKind.fire),
                ),
                _CheerAction(
                  kind: ListenerCheerKind.keepGoing,
                  icon: Icons.emoji_people_rounded,
                  color: const Color(0xFF2F9E6A),
                  busy: _sending == ListenerCheerKind.keepGoing,
                  enabled: _sending == null,
                  onTap: () => _send(ListenerCheerKind.keepGoing),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _CheerAction extends StatelessWidget {
  const _CheerAction({
    required this.kind,
    required this.icon,
    required this.color,
    required this.busy,
    required this.enabled,
    required this.onTap,
  });

  final ListenerCheerKind kind;
  final IconData icon;
  final Color color;
  final bool busy;
  final bool enabled;
  final VoidCallback onTap;

  String get _label {
    switch (kind) {
      case ListenerCheerKind.congrats:
        return AppTexts.homeTopListenersCheerCongrats;
      case ListenerCheerKind.support:
        return AppTexts.homeTopListenersCheerSupport;
      case ListenerCheerKind.fire:
        return AppTexts.homeTopListenersCheerFire;
      case ListenerCheerKind.keepGoing:
        return AppTexts.homeTopListenersCheerKeepGoing;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Material(
      color: color.withValues(alpha: HomePageTheme.isDark ? 0.22 : 0.12),
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: enabled ? onTap : null,
        borderRadius: BorderRadius.circular(14),
        child: Opacity(
          opacity: enabled ? 1 : 0.55,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                if (busy)
                  SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: color,
                    ),
                  )
                else
                  Icon(icon, size: 18, color: color),
                const SizedBox(width: 8),
                Flexible(
                  child: Text(
                    _label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w800,
                      color: HomePageTheme.inkPrimary,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
