import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:liste/core/global/get_user_data_by_uid.dart';
import 'package:liste/core/monetization/premium_access.dart';
import 'package:liste/core/utils/app_colors.dart';
import 'package:liste/core/utils/app_texts.dart';
import 'package:liste/core/utils/toasts.dart';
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
        appBar: AppBar(title: Text(AppTexts.premiumClubs)),
        body: Column(
          children: [
            Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _name,
                      decoration: InputDecoration(
                        hintText: AppTexts.premiumClubNameHint,
                      ),
                      onSubmitted: (_) => _create(),
                    ),
                  ),
                  const SizedBox(width: 8),
                  FilledButton(
                    onPressed: _creating ? null : _create,
                    child: Text(AppTexts.premiumClubCreate),
                  ),
                ],
              ),
            ),
            Expanded(
              child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                stream: _col.snapshots(),
                builder: (context, snap) {
                  if (snap.hasError) {
                    return Center(
                      child: Padding(
                        padding: const EdgeInsets.all(24),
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
                        padding: const EdgeInsets.all(32),
                        child: Text(
                          AppTexts.premiumClubsEmpty,
                          textAlign: TextAlign.center,
                          style: TextStyle(color: HomePageTheme.inkMuted),
                        ),
                      ),
                    );
                  }
                  return ListView.separated(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                    itemCount: clubs.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 8),
                    itemBuilder: (context, index) {
                      final club = clubs[index];
                      final uid = _uid;
                      final joined = club.isMember(uid);
                      final admin = club.isOwner(uid);
                      final adminName = club.ownerName.trim().isEmpty
                          ? AppTexts.premiumClubAdmin
                          : club.ownerName.trim();
                      return ListTile(
                        tileColor: HomePageTheme.surface,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                        leading: const Icon(Icons.groups_rounded),
                        title: Text(club.name),
                        subtitle: Text(
                          '${AppTexts.premiumClubMembers(club.memberIds.length)} · ${AppTexts.premiumClubAdmin}: $adminName',
                        ),
                        trailing: admin
                            ? Chip(
                                label: Text(AppTexts.premiumClubYouAdmin),
                                visualDensity: VisualDensity.compact,
                                backgroundColor:
                                    AppColors.amber.withValues(alpha: 0.25),
                              )
                            : joined
                                ? Text(AppTexts.premiumClubJoined)
                                : TextButton(
                                    onPressed: () => _join(club.id),
                                    child: Text(AppTexts.premiumClubJoin),
                                  ),
                        onTap: () => _open(club),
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
