import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:liste/core/global/get_user_data_by_uid.dart';
import 'package:liste/core/services/notification_service.dart';
import 'package:liste/core/utils/app_colors.dart';
import 'package:liste/core/utils/app_texts.dart';
import 'package:liste/core/utils/toasts.dart';
import 'package:liste/screens/listener_flow/clubs/listening_club_models.dart';
import 'package:liste/screens/listener_flow/user_home_tab/data/models/popular_content_model.dart';
import 'package:liste/screens/listener_flow/user_home_tab/presentation/screens/widgets/home_page_theme.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:uuid/uuid.dart';

const _promptDedupePrefix = 'club_discussion_prompt_v1_';

Future<bool> maybePromptClubDiscussion(
  BuildContext context, {
  required EpisodeModel episode,
  int delayMs = 1400,
}) async {
  if (episode.uuid.trim().isEmpty) return false;
  final uid = FirebaseAuth.instance.currentUser?.uid ?? '';
  if (uid.isEmpty) return false;

  final day = DateTime.now().toUtc();
  final dayKey =
      '${day.year.toString().padLeft(4, '0')}-${day.month.toString().padLeft(2, '0')}-${day.day.toString().padLeft(2, '0')}';
  final dedupeKey = '$_promptDedupePrefix${episode.uuid}_$dayKey';
  final prefs = await SharedPreferences.getInstance();
  if (prefs.getBool(dedupeKey) == true) return false;

  List<ListeningClub> clubs;
  try {
    final snap = await FirebaseFirestore.instance
        .collection('listening_clubs')
        .where('memberIds', arrayContains: uid)
        .get();
    clubs = snap.docs
        .map((d) => ListeningClub.fromDoc(d.id, d.data()))
        .toList();
  } catch (_) {
    return false;
  }
  if (clubs.isEmpty) return false;

  await prefs.setBool(dedupeKey, true);
  await Future<void>.delayed(Duration(milliseconds: delayMs));
  if (!context.mounted) return false;

  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: HomePageTheme.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
    ),
    builder: (_) => _ClubDiscussionSheet(
      episode: episode,
      clubs: clubs,
    ),
  );
  return true;
}

class _ClubDiscussionSheet extends StatefulWidget {
  const _ClubDiscussionSheet({
    required this.episode,
    required this.clubs,
  });

  final EpisodeModel episode;
  final List<ListeningClub> clubs;

  @override
  State<_ClubDiscussionSheet> createState() => _ClubDiscussionSheetState();
}

class _ClubDiscussionSheetState extends State<_ClubDiscussionSheet> {
  late final TextEditingController _question;
  late String _clubId;
  bool _sending = false;

  @override
  void initState() {
    super.initState();
    _clubId = widget.clubs.first.id;
    final title = widget.episode.title
        .replaceAll(RegExp(r'<[^>]*>|&[^;]+;'), ' ')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
    _question = TextEditingController(
      text: AppTexts.clubDiscussionDefaultQuestion(title),
    );
  }

  @override
  void dispose() {
    _question.dispose();
    super.dispose();
  }

  Future<String> _authorName(String uid) async {
    var name = (FirebaseAuth.instance.currentUser?.displayName ?? '').trim();
    if (name.isNotEmpty) return name;
    final profile = await GetUserDataByUID(uid: uid).call();
    name = (profile?.username ?? '').trim();
    if (name.isNotEmpty) return name;
    return 'User';
  }

  Future<void> _send() async {
    final question = _question.text.trim();
    if (question.isEmpty || _sending) return;
    final uid = FirebaseAuth.instance.currentUser?.uid ?? '';
    if (uid.isEmpty) {
      Toasts.displayToast(AppTexts.pleaseLoginFirst);
      return;
    }
    final club = widget.clubs.where((c) => c.id == _clubId).firstOrNull ??
        (widget.clubs.isEmpty ? null : widget.clubs.first);
    if (club == null) return;

    setState(() => _sending = true);
    try {
      final authorName = await _authorName(uid);
      final discussion = ClubDiscussion(
        id: const Uuid().v4(),
        episodeUuid: widget.episode.uuid,
        episodeTitle: widget.episode.title
            .replaceAll(RegExp(r'<[^>]*>|&[^;]+;'), ' ')
            .replaceAll(RegExp(r'\s+'), ' ')
            .trim(),
        question: question,
        authorId: uid,
        authorName: authorName,
        mediaUrl: widget.episode.mediaUrl,
        imageUrl: widget.episode.imageUrl,
        createdAt: DateTime.now(),
      );

      await FirebaseFirestore.instance
          .collection('listening_clubs')
          .doc(club.id)
          .update({
        'discussions': FieldValue.arrayUnion([discussion.toMap()]),
      });

      await NotificationService().notifyClubDiscussion(
        clubId: club.id,
        clubName: club.name,
        discussionId: discussion.id,
        question: question,
        episodeTitle: discussion.episodeTitle,
        episodeUuid: discussion.episodeUuid,
        memberIds: [...club.memberIds, club.ownerId],
        authorName: authorName,
      );

      if (!mounted) return;
      Toasts.displayToast(AppTexts.clubDiscussionSent);
      Navigator.pop(context);
    } catch (e) {
      Toasts.displayToast(e.toString());
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final bottom = MediaQuery.viewInsetsOf(context).bottom;
    final title = widget.episode.title
        .replaceAll(RegExp(r'<[^>]*>|&[^;]+;'), ' ')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
    return Padding(
      padding: EdgeInsets.fromLTRB(16, 10, 16, 16 + bottom),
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
          Text(
            AppTexts.clubDiscussionTitle,
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w800,
              color: HomePageTheme.inkPrimary,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            title,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 12,
              color: HomePageTheme.inkMuted,
            ),
          ),
          if (widget.clubs.length > 1) ...[
            const SizedBox(height: 10),
            DropdownButtonFormField<String>(
              initialValue: _clubId,
              decoration: InputDecoration(
                isDense: true,
                labelText: AppTexts.premiumClubs,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
              items: [
                for (final club in widget.clubs)
                  DropdownMenuItem(
                    value: club.id,
                    child: Text(club.name, overflow: TextOverflow.ellipsis),
                  ),
              ],
              onChanged: (value) {
                if (value == null) return;
                setState(() => _clubId = value);
              },
            ),
          ],
          const SizedBox(height: 10),
          TextField(
            controller: _question,
            maxLines: 3,
            minLines: 2,
            decoration: InputDecoration(
              hintText: AppTexts.clubDiscussionHint,
              filled: true,
              fillColor: HomePageTheme.canvas,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide(color: HomePageTheme.hairline),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide(color: HomePageTheme.hairline),
              ),
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              TextButton(
                onPressed: _sending ? null : () => Navigator.pop(context),
                child: Text(AppTexts.cancel),
              ),
              const Spacer(),
              FilledButton(
                onPressed: _sending ? null : _send,
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.primary,
                ),
                child: Text(
                  _sending ? AppTexts.pleaseWait : AppTexts.clubDiscussionSend,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
