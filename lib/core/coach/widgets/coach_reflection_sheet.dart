import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:liste/core/coach/coach_character.dart';
import 'package:liste/core/coach/coach_cubit.dart';
import 'package:liste/core/coach/coach_points_store.dart';
import 'package:liste/core/coach/widgets/cartoon_coach_avatar.dart';
import 'package:liste/core/coach/widgets/coach_points_burst.dart';
import 'package:liste/core/routes/app_router.dart';
import 'package:liste/core/utils/app_texts.dart';
import 'package:liste/core/utils/toasts.dart';
import 'package:liste/screens/listener_flow/listener_notes/listener_notes_store.dart';
import 'package:liste/screens/listener_flow/user_home_tab/data/models/popular_content_model.dart';
import 'package:liste/screens/listener_flow/user_home_tab/presentation/screens/widgets/home_page_theme.dart';
import 'package:liste/screens/listener_flow/user_home_tab/presentation/screens/widgets/player_theme.dart';

/// Private coach-guided reflection after an episode — not the public Writers note.
class CoachReflectionSheet extends StatefulWidget {
  const CoachReflectionSheet({
    super.key,
    required this.episode,
    this.episodeTitle = '',
    this.sourceName = '',
  });

  final EpisodeModel episode;
  final String episodeTitle;
  final String sourceName;

  static Future<void> open(
    BuildContext context, {
    required EpisodeModel episode,
    String episodeTitle = '',
    String sourceName = '',
  }) {
    CoachCubit? coachCubit;
    try {
      coachCubit = context.read<CoachCubit>();
    } catch (_) {}

    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) {
        final sheet = CoachReflectionSheet(
          episode: episode,
          episodeTitle: episodeTitle.isNotEmpty ? episodeTitle : episode.title,
          sourceName: sourceName,
        );
        if (coachCubit == null) return sheet;
        return BlocProvider<CoachCubit>.value(
          value: coachCubit,
          child: sheet,
        );
      },
    );
  }

  /// Opens only if the user has not already written a reflection for this episode.
  static Future<void> openIfNeeded(
    BuildContext context, {
    required EpisodeModel episode,
    String episodeTitle = '',
    String sourceName = '',
  }) async {
    if (episode.uuid.isEmpty) return;
    final existing = await ListenerNotesStore().get(episode.uuid);
    if (existing != null && existing.body.trim().isNotEmpty) return;
    if (!context.mounted) return;
    return open(
      context,
      episode: episode,
      episodeTitle: episodeTitle,
      sourceName: sourceName,
    );
  }

  @override
  State<CoachReflectionSheet> createState() => _CoachReflectionSheetState();
}

class _CoachReflectionSheetState extends State<CoachReflectionSheet> {
  final _store = ListenerNotesStore();
  late final TextEditingController _body;
  bool _saving = false;
  bool _loading = true;
  int _promptIndex = 0;

  List<String> get _prompts => [
        AppTexts.coachReflectionPrompt,
        AppTexts.coachReflectionPrompt2,
        AppTexts.coachReflectionPrompt3,
      ];

  @override
  void initState() {
    super.initState();
    _body = TextEditingController();
    _load();
  }

  Future<void> _load() async {
    try {
      final note = await _store
          .get(widget.episode.uuid)
          .timeout(const Duration(seconds: 3));
      if (!mounted) return;
      if (note != null && note.body.trim().isNotEmpty) {
        _body.text = note.body;
      }
    } catch (_) {
      // Prefer an empty editor over an endless spinner.
    }
    if (!mounted) return;
    setState(() => _loading = false);
  }

  @override
  void dispose() {
    _body.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_saving) return;
    final text = _body.text.trim();
    if (text.isEmpty) {
      Toasts.displayToast(AppTexts.coachReflectionEmpty);
      return;
    }
    setState(() => _saving = true);

    try {
      await _store.save(
        widget.episode.uuid,
        text,
        episodeTitle: widget.episodeTitle.trim().isNotEmpty
            ? widget.episodeTitle.trim()
            : widget.episode.title,
        mediaUrl: widget.episode.mediaUrl,
        imageUrl: widget.episode.imageUrl,
        source: widget.sourceName.isNotEmpty
            ? widget.sourceName
            : (widget.episode.source ?? ''),
        podcastName: widget.episode.podcastName,
      ).timeout(const Duration(seconds: 4));
    } catch (e) {
      if (!mounted) return;
      setState(() => _saving = false);
      Toasts.displayToast(e.toString());
      return;
    }

    if (!mounted) return;

    CoachPointsAward? award;
    CoachCharacter coach = CoachCharacter.catalog.first;
    var coachName = coach.name;
    try {
      final cubit = context.read<CoachCubit>();
      coach = cubit.state.character;
      coachName = cubit.state.displayName;
      award = await cubit
          .awardReflectionPoints(widget.episode.uuid)
          .timeout(const Duration(seconds: 3));
    } catch (_) {
      award = null;
    }

    if (!mounted) return;

    // Always close after a successful local save.
    Navigator.of(context).pop();

