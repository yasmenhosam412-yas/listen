import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:liste/core/global/get_user_data_by_uid.dart';
import 'package:liste/core/monetization/premium_access.dart';
import 'package:liste/core/services/notification_service.dart';
import 'package:liste/core/utils/app_colors.dart';
import 'package:liste/core/utils/app_texts.dart';
import 'package:liste/core/utils/toasts.dart';
import 'package:liste/screens/auth/data/models/user_model.dart';
import 'package:liste/screens/listener_flow/challenges/data/challenges_store.dart';
import 'package:liste/screens/listener_flow/clubs/listening_club_models.dart';
import 'package:liste/screens/listener_flow/user_home_tab/presentation/screens/widgets/home_page_theme.dart';
import 'package:uuid/uuid.dart';

Future<void> openClubInviteSheet(
  BuildContext context, {
  ListeningClub? club,
}) async {
  if (!PremiumAccess.guard(context, toast: AppTexts.premiumClubsLocked)) {
    return;
  }
  final uid = FirebaseAuth.instance.currentUser?.uid ?? '';
  if (uid.isEmpty) {
    Toasts.displayToast(AppTexts.pleaseLoginFirst);
    return;
  }
  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: HomePageTheme.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (_) => _ClubInviteSheet(initialClub: club),
  );
}

class _ClubInviteSheet extends StatefulWidget {
  const _ClubInviteSheet({this.initialClub});

  final ListeningClub? initialClub;

  @override
  State<_ClubInviteSheet> createState() => _ClubInviteSheetState();
}

class _ClubInviteSheetState extends State<_ClubInviteSheet> {
  final _name = TextEditingController();
  final _search = TextEditingController();
  final _store = ChallengesStore();
  bool _creating = false;
  ListeningClub? _club;
  List<UserModel> _all = [];
  bool _loadingUsers = false;
  String? _sendingId;

  String get _uid => FirebaseAuth.instance.currentUser?.uid ?? '';

  CollectionReference<Map<String, dynamic>> get _col =>
      FirebaseFirestore.instance.collection('listening_clubs');

  @override
  void initState() {
    super.initState();
    _club = widget.initialClub;
    if (_club != null) _loadUsers();
  }

