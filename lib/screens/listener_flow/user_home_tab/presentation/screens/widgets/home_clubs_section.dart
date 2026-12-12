import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:liste/core/utils/app_colors.dart';
import 'package:liste/core/utils/app_texts.dart';
import 'package:liste/screens/listener_flow/clubs/club_style.dart';
import 'package:liste/screens/listener_flow/clubs/listening_club_detail.dart';
import 'package:liste/screens/listener_flow/clubs/listening_club_models.dart';
import 'package:liste/screens/listener_flow/clubs/listening_clubs.dart';
import 'package:liste/screens/listener_flow/user_home_tab/data/models/popular_content_model.dart';
import 'package:liste/screens/listener_flow/user_home_tab/presentation/screens/widgets/home_page_theme.dart';
import 'package:liste/screens/listener_flow/user_home_tab/presentation/screens/widgets/home_section_header.dart';

class HomeClubsSection extends StatelessWidget {
  const HomeClubsSection({
    super.key,
    required this.onPlay,
  });

  final void Function(
    EpisodeModel episode,
    Duration progress,
    List<EpisodeModel> episodes,
  ) onPlay;

  @override
  Widget build(BuildContext context) {
    final uid = FirebaseAuth.instance.currentUser?.uid ?? '';
    if (uid.isEmpty) return const SizedBox.shrink();

    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: FirebaseFirestore.instance.collection('listening_clubs').snapshots(),
      builder: (context, snap) {
        if (snap.hasError || !snap.hasData) return const SizedBox.shrink();
        final clubs = (snap.data?.docs ?? const [])
            .map((doc) => ListeningClub.fromDoc(doc.id, doc.data()))
            .toList();
        final mine = clubs.where((c) => c.isMember(uid)).toList()
          ..sort((a, b) => b.memberIds.length.compareTo(a.memberIds.length));
        final discover = clubs.where((c) => !c.isMember(uid)).take(6).toList();
        final shown = mine.isNotEmpty ? mine.take(8).toList() : discover;

        return Padding(
          padding: const EdgeInsetsDirectional.fromSTEB(16, 18, 0, 4),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsetsDirectional.only(end: 16),
                child: HomeSectionHeader(
                  title: mine.isNotEmpty
                      ? AppTexts.clubSectionYours
                      : AppTexts.premiumClubs,
                  onSeeAll: () => openListeningClubs(context, onPlay: onPlay),
                ),
              ),
              const SizedBox(height: 12),
              if (shown.isEmpty)
                Padding(
                  padding: const EdgeInsetsDirectional.only(end: 16),
                  child: _EmptyClubCard(
                    onTap: () => openListeningClubs(context, onPlay: onPlay),
                  ),
                )
              else
                SizedBox(
                  height: 168,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsetsDirectional.only(end: 16),
                    itemCount: shown.length,
                    separatorBuilder: (_, __) => const SizedBox(width: 10),
                    itemBuilder: (context, index) {
                      final club = shown[index];
                      return _HomeClubCard(
                        club: club,
                        joined: club.isMember(uid),
                        onTap: () {
                          Navigator.of(context).push(
                            MaterialPageRoute<void>(
                              builder: (_) => ListeningClubDetailPage(
                                clubId: club.id,
                                onPlay: onPlay,
                              ),
                            ),
                          );
                        },
                      );
                    },
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}

class _EmptyClubCard extends StatelessWidget {
  const _EmptyClubCard({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: HomePageTheme.surface,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Ink(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: HomePageTheme.hairline),
          ),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: AppColors.primary.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Icon(
                    Icons.groups_rounded,
                    color: AppColors.primary,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    AppTexts.clubHomeEmpty,
                    style: TextStyle(
                      fontSize: 14,
                      height: 1.35,
                      fontWeight: FontWeight.w700,
                      color: HomePageTheme.inkPrimary,
                    ),
                  ),
                ),
                Icon(Icons.chevron_right_rounded, color: HomePageTheme.inkMuted),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _HomeClubCard extends StatelessWidget {
  const _HomeClubCard({
    required this.club,
    required this.joined,
    required this.onTap,
  });

  final ListeningClub club;
  final bool joined;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final next = nextClubListen(club.listenTimes, DateTime.now());
    return SizedBox(
      width: 196,
      child: Material(
        color: HomePageTheme.surface,
        borderRadius: BorderRadius.circular(20),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(20),
          child: Ink(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: HomePageTheme.hairline),
              boxShadow: HomePageTheme.cardShadow,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(
                  height: 96,
                  width: double.infinity,
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      ClipRRect(
                        borderRadius: const BorderRadius.vertical(
                          top: Radius.circular(19),
                        ),
                        child: clubPhoto(
                          name: club.name,
                          imageUrl: club.imageUrl,
                          monogramSize: 28,
                        ),
                      ),
                      if (joined)
                        PositionedDirectional(
                          top: 8,
                          end: 8,
                          child: Container(
                            padding: const EdgeInsets.all(2),
                            decoration: BoxDecoration(
                              color: Colors.black.withValues(alpha: 0.4),
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(
                              Icons.check_circle_rounded,
                              size: 16,
                              color: Colors.white,
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        club.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                          color: HomePageTheme.inkPrimary,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        next == null
                            ? AppTexts.premiumClubMembers(club.memberIds.length)
                            : '${AppTexts.premiumClubListenTimes} · ${_shortWhen(context, next)}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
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
          ),
        ),
      ),
    );
  }
}

String _shortWhen(BuildContext context, DateTime when) {
  final local = MaterialLocalizations.of(context);
  final time = local.formatTimeOfDay(TimeOfDay.fromDateTime(when));
  final now = DateTime.now();
  final today = DateTime(now.year, now.month, now.day);
  final day = DateTime(when.year, when.month, when.day);
  if (day == today) return time;
  final tomorrow = today.add(const Duration(days: 1));
  if (day == tomorrow) return time;
  return '${local.formatShortDate(when)} · $time';
}
