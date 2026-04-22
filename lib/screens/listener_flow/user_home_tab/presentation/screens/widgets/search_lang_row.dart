import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:liste/core/routes/routes.dart';
import 'package:liste/core/utils/app_colors.dart';
import 'package:liste/core/utils/app_texts.dart';
import 'package:liste/core/utils/paddings.dart';
import 'package:liste/screens/listener_flow/user_home_tab/presentation/controller/home_bloc.dart';
import 'package:liste/screens/listener_flow/user_home_tab/presentation/controller/home_state.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../data/models/popular_content_model.dart';

class SearchLangRow extends StatefulWidget {
  final bool isEnglish;
  final VoidCallback changeLang;
  final Function(EpisodeModel, Duration, List<EpisodeModel>) onSelectNew;

  const SearchLangRow({
    super.key,
    required this.isEnglish,
    required this.changeLang,
    required this.onSelectNew,
  });

  @override
  State<SearchLangRow> createState() => _SearchLangRowState();
}

class _SearchLangRowState extends State<SearchLangRow>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _animation;
  int _spinCount = 0;

  @override
  void initState() {
    super.initState();
    _loadSpinCount();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    );
    _animation = CurvedAnimation(
      parent: _controller,
      curve: Curves.elasticOut,
    );
  }

  Future<void> _loadSpinCount() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      _spinCount = prefs.getInt('lucky_spin_count') ?? 0;
    });
  }

  Future<void> _incrementSpinCount() async {
    final prefs = await SharedPreferences.getInstance();
    _spinCount++;
    await prefs.setInt('lucky_spin_count', _spinCount);
    setState(() {});
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _spinAndSelect() {
    if (_controller.isAnimating) return;

    HapticFeedback.mediumImpact();
    _controller.forward(from: 0).then((_) {
      _incrementSpinCount();
      final homeState = context.read<HomeBloc>().state;
      final seriesList = homeState.popularContentModel?.podcastSeries ?? [];

      if (seriesList.isNotEmpty) {
        final randomSeries = seriesList[Random().nextInt(seriesList.length)];
        if (randomSeries.episodes.isNotEmpty) {
          final firstEpisode = randomSeries.episodes.first;
          final representative = EpisodeModel(
            uuid: randomSeries.uuid,
            title: randomSeries.name,
            description: randomSeries.description,
            mediaUrl: firstEpisode.mediaUrl,
            imageUrl: randomSeries.imageUrl,
            userId: firstEpisode.userId ?? randomSeries.uuid,
            rating: randomSeries.avgRating,
          );

          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text("✨ Lucky Spin selected: ${representative.title}"),
              behavior: SnackBarBehavior.floating,
              backgroundColor: AppColors.primary2,
              duration: const Duration(seconds: 2),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
            ),
          );

          widget.onSelectNew(
            representative,
            Duration.zero,
            randomSeries.episodes,
          );
        }
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    String badgeTitle = "Novice";
    IconData badgeIcon = Icons.stars_outlined;
    Color badgeColor = Colors.grey;

    if (_spinCount >= 50) {
      badgeTitle = "Spin Legend";
      badgeIcon = Icons.workspace_premium;
      badgeColor = AppColors.redBlood;
    } else if (_spinCount >= 20) {
      badgeTitle = "Spin Master";
      badgeIcon = Icons.military_tech;
      badgeColor = AppColors.primary2;
    } else if (_spinCount >= 5) {
      badgeTitle = "Lucky Star";
      badgeIcon = Icons.auto_awesome;
      badgeColor = AppColors.amber;
    }

    return Container(
      height: 70,
      margin: const EdgeInsets.symmetric(vertical: 8),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(AppPadding.medium),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.06),
            blurRadius: 20,
            offset: const Offset(0, 8),
          ),
        ],
        border: Border.all(color: Colors.grey.shade100, width: 1.5),
      ),
      child: Row(
        children: [
          const SizedBox(width: 20),
          Expanded(
            child: InkWell(
              onTap: () {
                context.pushNamed(
                  Routes.search,
                  extra: {
                    "new": widget.onSelectNew,
                    "lang": widget.isEnglish ? "ENGLISH" : "ARABIC",
                  },
                );
              },
              child: Row(
                children: [
                  const Icon(Icons.search_rounded, color: AppColors.primary, size: 28),
                  const SizedBox(width: 12),
                  Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        AppTexts.search,
                        style: const TextStyle(
                          color: Colors.black87,
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      if (_spinCount > 0)
                        Text(
                          "$badgeTitle • $_spinCount Spins",
                          style: TextStyle(
                            color: badgeColor,
                            fontSize: 10,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 16),
            child: VerticalDivider(
              color: Colors.grey.shade200,
              thickness: 1.5,
              width: 20,
            ),
          ),
          Padding(
            padding: const EdgeInsets.only(right: 8),
            child: GestureDetector(
              onTap: _spinAndSelect,
              child: Stack(
                alignment: Alignment.topRight,
                children: [
                  RotationTransition(
                    turns: _animation,
                    child: Container(
                      height: 52,
                      width: 52,
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: [
                            AppColors.amber,
                            AppColors.amberTwo,
                          ],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                        shape: BoxShape.circle,
                        boxShadow: [
                          BoxShadow(
                            color: AppColors.amber.withOpacity(0.4),
                            blurRadius: 10,
                            offset: const Offset(0, 4),
                          ),
                        ],
                      ),
                      child: const Icon(
                        Icons.auto_awesome,
                        color: Colors.white,
                        size: 28,
                      ),
                    ),
                  ),
                  if (_spinCount >= 5)
                    Container(
                      padding: const EdgeInsets.all(4),
                      decoration: BoxDecoration(
                        color: badgeColor,
                        shape: BoxShape.circle,
                        border: Border.all(color: Colors.white, width: 2),
                      ),
                      child: Icon(
                        badgeIcon,
                        color: Colors.white,
                        size: 10,
                      ),
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