  @override
  void dispose() {
    _name.dispose();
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

  List<UserModel> get _people {
    final club = _club;
    final members = club == null
        ? const <String>{}
        : {...club.memberIds, club.ownerId};
    final q = _search.text.trim().toLowerCase();
    return _all.where((user) {
      if (members.contains(user.id)) return false;
      if (q.isEmpty) return true;
      return user.username.toLowerCase().contains(q) ||
          user.email.toLowerCase().contains(q);
    }).toList();
  }

  Future<String> _actorName() async {
    var name = (FirebaseAuth.instance.currentUser?.displayName ?? '').trim();
    if (name.isNotEmpty) return name;
    final profile = await GetUserDataByUID(uid: _uid).call();
    name = (profile?.username ?? '').trim();
    if (name.isNotEmpty) return name;
    final email = FirebaseAuth.instance.currentUser?.email ?? '';
    if (email.contains('@')) return email.split('@').first;
    return 'User';
  }

  Future<void> _createClub() async {
    final name = _name.text.trim();
    if (name.isEmpty || _uid.isEmpty || _creating) return;
    setState(() => _creating = true);
    try {
      final ownerName = await _actorName();
      final id = const Uuid().v4();
      await _col.doc(id).set({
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
      if (!mounted) return;
      setState(() {
        _club = ListeningClub(
          id: id,
          name: name,
          ownerId: _uid,
          ownerName: ownerName,
          memberIds: [_uid],
        );
      });
      await _loadUsers();
    } catch (e) {
      Toasts.displayToast(e.toString());
    } finally {
      if (mounted) setState(() => _creating = false);
    }
  }

  Future<void> _invite(UserModel user) async {
    final club = _club;
    if (club == null || _sendingId != null) return;
    setState(() => _sendingId = user.id);
    try {
      await NotificationService().notifyClubInvite(
        clubId: club.id,
        clubName: club.name,
        recipientId: user.id,
        actorName: await _actorName(),
      );
      Toasts.displayToast(AppTexts.clubInviteSent(user.username));
    } catch (e) {
      Toasts.displayToast(e.toString());
    } finally {
      if (mounted) setState(() => _sendingId = null);
    }
  }

  @override
  Widget build(BuildContext context) {
    final bottom = MediaQuery.viewInsetsOf(context).bottom;
    return Padding(
      padding: EdgeInsets.fromLTRB(16, 12, 16, 16 + bottom),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Center(
            child: Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: HomePageTheme.hairline,
                borderRadius: BorderRadius.circular(99),
              ),
            ),
          ),
          const SizedBox(height: 16),
          if (_club != null) ...[
            Row(
              children: [
                if (widget.initialClub == null)
                  IconButton(
                    onPressed: () => setState(() => _club = null),
                    icon: const Icon(Icons.arrow_back_rounded),
                  )
                else
                  const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    AppTexts.clubInvitePickPeople,
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                      color: HomePageTheme.inkPrimary,
                    ),
                  ),
                ),
              ],
            ),
            Text(
              _club!.name,
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: HomePageTheme.inkMuted,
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
              ),
            ),
            const SizedBox(height: 12),
            SizedBox(
              height: 320,
              child: _loadingUsers
                  ? const Center(child: CircularProgressIndicator())
                  : _people.isEmpty
                      ? Center(
                          child: Text(
                            AppTexts.challengeNoUsers,
                            textAlign: TextAlign.center,
                            style: TextStyle(color: HomePageTheme.inkMuted),
                          ),
                        )
                      : ListView.separated(
                          itemCount: _people.length,
                          separatorBuilder: (_, __) =>
                              const SizedBox(height: 6),
                          itemBuilder: (context, index) {
                            final user = _people[index];
                            final sending = _sendingId == user.id;
                            return ListTile(
                              tileColor: HomePageTheme.canvas,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(16),
                              ),
                              leading: CircleAvatar(
                                backgroundColor:
                                    AppColors.primary2.withValues(alpha: 0.15),
                                backgroundImage: user.image.trim().isNotEmpty
                                    ? NetworkImage(user.image)
                                    : null,
                                child: user.image.trim().isEmpty
                                    ? Text(
                                        user.username.isEmpty
                                            ? '?'
                                            : user.username
                                                .characters
                                                .first
                                                .toUpperCase(),
                                      )
                                    : null,
                              ),
                              title: Text(user.username),
                              trailing: sending
                                  ? const SizedBox(
                                      width: 22,
                                      height: 22,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2.2,
                                      ),
                                    )
                                  : const Icon(Icons.notifications_active_rounded),
                              onTap: sending ? null : () => _invite(user),
                            );
                          },
                        ),
            ),
          ] else ...[
            Text(
              AppTexts.clubInvite,
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w800,
                color: HomePageTheme.inkPrimary,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              AppTexts.clubInviteTile,
              style: TextStyle(
                fontSize: 13,
                color: HomePageTheme.inkMuted,
              ),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _name,
                    decoration: InputDecoration(
                      hintText: AppTexts.premiumClubNameHint,
                    ),
                    onSubmitted: (_) => _createClub(),
                  ),
                ),
                const SizedBox(width: 8),
                FilledButton(
                  onPressed: _creating ? null : _createClub,
                  child: Text(
                    _creating
                        ? AppTexts.pleaseWait
                        : AppTexts.premiumClubCreate,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            SizedBox(
              height: 280,
              child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                stream: _col.snapshots(),
                builder: (context, snap) {
                  if (snap.hasError) {
                    return Center(
                      child: Text(
                        snap.error.toString(),
                        textAlign: TextAlign.center,
                      ),
                    );
                  }
                  if (snap.connectionState == ConnectionState.waiting &&
                      !snap.hasData) {
                    return const Center(child: CircularProgressIndicator());
                  }
                  final uid = _uid;
                  final clubs = (snap.data?.docs ?? const [])
                      .map((doc) => ListeningClub.fromDoc(doc.id, doc.data()))
                      .where(
                        (club) => club.isMember(uid) || club.isOwner(uid),
                      )
                      .toList()
                    ..sort((a, b) {
                      final aMs = a.createdAt?.millisecondsSinceEpoch ?? 0;
                      final bMs = b.createdAt?.millisecondsSinceEpoch ?? 0;
                      return bMs.compareTo(aMs);
                    });
                  if (clubs.isEmpty) {
                    return Center(
                      child: Text(
                        AppTexts.clubInviteEmpty,
                        textAlign: TextAlign.center,
                        style: TextStyle(color: HomePageTheme.inkMuted),
                      ),
                    );
                  }
                  return ListView.separated(
                    itemCount: clubs.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 8),
                    itemBuilder: (context, index) {
                      final club = clubs[index];
                      return ListTile(
                        tileColor: HomePageTheme.canvas,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                        leading: const Icon(Icons.groups_rounded),
                        title: Text(club.name),
                        subtitle: Text(
                          AppTexts.premiumClubMembers(club.memberIds.length),
                        ),
                        trailing: const Icon(Icons.chevron_right_rounded),
                        onTap: () {
                          setState(() => _club = club);
                          _loadUsers();
                        },
                      );
                    },
                  );
                },
              ),
            ),
          ],
        ],
      ),
    );
  }
}
