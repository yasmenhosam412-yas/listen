import 'dart:async';
import 'dart:ui' as ui;

import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:just_audio/just_audio.dart';
import 'package:liste/core/utils/app_colors.dart';
import 'package:liste/core/utils/app_texts.dart';
import 'package:liste/screens/listener_flow/audio_books/quran_playback.dart';
import 'package:liste/screens/listener_flow/user_home_tab/data/models/popular_content_model.dart';
import 'package:liste/screens/listener_flow/user_home_tab/presentation/screens/widgets/home_page_theme.dart';
import 'package:quran/quran.dart' as quran;
import 'package:shared_preferences/shared_preferences.dart';

class MushafTafsirPage extends StatefulWidget {
  const MushafTafsirPage({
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
  State<MushafTafsirPage> createState() => _MushafTafsirPageState();
}

class _MushafTafsirPageState extends State<MushafTafsirPage>
    with SingleTickerProviderStateMixin {
  static const _pageKey = 'rawi_mushaf_page';
  static const _trKey = 'rawi_mushaf_translation';
  static const _showTrKey = 'rawi_mushaf_show_tr';
  static const _fontKey = 'rawi_mushaf_font';
  static const _autoKey = 'rawi_mushaf_autoplay';
  static const _pages = quran.totalPagesCount;

  final _ayahPlayer = AudioPlayer();
  final _ayahQuery = TextEditingController();
  late final TabController _tabs;
  StreamSubscription<PlayerState>? _playerSub;
  PageController? _pageController;

  bool _ready = false;
  int _page = 1;
  int _surah = 1;
  double _fontScale = 1;
  bool _showTranslation = true;
  bool _autoPlay = true;
  quran.Translation _translation = quran.Translation.enSaheeh;
  int? _playingSurah;
  int? _playingAyah;

  @override
  void initState() {
    super.initState();
    _tabs = TabController(length: 2, vsync: this);
    _playerSub = _ayahPlayer.playerStateStream.listen((state) {
      if (state.processingState != ProcessingState.completed) return;
      if (_autoPlay) {
        _playFollowingAyah();
      } else if (mounted) {
        setState(() {
          _playingSurah = null;
          _playingAyah = null;
        });
      }
    });
    _restore();
  }

  Future<void> _restore() async {
    final prefs = await SharedPreferences.getInstance();
    if (!mounted) return;
    final savedTr = prefs.getString(_trKey);
    var translation = _defaultTranslation();
    if (savedTr != null) {
      for (final item in quran.Translation.values) {
        if (item.name == savedTr) {
          translation = item;
          break;
        }
      }
    }
    final page = (prefs.getInt(_pageKey) ?? 1).clamp(1, _pages);
    if (!mounted) return;
    setState(() {
      _page = page;
      _surah = _surahOnPage(page);
      _translation = translation;
      _showTranslation = prefs.getBool(_showTrKey) ?? true;
      _autoPlay = prefs.getBool(_autoKey) ?? true;
      _fontScale = (prefs.getDouble(_fontKey) ?? 1).clamp(0.85, 1.45);
      _pageController = PageController(initialPage: page - 1);
      _ready = true;
    });
  }

  quran.Translation _defaultTranslation() {
    switch (context.locale.languageCode) {
      case 'ar':
      case 'en':
        return quran.Translation.enSaheeh;
      case 'fr':
        return quran.Translation.frHamidullah;
      case 'tr':
        return quran.Translation.trSaheeh;
      case 'ur':
        return quran.Translation.urdu;
      case 'id':
        return quran.Translation.indonesian;
      case 'es':
        return quran.Translation.spanish;
      case 'ru':
        return quran.Translation.ruKuliev;
      case 'pt':
        return quran.Translation.portuguese;
      case 'zh':
        return quran.Translation.chinese;
      case 'fa':
        return quran.Translation.faHusseinDari;
      case 'bn':
        return quran.Translation.bengali;
      case 'sv':
        return quran.Translation.swedish;
      case 'it':
        return quran.Translation.itPiccardo;
      case 'nl':
        return quran.Translation.nlSiregar;
      case 'ml':
        return quran.Translation.mlAbdulHameed;
      default:
        return quran.Translation.enSaheeh;
    }
  }

  @override
  void dispose() {
    _playerSub?.cancel();
    _tabs.dispose();
    _ayahQuery.dispose();
    _pageController?.dispose();
    _ayahPlayer.dispose();
    super.dispose();
  }

  int _surahOnPage(int page) {
    final data = quran.getPageData(page);
    if (data.isEmpty) return 1;
    return (data.first['surah'] as num).toInt();
  }

  int _juzOnPage(int page) {
    final data = quran.getPageData(page);
    if (data.isEmpty) return 1;
    final surah = (data.first['surah'] as num).toInt();
    final ayah = (data.first['start'] as num).toInt();
    return quran.getJuzNumber(surah, ayah);
  }

  bool _isPlaying(int surah, int ayah) =>
      _playingSurah == surah && _playingAyah == ayah;

  bool _isSajdah(int surah, int ayah) {
    if (quran.isSajdahVerse(surah, ayah)) return true;
    return surah == 22 && ayah == 77;
  }

  ui.TextDirection get _trDirection {
    switch (_translation) {
      case quran.Translation.urdu:
      case quran.Translation.faHusseinDari:
        return ui.TextDirection.rtl;
      default:
        return ui.TextDirection.ltr;
    }
  }

  Future<void> _persist() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_pageKey, _page);
    await prefs.setString(_trKey, _translation.name);
    await prefs.setBool(_showTrKey, _showTranslation);
    await prefs.setBool(_autoKey, _autoPlay);
    await prefs.setDouble(_fontKey, _fontScale);
  }

