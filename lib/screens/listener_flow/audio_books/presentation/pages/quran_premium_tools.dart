import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:just_audio/just_audio.dart';
import 'package:liste/core/monetization/premium_access.dart';
import 'package:liste/core/monetization/premium_cubit.dart';
import 'package:liste/core/utils/app_texts.dart';
import 'package:liste/screens/listener_flow/audio_books/presentation/pages/quran_mushaf_page.dart';
import 'package:liste/screens/listener_flow/audio_books/quran_playback.dart';
import 'package:liste/screens/listener_flow/offline_library/presentation/offline_library_cubit.dart';
import 'package:liste/screens/listener_flow/user_home_tab/data/models/popular_content_model.dart';
import 'package:liste/screens/listener_flow/user_home_tab/presentation/screens/widgets/home_page_theme.dart';
import 'package:quran/quran.dart' as quran;

Future<void> openQuranPremiumHub(
  BuildContext context, {
  required QuranReciter reciter,
  required void Function(
    EpisodeModel episode,
    Duration duration,
    List<EpisodeModel> episodes,
  ) onSelectNew,
}) async {
  if (!PremiumAccess.guard(context, toast: AppTexts.premiumQuranToolsLocked)) {
    return;
  }
  await Navigator.of(context).push(
    MaterialPageRoute<void>(
      builder: (_) => QuranPremiumHub(
        reciter: reciter,
        onSelectNew: onSelectNew,
      ),
    ),
  );
}

Future<void> openQuranMushaf(
  BuildContext context, {
  required QuranReciter reciter,
  required void Function(
    EpisodeModel episode,
    Duration duration,
    List<EpisodeModel> episodes,
  ) onSelectNew,
}) async {
  if (!PremiumAccess.guard(context, toast: AppTexts.premiumQuranToolsLocked)) {
    return;
  }
  await Navigator.of(context).push(
    MaterialPageRoute<void>(
      builder: (_) => MushafTafsirPage(
        reciter: reciter,
        onSelectNew: onSelectNew,
      ),
    ),
  );
}

class QuranPremiumHub extends StatelessWidget {
  const QuranPremiumHub({
    super.key,
    required this.reciter,
    required this.onSelectNew,
  });

  final QuranReciter reciter;
  final void Function(
    EpisodeModel episode,
    Duration duration,
    List<EpisodeModel> episodes,
  ) onSelectNew;

  @override
  Widget build(BuildContext context) {
    return Theme(
      data: HomePageTheme.pageTheme(context),
      child: Scaffold(
        backgroundColor: HomePageTheme.canvas,
        appBar: AppBar(title: Text(AppTexts.premiumQuranTools)),
        body: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            _ToolTile(
              icon: Icons.compare_arrows_rounded,
              title: AppTexts.premiumReciterCompare,
              subtitle: AppTexts.premiumReciterCompareDetail,
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => ReciterComparePage(reciter: reciter),
                ),
              ),
            ),
            _ToolTile(
              icon: Icons.menu_book_rounded,
              title: AppTexts.premiumHifz,
              subtitle: AppTexts.premiumHifzDetail,
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => HifzModePage(reciter: reciter),
                ),
              ),
            ),
            _ToolTile(
              icon: Icons.auto_stories_rounded,
              title: AppTexts.premiumTafsir,
              subtitle: AppTexts.premiumTafsirDetail,
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => MushafTafsirPage(
                    reciter: reciter,
                    onSelectNew: onSelectNew,
                  ),
                ),
              ),
            ),
            _ToolTile(
              icon: Icons.download_for_offline_rounded,
              title: AppTexts.premiumQuranPack,
              subtitle: AppTexts.premiumQuranPackDetail,
              onTap: () => _downloadPack(context),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _downloadPack(BuildContext context) async {
    final cubit = context.read<OfflineLibraryCubit>();
    final premium = context.read<PremiumCubit>().state.isPremium;
    final episodes = allQuranSurahEpisodes(reciter: reciter);
    var saved = 0;
    for (final episode in episodes) {
      if (cubit.state.isDownloaded(episode.uuid)) {
        saved++;
        continue;
      }
      final ok = await cubit.download(episode, isPremium: premium);
      if (ok) saved++;
    }
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(AppTexts.premiumQuranPackDone(saved))),
    );
  }
}

class _ToolTile extends StatelessWidget {
  const _ToolTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: ListTile(
        onTap: onTap,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        tileColor: HomePageTheme.surface,
        leading: Icon(icon),
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.w800)),
        subtitle: Text(subtitle),
        trailing: const Icon(Icons.chevron_right_rounded),
      ),
    );
  }
}

class ReciterComparePage extends StatefulWidget {
  const ReciterComparePage({super.key, required this.reciter});

  final QuranReciter reciter;

  @override
  State<ReciterComparePage> createState() => _ReciterComparePageState();
}

class _ReciterComparePageState extends State<ReciterComparePage> {
  final _left = AudioPlayer();
  final _right = AudioPlayer();
  int _surah = 1;
  late QuranReciter _a;
  late QuranReciter _b;

