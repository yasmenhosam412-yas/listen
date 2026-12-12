import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:liste/core/utils/app_colors.dart';
import 'package:liste/core/utils/app_texts.dart';
import 'package:liste/core/utils/toasts.dart';
import 'package:liste/screens/listener_flow/clubs/club_style.dart';
import 'package:liste/screens/listener_flow/clubs/listening_club_models.dart';
import 'package:liste/screens/listener_flow/user_home_tab/data/models/popular_content_model.dart';
import 'package:liste/screens/listener_flow/user_home_tab/presentation/screens/widgets/home_page_theme.dart';
import 'package:uuid/uuid.dart';

Future<void> showSendEpisodeToClubSheet(
  BuildContext context, {
  required EpisodeModel episode,
}) async {
  final uid = FirebaseAuth.instance.currentUser?.uid ?? '';
  if (uid.isEmpty) {
    Toasts.displayToast(AppTexts.pleaseLoginFirst);
    return;
  }
  if (!episode.hasPlayableMedia) {
    Toasts.displayToast(AppTexts.premiumClubNoEpisodes);
    return;
  }

  List<ListeningClub> clubs;
  try {
    final snap = await FirebaseFirestore.instance
        .collection('listening_clubs')
        .where('memberIds', arrayContains: uid)
        .get();
    clubs = snap.docs
        .map((doc) => ListeningClub.fromDoc(doc.id, doc.data()))
        .toList()
      ..sort((a, b) => a.name.compareTo(b.name));
  } catch (e) {
    Toasts.displayToast(e.toString());
    return;
  }
  if (!context.mounted) return;

  await showModalBottomSheet<void>(
    context: context,
    backgroundColor: HomePageTheme.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (sheetContext) {
      return SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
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
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Text(
                AppTexts.clubSendEpisode,
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                  color: HomePageTheme.inkPrimary,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                episode.title,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 13,
                  height: 1.35,
                  color: HomePageTheme.inkMuted,
                ),
              ),
              const SizedBox(height: 12),
              if (clubs.isEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  child: Text(
                    AppTexts.clubSendNone,
                    style: TextStyle(
                      fontSize: 14,
                      height: 1.4,
                      color: HomePageTheme.inkPrimary,
                    ),
                  ),
                )
              else
                ConstrainedBox(
                  constraints: BoxConstraints(
                    maxHeight: MediaQuery.sizeOf(sheetContext).height * 0.45,
                  ),
                  child: ListView.separated(
                    shrinkWrap: true,
                    itemCount: clubs.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 8),
                    itemBuilder: (context, index) {
                      final club = clubs[index];
                      final accent = clubAccent(club.name);
                      return Material(
                        color: HomePageTheme.canvas,
                        borderRadius: BorderRadius.circular(14),
                        child: ListTile(
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                          leading: CircleAvatar(
                            backgroundColor: accent.withValues(alpha: 0.16),
                            child: Text(
                              clubMonogram(club.name),
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w800,
                                color: accent,
                              ),
                            ),
                          ),
                          title: Text(
                            club.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontWeight: FontWeight.w700),
                          ),
                          subtitle: Text(
                            AppTexts.premiumClubMembers(club.memberIds.length),
                          ),
                          trailing: Icon(
                            Icons.add_rounded,
                            color: AppColors.primary,
                          ),
                          onTap: () async {
                            Navigator.of(sheetContext).pop();
                            await _addToClub(club, episode);
                          },
                        ),
                      );
                    },
                  ),
                ),
            ],
          ),
        ),
      );
    },
  );
}

Future<void> _addToClub(ListeningClub club, EpisodeModel episode) async {
  if (club.suggestions.any((item) => item.uuid == episode.uuid)) {
    Toasts.displayToast(AppTexts.clubSendAlready);
    return;
  }
  try {
    final next = [
      ...club.suggestions,
      ClubSuggestion.fromEpisode(episode, id: const Uuid().v4()),
    ];
    await FirebaseFirestore.instance
        .collection('listening_clubs')
        .doc(club.id)
        .update({
      'suggestions': next.map((item) => item.toMap()).toList(),
    });
    Toasts.displayToast(AppTexts.clubSendAdded(club.name));
  } catch (e) {
    Toasts.displayToast(e.toString());
  }
}