  void _goToPage(int page) {
    final next = page.clamp(1, _pages);
    setState(() {
      _page = next;
      _surah = _surahOnPage(next);
    });
    _pageController?.jumpToPage(next - 1);
    _persist();
  }

  void _goToSurah(int surah) {
    final pages = quran.getSurahPages(surah);
    setState(() => _surah = surah);
    if (pages.isNotEmpty) _goToPage(pages.first);
    _tabs.animateTo(1);
  }

  Future<void> _playSurah(int surah) async {
    final episode = episodeForSurah(surah, reciter: widget.reciter);
    widget.onSelectNew(
      episode,
      Duration.zero,
      allQuranSurahEpisodes(reciter: widget.reciter),
    );
    if (!mounted) return;
    Navigator.of(context).popUntil((route) => route.isFirst);
  }

  Future<void> _playAyah(
    int surah,
    int ayah, {
    bool allowSurahFallback = true,
  }) async {
    if (_isPlaying(surah, ayah) && _ayahPlayer.playing) {
      await _ayahPlayer.stop();
      if (mounted) {
        setState(() {
          _playingSurah = null;
          _playingAyah = null;
        });
      }
      return;
    }
    final page = quran.getPageNumber(surah, ayah);
    setState(() {
      _surah = surah;
      _playingSurah = surah;
      _playingAyah = ayah;
      if (page != _page) {
        _page = page;
        _pageController?.jumpToPage(page - 1);
      }
    });
    _persist();
    try {
      await _ayahPlayer.setUrl(
        quranAyahAudioUrl(surah, ayah, widget.reciter),
      );
      await _ayahPlayer.play();
    } catch (_) {
      if (allowSurahFallback) {
        await _playSurah(surah);
      } else if (mounted) {
        setState(() {
          _playingSurah = null;
          _playingAyah = null;
        });
      }
    }
  }

  Future<void> _playFollowingAyah() async {
    final surah = _playingSurah;
    final ayah = _playingAyah;
    if (surah == null || ayah == null) return;
    final count = quran.getVerseCount(surah);
    if (ayah < count) {
      await _playAyah(surah, ayah + 1, allowSurahFallback: false);
      return;
    }
    if (surah < 114) {
      await _playAyah(surah + 1, 1, allowSurahFallback: false);
      return;
    }
    if (mounted) {
      setState(() {
        _playingSurah = null;
        _playingAyah = null;
      });
    }
  }