  @override
  void initState() {
    super.initState();
    _a = widget.reciter;
    _b = quranReciters.firstWhere(
      (r) => r.id != _a.id,
      orElse: () => kDefaultQuranReciter,
    );
  }

  @override
  void dispose() {
    _left.dispose();
    _right.dispose();
    super.dispose();
  }

  Future<void> _play(AudioPlayer player, QuranReciter reciter) async {
    await _left.stop();
    await _right.stop();
    await player.setUrl(quranAudioUrl(_surah, reciter));
    await player.play();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(AppTexts.premiumReciterCompare)),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          DropdownButton<int>(
            isExpanded: true,
            value: _surah,
            items: [
              for (var i = 1; i <= 114; i++)
                DropdownMenuItem(
                  value: i,
                  child: Text('$i. ${quran.getSurahName(i)}'),
                ),
            ],
            onChanged: (v) => setState(() => _surah = v ?? 1),
          ),
          const SizedBox(height: 12),
          _reciterPicker(true),
          FilledButton.icon(
            onPressed: () => _play(_left, _a),
            icon: const Icon(Icons.play_arrow_rounded),
            label: Text(_a.nameFor(context)),
          ),
          const SizedBox(height: 16),
          _reciterPicker(false),
          FilledButton.icon(
            onPressed: () => _play(_right, _b),
            icon: const Icon(Icons.play_arrow_rounded),
            label: Text(_b.nameFor(context)),
          ),
        ],
      ),
    );
  }

  Widget _reciterPicker(bool left) {
    final current = left ? _a : _b;
    return DropdownButton<QuranReciter>(
      isExpanded: true,
      value: current,
      items: [
        for (final reciter in quranReciters)
          DropdownMenuItem(
            value: reciter,
            child: Text(reciter.nameFor(context)),
          ),
      ],
      onChanged: (v) {
        if (v == null) return;
        setState(() {
          if (left) {
            _a = v;
          } else {
            _b = v;
          }
        });
      },
    );
  }
}

class HifzModePage extends StatefulWidget {
  const HifzModePage({super.key, required this.reciter});

  final QuranReciter reciter;

  @override
  State<HifzModePage> createState() => _HifzModePageState();
}

class _HifzModePageState extends State<HifzModePage> {
  final _player = AudioPlayer();
  int _surah = 1;
  int _from = 1;
  int _to = 1;
  bool _hideText = false;
  bool _playing = false;

  @override
  void dispose() {
    _player.dispose();
    super.dispose();
  }

  int get _verseCount => quran.getVerseCount(_surah);

  String _ayahUrl(int ayah) {
    return quranAyahAudioUrl(_surah, ayah, widget.reciter);
  }

  Future<void> _loopRange() async {
    setState(() => _playing = true);
    try {
      final children = [
        for (var a = _from; a <= _to; a++) AudioSource.uri(Uri.parse(_ayahUrl(a))),
      ];
      await _player.setAudioSource(
        ConcatenatingAudioSource(children: children),
      );
      await _player.setLoopMode(LoopMode.all);
      await _player.play();
    } catch (_) {
      await _player.setUrl(quranAudioUrl(_surah, widget.reciter));
      await _player.setLoopMode(LoopMode.one);
      await _player.play();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(AppTexts.premiumHifz)),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          DropdownButton<int>(
            isExpanded: true,
            value: _surah,
            items: [
              for (var i = 1; i <= 114; i++)
                DropdownMenuItem(
                  value: i,
                  child: Text('$i. ${quran.getSurahNameArabic(i)}'),
                ),
            ],
            onChanged: (v) {
              setState(() {
                _surah = v ?? 1;
                _from = 1;
                _to = 1;
              });
            },
          ),
          Text('${AppTexts.premiumHifzFrom}: $_from'),
          Slider(
            min: 1,
            max: _verseCount.toDouble(),
            divisions: _verseCount > 1 ? _verseCount - 1 : null,
            value: _from.toDouble().clamp(1, _verseCount.toDouble()),
            onChanged: (v) => setState(() {
              _from = v.round();
              if (_to < _from) _to = _from;
            }),
          ),
          Text('${AppTexts.premiumHifzTo}: $_to'),
          Slider(
            min: 1,
            max: _verseCount.toDouble(),
            divisions: _verseCount > 1 ? _verseCount - 1 : null,
            value: _to.toDouble().clamp(1, _verseCount.toDouble()),
            onChanged: (v) => setState(() {
              _to = v.round();
              if (_from > _to) _from = _to;
            }),
          ),
          SwitchListTile(
            title: Text(AppTexts.premiumHifzHideText),
            value: _hideText,
            onChanged: (v) => setState(() => _hideText = v),
          ),
          if (!_hideText)
            Text(
              [
                for (var a = _from; a <= _to; a++) quran.getVerse(_surah, a),
              ].join('\n'),
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 22, height: 2),
            ),
          const SizedBox(height: 16),
          FilledButton.icon(
            onPressed: _playing ? () => _player.stop() : _loopRange,
            icon: Icon(_playing ? Icons.stop_rounded : Icons.loop_rounded),
            label: Text(_playing ? AppTexts.premiumStop : AppTexts.premiumHifzLoop),
          ),
        ],
      ),
    );
  }
}
