import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:liste/core/global/get_user_data_by_uid.dart';
import 'package:liste/core/monetization/premium_access.dart';
import 'package:liste/core/utils/app_colors.dart';
import 'package:liste/core/utils/app_texts.dart';
import 'package:liste/core/utils/toasts.dart';
import 'package:liste/screens/listener_flow/clubs/club_listen_reminders.dart';
import 'package:liste/screens/listener_flow/clubs/listening_club_detail.dart';
import 'package:liste/screens/listener_flow/clubs/listening_club_models.dart';
import 'package:liste/screens/listener_flow/user_home_tab/data/models/popular_content_model.dart';
import 'package:liste/screens/listener_flow/user_home_tab/presentation/screens/widgets/home_page_theme.dart';
import 'package:uuid/uuid.dart';

Future<void> openListeningClubs(
  BuildContext context, {
  required void Function(
    EpisodeModel episode,
    Duration progress,
    List<EpisodeModel> episodes,
  ) onPlay,
  String? initialClubId,
}) async {
  if (!PremiumAccess.guard(context, toast: AppTexts.premiumClubsLocked)) {
    return;
  }
  await Navigator.of(context).push(
    MaterialPageRoute<void>(
      builder: (_) => ListeningClubsPage(
        onPlay: onPlay,
        initialClubId: initialClubId,
      ),
    ),
  );
}

class ListeningClubsPage extends StatefulWidget {
  const ListeningClubsPage({
    super.key,
    required this.onPlay,
    this.initialClubId,
  });

  final void Function(
    EpisodeModel episode,
    Duration progress,
    List<EpisodeModel> episodes,
  ) onPlay;
  final String? initialClubId;

  @override
  State<ListeningClubsPage> createState() => _ListeningClubsPageState();
}

class _ListeningClubsPageState extends State<ListeningClubsPage> {
  final _name = TextEditingController();
  bool _creating = false;

  String get _uid => FirebaseAuth.instance.currentUser?.uid ?? '';

  CollectionReference<Map<String, dynamic>> get _col =>
      FirebaseFirestore.instance.collection('listening_clubs');