  Future<void> _copyAyah(int surah, int ayah) async {
    final arabic = quran.getVerse(surah, ayah, verseEndSymbol: true);
    final tr = quran.getVerseTranslation(
      surah,
      ayah,
      translation: _translation,
    );
    await Clipboard.setData(
      ClipboardData(
        text:
            '$arabic\n\n$tr\n\n${quran.getSurahNameArabic(surah)} $ayah',
      ),
    );
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(AppTexts.premiumMushafCopied)),
    );
  }

  String _translationLabel(quran.Translation translation) {
    switch (translation) {
      case quran.Translation.enSaheeh:
        return 'English · Saheeh International';
      case quran.Translation.enClearQuran:
        return 'English · Clear Quran';
      case quran.Translation.frHamidullah:
        return 'Français · Hamidullah';
      case quran.Translation.urdu:
        return 'اردو · Urdu';
      case quran.Translation.indonesian:
        return 'Bahasa Indonesia';
      case quran.Translation.trSaheeh:
        return 'Türkçe · Saheeh';
      case quran.Translation.spanish:
        return 'Español';
      case quran.Translation.ruKuliev:
        return 'Русский · Кулиев';
      case quran.Translation.portuguese:
        return 'Português';
      case quran.Translation.chinese:
        return '中文';
      case quran.Translation.bengali:
        return 'বাংলা';
      case quran.Translation.swedish:
        return 'Svenska';
      case quran.Translation.itPiccardo:
        return 'Italiano · Piccardo';
      case quran.Translation.nlSiregar:
        return 'Nederlands';
      case quran.Translation.faHusseinDari:
        return 'فارسی';
      case quran.Translation.mlAbdulHameed:
        return 'മലയാളം';
    }
  }

  Future<void> _pickTranslation() async {
    final selected = await showModalBottomSheet<quran.Translation>(
      context: context,
      isScrollControlled: true,
      backgroundColor: HomePageTheme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => _TranslationSheet(
        current: _translation,
        labelOf: _translationLabel,
      ),
    );
    if (selected == null || !mounted) return;
    setState(() => _translation = selected);
    _persist();
  }

  @override
  Widget build(BuildContext context) {
    if (!_ready || _pageController == null) {
      return Theme(
        data: HomePageTheme.pageTheme(context),
        child: const Scaffold(
          body: Center(child: CircularProgressIndicator()),
        ),
      );
    }

    return Theme(
      data: HomePageTheme.pageTheme(context),
      child: Scaffold(
        backgroundColor: HomePageTheme.canvas,
        appBar: AppBar(
          title: Text(AppTexts.premiumTafsir),
          actions: [
            IconButton(
              tooltip: AppTexts.premiumMushafJump,
              onPressed: _openJump,
              icon: const Icon(Icons.tune_rounded),
            ),
            IconButton(
              tooltip: AppTexts.premiumMushafTranslation,
              onPressed: _pickTranslation,
              icon: const Icon(Icons.translate_rounded),
            ),
          ],
          bottom: TabBar(
            controller: _tabs,
            tabs: [
              Tab(text: AppTexts.premiumMushafTab),
              Tab(text: AppTexts.premiumTranslationTab),
            ],
          ),
        ),
        body: Column(
          children: [
            _toolbar(),
            Expanded(
              child: TabBarView(
                controller: _tabs,
                children: [
                  _mushafView(),
                  _translationView(),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _toolbar() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 4),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  '${AppTexts.premiumMushafPage(_page)} · ${AppTexts.premiumMushafJuz(_juzOnPage(_page))}',
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    color: HomePageTheme.inkMuted,
                  ),
                ),
              ),
              IconButton(
                tooltip: AppTexts.premiumMushafAutoplay,
                onPressed: () {
                  setState(() => _autoPlay = !_autoPlay);
                  _persist();
                },
                icon: Icon(
                  _autoPlay
                      ? Icons.playlist_play_rounded
                      : Icons.playlist_play_outlined,
                  color: _autoPlay ? AppColors.amberTwo : null,
                ),
              ),
              IconButton(
                tooltip: AppTexts.premiumMushafShowTranslation,
                onPressed: () {
                  setState(() => _showTranslation = !_showTranslation);
                  _persist();
                },
                icon: Icon(
                  _showTranslation
                      ? Icons.subtitles_rounded
                      : Icons.subtitles_off_rounded,
                ),
              ),
              IconButton(
                onPressed: _fontScale <= 0.85
                    ? null
                    : () {
                        setState(
                          () => _fontScale = (_fontScale - 0.1).clamp(0.85, 1.45),
                        );
                        _persist();
                      },
                icon: const Icon(Icons.text_decrease_rounded),
              ),
              IconButton(
                onPressed: _fontScale >= 1.45
                    ? null
                    : () {
                        setState(
                          () => _fontScale = (_fontScale + 0.1).clamp(0.85, 1.45),
                        );
                        _persist();
                      },
                icon: const Icon(Icons.text_increase_rounded),
              ),
            ],
          ),
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: ActionChip(
              avatar: const Icon(Icons.translate_rounded, size: 16),
              label: Text(_translationLabel(_translation)),
              onPressed: _pickTranslation,
            ),
          ),
        ],
      ),
    );
  }

  Widget _mushafView() {
    final parchment = HomePageTheme.isDark
        ? HomePageTheme.surface
        : const Color(0xFFF6EBD3);
    return Column(
      children: [
        Expanded(
          child: Directionality(
            textDirection: ui.TextDirection.rtl,
            child: PageView.builder(
              controller: _pageController,
              itemCount: _pages,
              onPageChanged: (index) {
                final page = index + 1;
                setState(() {
                  _page = page;
                  _surah = _surahOnPage(page);
                });
                _persist();
              },
              itemBuilder: (context, index) {
                final page = index + 1;
                final data = quran.getPageData(page);
                return Padding(
                  padding: const EdgeInsets.fromLTRB(12, 4, 12, 8),
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: parchment,
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(
                        color: AppColors.amber.withValues(alpha: 0.45),
                      ),
                    ),
                    child: ListView(
                      padding: const EdgeInsets.fromLTRB(16, 18, 16, 18),
                      children: [
                        for (final segment in data)
                          _pageSegment(
                            surah: (segment['surah'] as num).toInt(),
                            start: (segment['start'] as num).toInt(),
                            end: (segment['end'] as num).toInt(),
                          ),
                        const SizedBox(height: 16),
                        Text(
                          AppTexts.premiumMushafPage(page),
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontWeight: FontWeight.w800,
                            color: HomePageTheme.inkMuted,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          AppTexts.premiumMushafTapAyah,
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 12,
                            color: HomePageTheme.inkMuted,
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
          child: Slider(
            min: 1,
            max: _pages.toDouble(),
            value: _page.toDouble(),
            label: '$_page',
            onChanged: (value) {
              setState(() {
                _page = value.round();
                _surah = _surahOnPage(_page);
              });
            },
            onChangeEnd: (value) => _goToPage(value.round()),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
          child: Row(
            children: [
              IconButton.filledTonal(
                onPressed: _page <= 1 ? null : () => _goToPage(_page - 1),
                icon: const Icon(Icons.chevron_left_rounded),
              ),
              Expanded(
                child: FilledButton.tonal(
                  onPressed: () => _playSurah(_surah),
                  child: Text(AppTexts.premiumMushafPlay),
                ),
              ),
              IconButton.filledTonal(
                onPressed: _page >= _pages ? null : () => _goToPage(_page + 1),
                icon: const Icon(Icons.chevron_right_rounded),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _pageSegment({
    required int surah,
    required int start,
    required int end,
  }) {
    final arabicStyle = GoogleFonts.amiri(
      fontSize: 26 * _fontScale,
      height: 2.05,
      color: HomePageTheme.inkPrimary,
    );
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (start == 1) ...[
            Text(
              quran.getSurahNameArabic(surah),
              textAlign: TextAlign.center,
              style: GoogleFonts.amiri(
                fontSize: 22,
                fontWeight: FontWeight.w800,
                color: AppColors.amberTwo,
              ),
            ),
            Text(
              '${quran.getSurahName(surah)} · ${quran.getPlaceOfRevelation(surah)}',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: HomePageTheme.inkMuted,
              ),
            ),
            if (surah != 9 && surah != 1)
              Padding(
                padding: const EdgeInsets.only(top: 8, bottom: 10),
                child: Text(
                  quran.basmala,
                  textAlign: TextAlign.center,
                  textDirection: ui.TextDirection.rtl,
                  style: arabicStyle,
                ),
              ),
          ],
          Wrap(
            alignment: WrapAlignment.start,
            textDirection: ui.TextDirection.rtl,
            spacing: 4,
            runSpacing: 8,
            children: [
              for (var ayah = start; ayah <= end; ayah++)
                GestureDetector(
                  onTap: () => _playAyah(surah, ayah),
                  onLongPress: () => _copyAyah(surah, ayah),
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: _isPlaying(surah, ayah)
                          ? AppColors.amber.withValues(alpha: 0.28)
                          : Colors.transparent,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 2,
                        vertical: 2,
                      ),
                      child: Text(
                        quran.getVerse(surah, ayah, verseEndSymbol: true),
                        textDirection: ui.TextDirection.rtl,
                        style: arabicStyle.copyWith(
                          color: _isSajdah(surah, ayah)
                              ? AppColors.amberTwo
                              : arabicStyle.color,
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
          if (_showTranslation) ...[
            const SizedBox(height: 10),
            for (var ayah = start; ayah <= end; ayah++)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: GestureDetector(
                  onTap: () => _playAyah(surah, ayah),
                  onLongPress: () => _copyAyah(surah, ayah),
                  child: Text(
                    '$ayah. ${quran.getVerseTranslation(surah, ayah, translation: _translation)}',
                    textDirection: _trDirection,
                    style: TextStyle(
                      height: 1.45,
                      color: _isPlaying(surah, ayah)
                          ? HomePageTheme.inkPrimary
                          : HomePageTheme.inkMuted,
                      fontSize: 13.5 * _fontScale,
                      fontWeight: _isPlaying(surah, ayah)
                          ? FontWeight.w700
                          : FontWeight.w400,
                    ),
                  ),
                ),
              ),
          ],
        ],
      ),
    );
  }

  Widget _translationView() {
    final count = quran.getVerseCount(_surah);
    final query = _ayahQuery.text.trim().toLowerCase();
    final ayahs = [
      for (var ayah = 1; ayah <= count; ayah++) ayah,
    ].where((ayah) {
      if (query.isEmpty) return true;
      if ('$ayah'.contains(query)) return true;
      final tr = quran.getVerseTranslation(
        _surah,
        ayah,
        translation: _translation,
      );
      return tr.toLowerCase().contains(query);
    }).toList();
    final arabicStyle = GoogleFonts.amiri(
      fontSize: 24 * _fontScale,
      height: 1.9,
      color: HomePageTheme.inkPrimary,
    );
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
          child: Row(
            children: [
              IconButton(
                onPressed: _surah <= 1
                    ? null
                    : () => _goToSurah(_surah - 1),
                icon: const Icon(Icons.chevron_left_rounded),
              ),
              Expanded(
                child: Text(
                  '${quran.getSurahNameArabic(_surah)} · ${quran.getSurahName(_surah)}',
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontWeight: FontWeight.w800),
                ),
              ),
              IconButton(
                onPressed: _surah >= 114
                    ? null
                    : () => _goToSurah(_surah + 1),
                icon: const Icon(Icons.chevron_right_rounded),
              ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
          child: TextField(
            controller: _ayahQuery,
            onChanged: (_) => setState(() {}),
            decoration: InputDecoration(
              hintText: AppTexts.premiumMushafSearchAyah,
              prefixIcon: const Icon(Icons.search_rounded),
              suffixIcon: _ayahQuery.text.isEmpty
                  ? null
                  : IconButton(
                      onPressed: () {
                        _ayahQuery.clear();
                        setState(() {});
                      },
                      icon: const Icon(Icons.close_rounded),
                    ),
            ),
          ),
        ),
        Expanded(
          child: ListView.builder(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
            itemCount: ayahs.length,
            itemBuilder: (context, index) {
              final ayah = ayahs[index];
              final sajdah = _isSajdah(_surah, ayah);
              final playing = _isPlaying(_surah, ayah);
              return Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Material(
                  color: playing
                      ? AppColors.amber.withValues(alpha: 0.16)
                      : HomePageTheme.surface,
                  borderRadius: BorderRadius.circular(16),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(16),
                    onTap: () => _playAyah(_surah, ayah),
                    onLongPress: () => _copyAyah(_surah, ayah),
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(14, 12, 8, 12),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Row(
                            children: [
                              Text(
                                ayah.toString(),
                                style: TextStyle(
                                  fontWeight: FontWeight.w800,
                                  color: AppColors.amberTwo,
                                ),
                              ),
                              if (sajdah) ...[
                                const SizedBox(width: 8),
                                Text(
                                  AppTexts.premiumMushafSajdah,
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.amberTwo,
                                  ),
                                ),
                              ],
                              const Spacer(),
                              IconButton(
                                onPressed: () => _copyAyah(_surah, ayah),
                                icon: const Icon(Icons.copy_rounded),
                              ),
                              IconButton(
                                onPressed: () => _playAyah(_surah, ayah),
                                icon: Icon(
                                  playing
                                      ? Icons.stop_rounded
                                      : Icons.play_arrow_rounded,
                                ),
                              ),
                            ],
                          ),
                          Text(
                            quran.getVerse(_surah, ayah, verseEndSymbol: true),
                            textAlign: TextAlign.right,
                            textDirection: ui.TextDirection.rtl,
                            style: arabicStyle,
                          ),
                          if (_showTranslation) ...[
                            const SizedBox(height: 8),
                            Text(
                              quran.getVerseTranslation(
                                _surah,
                                ayah,
                                translation: _translation,
                              ),
                              textDirection: _trDirection,
                              style: TextStyle(
                                height: 1.45,
                                color: HomePageTheme.inkMuted,
                                fontSize: 14 * _fontScale,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
        ),
        SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
            child: FilledButton.icon(
              onPressed: () => _playSurah(_surah),
              icon: const Icon(Icons.play_arrow_rounded),
              label: Text(AppTexts.premiumMushafPlay),
            ),
          ),
        ),
      ],
    );
  }

  Future<void> _openJump() async {
    final selected = await showModalBottomSheet<_JumpTarget>(
      context: context,
      isScrollControlled: true,
      backgroundColor: HomePageTheme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => _JumpSheet(currentSurah: _surah, currentPage: _page),
    );
    if (selected == null || !mounted) return;
    if (selected.page != null) {
      _goToPage(selected.page!);
      _tabs.animateTo(0);
      return;
    }
    if (selected.surah != null) _goToSurah(selected.surah!);
    if (selected.juz != null) {
      final verses = quran.getSurahAndVersesFromJuz(selected.juz!);
      if (verses.isEmpty) return;
      final surah = verses.keys.first;
      final ayah = verses[surah]!.first;
      _goToPage(quran.getPageNumber(surah, ayah));
      setState(() => _surah = surah);
      _tabs.animateTo(0);
    }
  }
}

class _JumpTarget {
  const _JumpTarget({this.surah, this.page, this.juz});
  final int? surah;
  final int? page;
  final int? juz;
}

class _JumpSheet extends StatefulWidget {
  const _JumpSheet({required this.currentSurah, required this.currentPage});

  final int currentSurah;
  final int currentPage;

  @override
  State<_JumpSheet> createState() => _JumpSheetState();
}

class _JumpSheetState extends State<_JumpSheet> {
  late final TextEditingController _query;
  late final TextEditingController _page;

  @override
  void initState() {
    super.initState();
    _query = TextEditingController();
    _page = TextEditingController(text: '${widget.currentPage}');
  }

  @override
  void dispose() {
    _query.dispose();
    _page.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final q = _query.text.trim().toLowerCase();
    final surahs = [
      for (var i = 1; i <= 114; i++) i,
    ].where((i) {
      if (q.isEmpty) return true;
      return quran.getSurahName(i).toLowerCase().contains(q) ||
          quran.getSurahNameEnglish(i).toLowerCase().contains(q) ||
          quran.getSurahNameArabic(i).contains(_query.text.trim()) ||
          '$i'.contains(q);
    }).toList();

    return SafeArea(
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          16,
          16,
          16,
          16 + MediaQuery.viewInsetsOf(context).bottom,
        ),
        child: SizedBox(
          height: MediaQuery.sizeOf(context).height * 0.72,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                AppTexts.premiumMushafJump,
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                  color: HomePageTheme.inkPrimary,
                ),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _page,
                      keyboardType: TextInputType.number,
                      decoration: InputDecoration(
                        labelText: AppTexts.premiumMushafPageHint,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  FilledButton(
                    onPressed: () {
                      final page = int.tryParse(_page.text.trim()) ?? 1;
                      Navigator.pop(
                        context,
                        _JumpTarget(page: page.clamp(1, quran.totalPagesCount)),
                      );
                    },
                    child: Text(AppTexts.premiumMushafGo),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              SizedBox(
                height: 40,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  children: [
                    for (var juz = 1; juz <= 30; juz++)
                      Padding(
                        padding: const EdgeInsetsDirectional.only(end: 8),
                        child: ActionChip(
                          label: Text(AppTexts.premiumMushafJuz(juz)),
                          onPressed: () =>
                              Navigator.pop(context, _JumpTarget(juz: juz)),
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: _query,
                onChanged: (_) => setState(() {}),
                decoration: InputDecoration(
                  hintText: AppTexts.premiumMushafSearchSurah,
                ),
              ),
              const SizedBox(height: 8),
              Expanded(
                child: ListView.builder(
                  itemCount: surahs.length,
                  itemBuilder: (context, index) {
                    final surah = surahs[index];
                    return ListTile(
                      selected: surah == widget.currentSurah,
                      title: Text(
                        '$surah. ${quran.getSurahNameArabic(surah)} · ${quran.getSurahName(surah)}',
                      ),
                      subtitle: Text(
                        '${quran.getVerseCount(surah)} · ${quran.getPlaceOfRevelation(surah)}',
                      ),
                      onTap: () =>
                          Navigator.pop(context, _JumpTarget(surah: surah)),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _TranslationSheet extends StatefulWidget {
  const _TranslationSheet({
    required this.current,
    required this.labelOf,
  });

  final quran.Translation current;
  final String Function(quran.Translation) labelOf;

  @override
  State<_TranslationSheet> createState() => _TranslationSheetState();
}

class _TranslationSheetState extends State<_TranslationSheet> {
  late final TextEditingController _query;

  @override
  void initState() {
    super.initState();
    _query = TextEditingController();
  }

  @override
  void dispose() {
    _query.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final q = _query.text.trim().toLowerCase();
    final items = quran.Translation.values.where((item) {
      if (q.isEmpty) return true;
      return widget.labelOf(item).toLowerCase().contains(q) ||
          item.name.toLowerCase().contains(q);
    }).toList();

    return SafeArea(
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          8,
          16,
          8,
          8 + MediaQuery.viewInsetsOf(context).bottom,
        ),
        child: SizedBox(
          height: MediaQuery.sizeOf(context).height * 0.62,
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                child: Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: Text(
                    AppTexts.premiumMushafTranslation,
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                      color: HomePageTheme.inkPrimary,
                    ),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 12, 12, 8),
                child: TextField(
                  controller: _query,
                  onChanged: (_) => setState(() {}),
                  decoration: InputDecoration(
                    hintText: AppTexts.premiumMushafSearchTranslation,
                    prefixIcon: const Icon(Icons.search_rounded),
                  ),
                ),
              ),
              Expanded(
                child: ListView.builder(
                  itemCount: items.length,
                  itemBuilder: (context, index) {
                    final item = items[index];
                    return ListTile(
                      selected: item == widget.current,
                      leading: Icon(
                        item == widget.current
                            ? Icons.check_circle_rounded
                            : Icons.circle_outlined,
                      ),
                      title: Text(widget.labelOf(item)),
                      onTap: () => Navigator.pop(context, item),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
