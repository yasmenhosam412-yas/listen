import 'dart:async';
import 'package:flutter/material.dart';
import 'package:liste/core/utils/app_colors.dart';
import 'package:liste/core/utils/app_text_styles.dart';
import 'package:liste/core/utils/app_texts.dart';
import 'package:liste/core/utils/paddings.dart';
import 'package:liste/core/widgets/custom_elevated_button.dart';
import 'package:liste/screens/listener_flow/user_home_tab/data/models/popular_content_model.dart';
import '../../../../../core/utils/enums.dart';

class EnjoyTab extends StatefulWidget {
  final Function(EpisodeModel, Duration) onSelectNew;

  const EnjoyTab({super.key, required this.onSelectNew});

  @override
  State<EnjoyTab> createState() => _EnjoyTabState();
}

class _EnjoyTabState extends State<EnjoyTab>
    with SingleTickerProviderStateMixin {
  Mood? selectedMood;
  final ScrollController _scrollController = ScrollController();
  Timer? _scrollTimer;
  double _scrollDirection = 1;

  @override
  void initState() {
    super.initState();
    _startAutoScroll();
  }

  void _startAutoScroll() {
    const duration = Duration(seconds: 5);
    const delta = 1.0;

    _scrollTimer = Timer.periodic(duration, (timer) {
      if (!_scrollController.hasClients) return;

      final maxScroll = _scrollController.position.maxScrollExtent;
      final minScroll = _scrollController.position.minScrollExtent;
      double newOffset = _scrollController.offset + delta * _scrollDirection;

      if (newOffset >= maxScroll) {
        _scrollDirection = -1;
        newOffset = maxScroll;
      } else if (newOffset <= minScroll) {
        _scrollDirection = 1;
        newOffset = minScroll;
      }

      _scrollController.jumpTo(newOffset);
    });
  }

  @override
  void dispose() {
    _scrollTimer?.cancel();
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        surfaceTintColor: Colors.white,
        backgroundColor: Colors.white,
        elevation: 0,
        title: Text(
          AppTexts.howFeeling,
          style: AppTextStyles.font16Black.copyWith(
            fontSize: 20,
            fontWeight: FontWeight.bold,
          ),
        ),
        centerTitle: true,
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              AppTexts.selectYourMood,
              style: AppTextStyles.font16Black.copyWith(
                fontSize: 18,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 24),

            SizedBox(
              height: 160,
              child: ListView(
                controller: _scrollController,
                padding: EdgeInsets.all(AppPadding.medium),
                scrollDirection: Axis.horizontal,
                physics: const BouncingScrollPhysics(),
                children: [
                  _moodCard(
                    Mood.happy,
                    '😊',
                    AppTexts.happy,
                    Colors.orangeAccent,
                    Colors.deepOrange,
                  ),
                  _moodCard(
                    Mood.relaxed,
                    '😌',
                    AppTexts.relaxed,
                    Colors.lightBlueAccent,
                    Colors.blue,
                  ),
                  _moodCard(
                    Mood.sad,
                    '😔',
                    AppTexts.sad,
                    Colors.purpleAccent,
                    Colors.deepPurple,
                  ),
                  _moodCard(
                    Mood.stressed,
                    '😤',
                    AppTexts.stressed,
                    Colors.redAccent,
                    Colors.red,
                  ),
                  _moodCard(
                    Mood.bored,
                    '😐',
                    AppTexts.bored,
                    Colors.grey,
                    Colors.blueGrey,
                  ),
                ],
              ),
            ),

            SizedBox(height: AppPadding.medium),
            Center(
              child: SizedBox(
                width: double.infinity,
                child: CustomElevatedButton(
                  onPressed: selectedMood == null ? null : _onContinue,
                  text: AppTexts.continuee,
                  backgroundColor: AppColors.primary,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _moodCard(
    Mood mood,
    String emoji,
    String title,
    Color start,
    Color end,
  ) {
    final isSelected = selectedMood == mood;

    return GestureDetector(
      onTap: () => setState(() => selectedMood = mood),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 300),
        margin: const EdgeInsets.only(right: 16),
        width: 120,
        decoration: BoxDecoration(
          gradient: isSelected
              ? LinearGradient(colors: [start.withValues(alpha :  0.8), end])
              : LinearGradient(colors: [Colors.white, Colors.white]),
          borderRadius: BorderRadius.circular(24),
          boxShadow: isSelected
              ? [
                  BoxShadow(
                    color: end.withValues(alpha :  0.4),
                    offset: const Offset(0, 6),
                    blurRadius: 12,
                  ),
                ]
              : [
                  BoxShadow(
                    color: Colors.grey.withValues(alpha :  0.2),
                    offset: const Offset(0, 4),
                    blurRadius: 6,
                  ),
                ],
          border: Border.all(
            color: isSelected ? end : Colors.transparent,
            width: 2,
          ),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(emoji, style: const TextStyle(fontSize: 36)),
            const SizedBox(height: 12),
            Text(
              title,
              textAlign: TextAlign.center,
              style: AppTextStyles.font16Black.copyWith(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: isSelected ? Colors.white : Colors.black87,
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _onContinue() async {

  }
}