  @override
  void initState() {
    super.initState();
    unawaited(ClubListenReminders.syncForCurrentUser());
    final id = widget.initialClubId?.trim() ?? '';
    if (id.isEmpty) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => ListeningClubDetailPage(
            clubId: id,
            onPlay: widget.onPlay,
          ),
        ),
      );
    });
  }

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _create() async {
    final name = _name.text.trim();
    if (name.isEmpty || _uid.isEmpty || _creating) return;
    setState(() => _creating = true);
    try {
      var ownerName =
          (FirebaseAuth.instance.currentUser?.displayName ?? '').trim();
      if (ownerName.isEmpty) {
        final profile = await GetUserDataByUID(uid: _uid).call();
        ownerName = (profile?.username ?? '').trim();
      }
      await _col.doc(const Uuid().v4()).set({
        'name': name,
        'ownerId': _uid,
        'ownerName': ownerName,
        'memberIds': [_uid],
        'weeklyGoal': 3,
        'listenTimes': const [],
        'suggestions': const [],
        'createdAt': FieldValue.serverTimestamp(),
      });
      _name.clear();
    } catch (e) {
      Toasts.displayToast(e.toString());
    } finally {
      if (mounted) setState(() => _creating = false);
    }
  }

  Future<void> _join(String clubId) async {
    if (_uid.isEmpty) return;
    try {
      await _col.doc(clubId).update({
        'memberIds': FieldValue.arrayUnion([_uid]),
      });
      unawaited(ClubListenReminders.syncForCurrentUser());
    } catch (e) {
      Toasts.displayToast(e.toString());
    }
  }

  void _open(ListeningClub club) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => ListeningClubDetailPage(
          clubId: club.id,
          onPlay: widget.onPlay,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Theme(
      data: HomePageTheme.pageTheme(context),
      child: Scaffold(
        backgroundColor: HomePageTheme.canvas,
        appBar: AppBar(
          title: Text(AppTexts.premiumClubs),
          titleSpacing: 16,
        ),
        body: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 8),
              child: Row(
                children: [
                  Expanded(
                    child: SizedBox(
                      height: 42,
                      child: TextField(
                        controller: _name,
                        style: const TextStyle(fontSize: 14),
                        decoration: InputDecoration(
                          isDense: true,
                          hintText: AppTexts.premiumClubNameHint,
                          filled: true,
                          fillColor: HomePageTheme.surface,
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 10,
                          ),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(10),
                            borderSide: BorderSide(color: HomePageTheme.hairline),
                          ),
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(10),
                            borderSide: BorderSide(color: HomePageTheme.hairline),
                          ),
                          focusedBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(10),
                            borderSide: BorderSide(
                              color: AppColors.primary.withValues(alpha: 0.7),
                            ),
                          ),
                        ),
                        onSubmitted: (_) => _create(),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  SizedBox(
                    height: 42,
                    child: TextButton(
                      onPressed: _creating ? null : _create,
                      style: TextButton.styleFrom(
                        foregroundColor: AppColors.primary,
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                      ),
                      child: Text(
                        _creating
                            ? AppTexts.pleaseWait
                            : AppTexts.premiumClubCreate,
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Divider(height: 1, color: HomePageTheme.hairline),
            Expanded(
              child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                stream: _col.snapshots(),
                builder: (context, snap) {
                  if (snap.hasError) {
                    return Center(
                      child: Padding(
                        padding: const EdgeInsets.all(20),
                        child: Text(
                          snap.error.toString(),
                          textAlign: TextAlign.center,
                        ),
                      ),
                    );
                  }
                  if (snap.connectionState == ConnectionState.waiting &&
                      !snap.hasData) {
                    return const Center(child: CircularProgressIndicator());
                  }
                  final clubs = (snap.data?.docs ?? const [])
                      .map((doc) => ListeningClub.fromDoc(doc.id, doc.data()))
                      .toList()
                    ..sort((a, b) {
                      final aMs = a.createdAt?.millisecondsSinceEpoch ?? 0;
                      final bMs = b.createdAt?.millisecondsSinceEpoch ?? 0;
                      return bMs.compareTo(aMs);
                    });
                  if (clubs.isEmpty) {
                    return Center(
                      child: Padding(
                        padding: const EdgeInsets.all(24),
                        child: Text(
                          AppTexts.premiumClubsEmpty,
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 13,
                            color: HomePageTheme.inkMuted,
                          ),
                        ),
                      ),
                    );
                  }
                  return ListView.separated(
                    padding: const EdgeInsets.only(bottom: 20),
                    itemCount: clubs.length,
                    separatorBuilder: (_, __) => Divider(
                      height: 1,
                      indent: 60,
                      color: HomePageTheme.hairline,
                    ),
                    itemBuilder: (context, index) {
                      final club = clubs[index];
                      final uid = _uid;
                      final joined = club.isMember(uid);
                      final admin = club.isOwner(uid);
                      final adminName = club.ownerName.trim().isEmpty
                          ? AppTexts.premiumClubAdmin
                          : club.ownerName.trim();
                      return _ClubRow(
                        club: club,
                        adminName: adminName,
                        isAdmin: admin,
                        isJoined: joined,
                        onOpen: () => _open(club),
                        onJoin: () => _join(club.id),
                      );
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

String _clubMonogram(String name) {
  final parts = name
      .trim()
      .split(RegExp(r'\s+'))
      .where((p) => p.isNotEmpty)
      .toList();
  if (parts.isEmpty) return '?';
  if (parts.length == 1) {
    final s = parts.first;
    return s.length >= 2
        ? s.substring(0, 2).toUpperCase()
        : s.substring(0, 1).toUpperCase();
  }
  final a = parts[0].isNotEmpty ? parts[0][0] : '';
  final b = parts[1].isNotEmpty ? parts[1][0] : '';
  return ('$a$b').toUpperCase();
}

class _ClubRow extends StatelessWidget {
  const _ClubRow({
    required this.club,
    required this.adminName,
    required this.isAdmin,
    required this.isJoined,
    required this.onOpen,
    required this.onJoin,
  });

  final ListeningClub club;
  final String adminName;
  final bool isAdmin;
  final bool isJoined;
  final VoidCallback onOpen;
  final VoidCallback onJoin;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onOpen,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        child: Row(
          children: [
            CircleAvatar(
              radius: 18,
              backgroundColor: HomePageTheme.surfaceMuted,
              child: Text(
                _clubMonogram(club.name),
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                  color: HomePageTheme.inkPrimary,
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    club.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: HomePageTheme.inkPrimary,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '${AppTexts.premiumClubMembers(club.memberIds.length)} · $adminName',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 12,
                      color: HomePageTheme.inkMuted,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            if (isAdmin)
              Text(
                AppTexts.premiumClubYouAdmin,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: AppColors.primary,
                ),
              )
            else if (isJoined)
              Text(
                AppTexts.premiumClubJoined,
                style: TextStyle(
                  fontSize: 12,
                  color: HomePageTheme.inkMuted,
                ),
              )
            else
              TextButton(
                onPressed: onJoin,
                style: TextButton.styleFrom(
                  minimumSize: const Size(44, 36),
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  foregroundColor: AppColors.primary,
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
                child: Text(
                  AppTexts.premiumClubJoin,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
