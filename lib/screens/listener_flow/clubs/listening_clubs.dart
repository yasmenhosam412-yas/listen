import 'dart:async';
import 'dart:io';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:liste/core/helpers/save_image_cloudinary.dart';
import 'package:liste/core/global/get_user_data_by_uid.dart';
import 'package:liste/core/monetization/premium_access.dart';
import 'package:liste/core/utils/app_colors.dart';
import 'package:liste/core/utils/app_texts.dart';
import 'package:liste/core/utils/toasts.dart';
import 'package:liste/screens/listener_flow/clubs/club_activity.dart';
import 'package:liste/screens/listener_flow/clubs/club_listen_reminders.dart';
import 'package:liste/screens/listener_flow/clubs/club_style.dart';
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
  File? _image;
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

  Future<void> _pickImage() async {
    final picked = await ImagePicker().pickImage(
      source: ImageSource.gallery,
      imageQuality: 85,
      maxWidth: 1600,
    );
    if (picked == null || !mounted) return;
    setState(() => _image = File(picked.path));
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
      var imageUrl = '';
      final image = _image;
      if (image != null) {
        imageUrl = await CloudinaryService.uploadImage(image.path);
      }
      await _col.doc(const Uuid().v4()).set({
        'name': name,
        'ownerId': _uid,
        'ownerName': ownerName,
        if (imageUrl.isNotEmpty) 'imageUrl': imageUrl,
        'memberIds': [_uid],
        'weeklyGoal': 3,
        'listenTimes': const [],
        'suggestions': const [],
        'createdAt': FieldValue.serverTimestamp(),
      });
      _name.clear();
      if (mounted) setState(() => _image = null);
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
      unawaited(ClubActivity.recordVisit(clubId));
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
        body: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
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
            final uid = _uid;
            final mine =
                clubs.where((club) => club.isMember(uid)).toList();
            final discover =
                clubs.where((club) => !club.isMember(uid)).toList();
            return ListView(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
              children: [
                _CreateClubCard(
                  controller: _name,
                  image: _image,
                  creating: _creating,
                  onPickImage: _creating ? null : _pickImage,
                  onClearImage: _creating
                      ? null
                      : () => setState(() => _image = null),
                  onCreate: _create,
                ),
                if (clubs.isEmpty) ...[
                  const SizedBox(height: 28),
                  Text(
                    AppTexts.premiumClubsEmpty,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 14,
                      height: 1.4,
                      color: HomePageTheme.inkMuted,
                    ),
                  ),
                ],
                if (mine.isNotEmpty) ...[
                  const SizedBox(height: 18),
                  _SectionLabel(AppTexts.clubSectionYours),
                  const SizedBox(height: 10),
                  for (final club in mine) ...[
                    _ClubCard(
                      club: club,
                      isAdmin: club.isOwner(uid),
                      isJoined: true,
                      onOpen: () => _open(club),
                      onJoin: () => _join(club.id),
                    ),
                    const SizedBox(height: 10),
                  ],
                ],
                if (discover.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  _SectionLabel(AppTexts.clubSectionDiscover),
                  const SizedBox(height: 10),
                  for (final club in discover) ...[
                    _ClubCard(
                      club: club,
                      isAdmin: false,
                      isJoined: false,
                      onOpen: () => _open(club),
                      onJoin: () => _join(club.id),
                    ),
                    const SizedBox(height: 10),
                  ],
                ],
              ],
            );
          },
        ),
      ),
    );
  }
}

class _SectionLabel extends StatelessWidget {
  const _SectionLabel(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: TextStyle(
        fontSize: 16,
        fontWeight: FontWeight.w800,
        letterSpacing: -0.2,
        color: HomePageTheme.inkPrimary,
      ),
    );
  }
}

class _CreateClubCard extends StatelessWidget {
  const _CreateClubCard({
    required this.controller,
    required this.image,
    required this.creating,
    required this.onPickImage,
    required this.onClearImage,
    required this.onCreate,
  });