    if (award != null && award.granted) {
      final granted = award;
      final coachForAnim = coach;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        final root = AppRouter.instance.navigatorKey.currentContext;
        if (root == null) {
          Toasts.displayToast(
            AppTexts.coachPointsEarnedReflection(
              granted.points,
              coachName,
            ),
          );
          return;
        }
        final shown = showCoachPointsAnimation(
          root,
          award: granted,
          coach: coachForAnim,
          subtitle: AppTexts.coachPointsEarnedReflection(
            granted.points,
            coachName,
          ),
        );
        if (!shown) {
          Toasts.displayToast(
            AppTexts.coachPointsEarnedReflection(
              granted.points,
              coachName,
            ),
          );
        }
      });
    } else {
      Toasts.displayToast(AppTexts.coachReflectionSaved);
    }
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;
    final coachState = context.watch<CoachCubit>().state;
    final coach = coachState.hasCoach
        ? coachState.character
        : CoachCharacter.catalog.first;

    return Padding(
      padding: EdgeInsets.only(bottom: bottomInset),
      child: Container(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(context).height * 0.9,
        ),
        decoration: BoxDecoration(
          color: PlayerTheme.surface,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        ),
        child: SafeArea(
          top: false,
          child: _loading
              ? const Padding(
                  padding: EdgeInsets.all(40),
                  child: Center(child: CircularProgressIndicator()),
                )
              : SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(20, 10, 20, 20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Center(
                        child: Container(
                          width: 40,
                          height: 4,
                          decoration: BoxDecoration(
                            color: PlayerTheme.hairline,
                            borderRadius: BorderRadius.circular(99),
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),
                      Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(20),
                          gradient: LinearGradient(
                            colors: [
                              coach.secondary.withValues(alpha: 0.85),
                              coach.primary.withValues(alpha: 0.22),
                            ],
                          ),
                          border: Border.all(
                            color: coach.primary.withValues(alpha: 0.35),
                          ),
                        ),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            CartoonCoachAvatar(character: coach, size: 72),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    AppTexts.coachCompanionHello(
                                      coachState.displayName,
                                    ),
                                    style: TextStyle(
                                      fontSize: 15,
                                      fontWeight: FontWeight.w800,
                                      color: HomePageTheme.inkPrimary,
                                    ),
                                  ),
                                  const SizedBox(height: 6),
                                  Text(
                                    _prompts[_promptIndex],
                                    style: TextStyle(
                                      fontSize: 13,
                                      height: 1.4,
                                      color: HomePageTheme.inkMuted,
                                    ),
                                  ),
                                  const SizedBox(height: 10),
                                  Wrap(
                                    spacing: 6,
                                    runSpacing: 6,
                                    children: List.generate(_prompts.length, (i) {
                                      final selected = i == _promptIndex;
                                      return GestureDetector(
                                        onTap: () =>
                                            setState(() => _promptIndex = i),
                                        child: Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 10,
                                            vertical: 6,
                                          ),
                                          decoration: BoxDecoration(
                                            color: selected
                                                ? coach.primary
                                                : HomePageTheme.surfaceMuted,
                                            borderRadius:
                                                BorderRadius.circular(999),
                                          ),
                                          child: Text(
                                            AppTexts.coachPromptChip(i + 1),
                                            style: TextStyle(
                                              fontSize: 11,
                                              fontWeight: FontWeight.w800,
                                              color: selected
                                                  ? Colors.white
                                                  : HomePageTheme.inkPrimary,
                                            ),
                                          ),
                                        ),
                                      );
                                    }),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 14),
                      Text(
                        widget.episodeTitle.trim().isNotEmpty
                            ? widget.episodeTitle.trim()
                            : widget.episode.title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: PlayerTheme.ink,
                        ),
                      ),
                      const SizedBox(height: 10),
                      TextField(
                        controller: _body,
                        autofocus: true,
                        minLines: 7,
                        maxLines: 12,
                        keyboardType: TextInputType.multiline,
                        textInputAction: TextInputAction.newline,
                        style: TextStyle(
                          fontSize: 15.5,
                          height: 1.5,
                          color: PlayerTheme.ink,
                        ),
                        decoration: InputDecoration(
                          hintText: _prompts[_promptIndex],
                          hintStyle: TextStyle(
                            color: PlayerTheme.ink.withValues(alpha: 0.35),
                          ),
                          filled: true,
                          fillColor: HomePageTheme.canvas,
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(14),
                            borderSide: BorderSide(color: PlayerTheme.hairline),
                          ),
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(14),
                            borderSide: BorderSide(color: PlayerTheme.hairline),
                          ),
                          focusedBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(14),
                            borderSide: BorderSide(
                              color: coach.primary,
                              width: 1.4,
                            ),
                          ),
                          contentPadding: const EdgeInsets.all(14),
                        ),
                      ),
                      const SizedBox(height: 14),
                      FilledButton(
                        onPressed: _saving ? null : _save,
                        style: FilledButton.styleFrom(
                          backgroundColor: coach.primary,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                        child: Text(
                          _saving
                              ? AppTexts.saving
                              : AppTexts.coachReflectionSave,
                          style: const TextStyle(fontWeight: FontWeight.w800),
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
