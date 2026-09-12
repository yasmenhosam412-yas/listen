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
  bool _invitingAll = false;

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
    if (club == null || _sendingId != null || _invitingAll) return;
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

  Future<void> _inviteAll() async {
    final club = _club;
    final people = _people;
    if (club == null || people.isEmpty || _invitingAll || _sendingId != null) {
      return;
    }
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(AppTexts.clubInviteAll),
        content: Text(AppTexts.clubInviteAllConfirm(people.length)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(AppTexts.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(AppTexts.clubInviteAll),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    setState(() => _invitingAll = true);
    try {
      final count = await NotificationService().notifyClubInviteMany(
        clubId: club.id,
        clubName: club.name,
        recipientIds: people.map((u) => u.id).toList(),
        actorName: await _actorName(),
      );
      if (!mounted) return;
      Toasts.displayToast(AppTexts.clubInviteAllSent(count));
    } catch (e) {
      Toasts.displayToast(e.toString());
    } finally {
      if (mounted) setState(() => _invitingAll = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final bottom = MediaQuery.viewInsetsOf(context).bottom;
    return Padding(
      padding: EdgeInsets.fromLTRB(16, 10, 16, 12 + bottom),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Center(
            child: Container(
              width: 36,
              height: 3,
              decoration: BoxDecoration(
                color: HomePageTheme.hairline,
                borderRadius: BorderRadius.circular(99),
              ),
            ),
          ),
          const SizedBox(height: 12),
          if (_club != null) ...[
            Row(
              children: [
                if (widget.initialClub == null)
                  IconButton(
                    onPressed: () => setState(() => _club = null),
                    visualDensity: VisualDensity.compact,
                    icon: const Icon(Icons.arrow_back_rounded, size: 20),
                  )
                else
                  const SizedBox(width: 4),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        AppTexts.clubInvitePickPeople,
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                          color: HomePageTheme.inkPrimary,
                        ),
                      ),
                      Text(
                        _club!.name,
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
              ],
            ),
            const SizedBox(height: 10),
            SizedBox(
              height: 40,
              child: TextField(
                controller: _search,
                onChanged: (_) => setState(() {}),
                textInputAction: TextInputAction.search,
                style: const TextStyle(fontSize: 14),
                decoration: InputDecoration(
                  isDense: true,
                  hintText: AppTexts.challengeSearchUsers,
                  prefixIcon: const Icon(Icons.search_rounded, size: 20),
                  filled: true,
                  fillColor: HomePageTheme.canvas,
                  contentPadding: const EdgeInsets.symmetric(vertical: 8),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                    borderSide: BorderSide(color: HomePageTheme.hairline),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                    borderSide: BorderSide(color: HomePageTheme.hairline),
                  ),
                ),
              ),
            ),
            Align(
              alignment: AlignmentDirectional.centerEnd,
              child: TextButton(
                onPressed: (_loadingUsers ||
                        _invitingAll ||
                        _sendingId != null ||
                        _people.isEmpty)
                    ? null
                    : _inviteAll,
                style: TextButton.styleFrom(
                  foregroundColor: AppColors.primary,
                  minimumSize: const Size(40, 36),
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                ),
                child: _invitingAll
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : Text(
                        '${AppTexts.clubInviteAll} (${_people.length})',
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
              ),
            ),
            SizedBox(
              height: 300,
              child: _loadingUsers
                  ? const Center(child: CircularProgressIndicator())
                  : _people.isEmpty
                      ? Center(
                          child: Text(
                            AppTexts.challengeNoUsers,
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 13,
                              color: HomePageTheme.inkMuted,
                            ),
                          ),
                        )
                      : ListView.separated(
                          itemCount: _people.length,
                          separatorBuilder: (_, __) => Divider(
                            height: 1,
                            indent: 48,
                            color: HomePageTheme.hairline,
                          ),
                          itemBuilder: (context, index) {
                            final user = _people[index];
                            final sending =
                                _sendingId == user.id || _invitingAll;
                            final initial = user.username.isEmpty
                                ? '?'
                                : user.username[0].toUpperCase();
                            return InkWell(
                              onTap: sending ? null : () => _invite(user),
                              child: Padding(
                                padding:
                                    const EdgeInsets.symmetric(vertical: 8),
                                child: Row(
                                  children: [
                                    CircleAvatar(
                                      radius: 16,
                                      backgroundColor: AppColors.primary2
                                          .withValues(alpha: 0.15),
                                      backgroundImage:
                                          user.image.trim().isNotEmpty
                                              ? NetworkImage(user.image)
                                              : null,
                                      child: user.image.trim().isEmpty
                                          ? Text(
                                              initial,
                                              style: const TextStyle(
                                                fontSize: 12,
                                                fontWeight: FontWeight.w700,
                                              ),
                                            )
                                          : null,
                                    ),
                                    const SizedBox(width: 10),
                                    Expanded(
                                      child: Text(
                                        user.username,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          fontSize: 14,
                                          fontWeight: FontWeight.w600,
                                          color: HomePageTheme.inkPrimary,
                                        ),
                                      ),
                                    ),
                                    if (sending)
                                      const SizedBox(
                                        width: 18,
                                        height: 18,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2,
                                        ),
                                      )
                                    else
                                      Text(
                                        AppTexts.clubInvite,
                                        style: TextStyle(
                                          fontSize: 12,
                                          fontWeight: FontWeight.w700,
                                          color: AppColors.primary,
                                        ),
                                      ),
                                  ],
                                ),
                              ),
                            );
                          },
                        ),
            ),
          ] else ...[
            Text(
              AppTexts.clubInvite,
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w800,
                color: HomePageTheme.inkPrimary,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              AppTexts.clubInviteTile,
              style: TextStyle(
                fontSize: 12,
                color: HomePageTheme.inkMuted,
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: SizedBox(
                    height: 40,
                    child: TextField(
                      controller: _name,
                      style: const TextStyle(fontSize: 14),
                      decoration: InputDecoration(
                        isDense: true,
                        hintText: AppTexts.premiumClubNameHint,
                        filled: true,
                        fillColor: HomePageTheme.canvas,
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 10,
                        ),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(10),
                          borderSide:
                              BorderSide(color: HomePageTheme.hairline),
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(10),
                          borderSide:
                              BorderSide(color: HomePageTheme.hairline),
                        ),
                      ),
                      onSubmitted: (_) => _createClub(),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                TextButton(
                  onPressed: _creating ? null : _createClub,
                  style: TextButton.styleFrom(
                    foregroundColor: AppColors.primary,
                    minimumSize: const Size(44, 40),
                  ),
                  child: Text(
                    _creating
                        ? AppTexts.pleaseWait
                        : AppTexts.premiumClubCreate,
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            SizedBox(
              height: 260,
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
                        style: TextStyle(
                          fontSize: 13,
                          color: HomePageTheme.inkMuted,
                        ),
                      ),
                    );
                  }
                  return ListView.separated(
                    itemCount: clubs.length,
                    separatorBuilder: (_, __) => Divider(
                      height: 1,
                      indent: 44,
                      color: HomePageTheme.hairline,
                    ),
                    itemBuilder: (context, index) {
                      final club = clubs[index];
                      return InkWell(
                        onTap: () {
                          setState(() => _club = club);
                          _loadUsers();
                        },
                        child: Padding(
                          padding: const EdgeInsets.symmetric(vertical: 10),
                          child: Row(
                            children: [
                              Icon(
                                Icons.groups_rounded,
                                size: 20,
                                color: HomePageTheme.inkMuted,
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      club.name,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        fontSize: 14,
                                        fontWeight: FontWeight.w700,
                                        color: HomePageTheme.inkPrimary,
                                      ),
                                    ),
                                    Text(
                                      AppTexts.premiumClubMembers(
                                        club.memberIds.length,
                                      ),
                                      style: TextStyle(
                                        fontSize: 12,
                                        color: HomePageTheme.inkMuted,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              Icon(
                                Icons.chevron_right_rounded,
                                color: HomePageTheme.inkMuted,
                              ),
                            ],
                          ),
                        ),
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