  final TextEditingController controller;
  final File? image;
  final bool creating;
  final VoidCallback? onPickImage;
  final VoidCallback? onClearImage;
  final VoidCallback onCreate;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: HomePageTheme.surface,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: HomePageTheme.hairline),
        boxShadow: HomePageTheme.cardShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            AppTexts.premiumClubsTile,
            style: TextStyle(
              fontWeight: FontWeight.w800,
              fontSize: 16,
              color: HomePageTheme.inkPrimary,
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              _PhotoPicker(
                image: image,
                onPick: onPickImage,
                onClear: onClearImage,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: TextField(
                  controller: controller,
                  textInputAction: TextInputAction.done,
                  onSubmitted: (_) => onCreate(),
                  decoration: InputDecoration(
                    isDense: true,
                    hintText: AppTexts.premiumClubNameHint,
                    filled: true,
                    fillColor: HomePageTheme.canvas,
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 14,
                    ),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: BorderSide(color: HomePageTheme.hairline),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: BorderSide(color: HomePageTheme.hairline),
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            height: 46,
            child: FilledButton(
              onPressed: creating ? null : onCreate,
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.primary,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              child: Text(
                creating ? AppTexts.pleaseWait : AppTexts.premiumClubCreate,
                style: const TextStyle(fontWeight: FontWeight.w800),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _PhotoPicker extends StatelessWidget {
  const _PhotoPicker({
    required this.image,
    required this.onPick,
    required this.onClear,
  });

  final File? image;
  final VoidCallback? onPick;
  final VoidCallback? onClear;

  @override
  Widget build(BuildContext context) {
    final file = image;
    return SizedBox(
      width: 72,
      height: 72,
      child: Stack(
        children: [
          Material(
            color: HomePageTheme.canvas,
            borderRadius: BorderRadius.circular(18),
            child: InkWell(
              onTap: onPick,
              borderRadius: BorderRadius.circular(18),
              child: Ink(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: HomePageTheme.hairline),
                ),
                child: file == null
                    ? Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.add_photo_alternate_outlined,
                            color: AppColors.primary,
                          ),
                          const SizedBox(height: 2),
                          Text(
                            AppTexts.clubPhoto,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 9,
                              fontWeight: FontWeight.w700,
                              color: HomePageTheme.inkMuted,
                            ),
                          ),
                        ],
                      )
                    : ClipRRect(
                        borderRadius: BorderRadius.circular(17),
                        child: Image.file(
                          file,
                          width: 72,
                          height: 72,
                          fit: BoxFit.cover,
                        ),
                      ),
              ),
            ),
          ),
          if (file != null && onClear != null)
            PositionedDirectional(
              top: 2,
              end: 2,
              child: Material(
                color: Colors.black.withValues(alpha: 0.55),
                shape: const CircleBorder(),
                child: InkWell(
                  customBorder: const CircleBorder(),
                  onTap: onClear,
                  child: const SizedBox(
                    width: 22,
                    height: 22,
                    child: Icon(Icons.close, size: 14, color: Colors.white),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _ClubCard extends StatelessWidget {
  const _ClubCard({
    required this.club,
    required this.isAdmin,
    required this.isJoined,
    required this.onOpen,
    required this.onJoin,
  });

  final ListeningClub club;
  final bool isAdmin;
  final bool isJoined;
  final VoidCallback onOpen;
  final VoidCallback onJoin;

  @override
  Widget build(BuildContext context) {
    final accent = clubAccent(club.name);
    final adminName = club.ownerName.trim().isEmpty
        ? AppTexts.premiumClubAdmin
        : club.ownerName.trim();
    final next = nextClubListen(club.listenTimes, DateTime.now());
    return Material(
      color: HomePageTheme.surface,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        onTap: onOpen,
        borderRadius: BorderRadius.circular(18),
        child: Ink(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: HomePageTheme.hairline),
          ),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Row(
              children: [
                ClubMark(
                  name: club.name,
                  imageUrl: club.imageUrl,
                  size: 58,
                  radius: 16,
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
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                          color: HomePageTheme.inkPrimary,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '$adminName · ${AppTexts.premiumClubMembers(club.memberIds.length)}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 12,
                          color: HomePageTheme.inkMuted,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        next == null
                            ? AppTexts.clubWeeklyGoal(club.weeklyGoal)
                            : '${AppTexts.premiumClubListenTimes} · ${TimeOfDay(hour: next.hour, minute: next.minute).format(context)}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: accent,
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
                      fontWeight: FontWeight.w800,
                      color: accent,
                    ),
                  )
                else if (isJoined)
                  Icon(Icons.chevron_right_rounded, color: HomePageTheme.inkMuted)
                else
                  FilledButton(
                    onPressed: onJoin,
                    style: FilledButton.styleFrom(
                      backgroundColor: accent,
                      foregroundColor: Colors.white,
                      visualDensity: VisualDensity.compact,
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                    ),
                    child: Text(AppTexts.premiumClubJoin),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
