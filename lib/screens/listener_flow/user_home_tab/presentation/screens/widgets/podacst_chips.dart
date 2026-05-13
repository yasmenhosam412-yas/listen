import 'package:flutter/material.dart';
import '../../../../../../core/utils/app_colors.dart';
import '../../../../../../core/utils/app_text_styles.dart';
import '../../../../../../core/utils/enums.dart';

class PodcastChips extends StatefulWidget {
  final ListeningCategory selectedCategory;
  final Function(ListeningCategory) selectCategory;

  const PodcastChips({
    super.key,
    required this.selectedCategory,
    required this.selectCategory,
  });

  @override
  State<PodcastChips> createState() => _PodcastChipsState();
}

class _PodcastChipsState extends State<PodcastChips> {
  final ScrollController _scrollController = ScrollController();
  static const double _chipWidth = 100;
  static const double _spacing = 6;
  bool _initialScrollDone = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_initialScrollDone) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        Future.delayed(const Duration(milliseconds: 50), () {
          _scrollToSelected(initial: true);
          _initialScrollDone = true;
        });
      });
    }
  }

  void _scrollToSelected({bool initial = false}) {
    final index = ListeningCategory.values.indexOf(widget.selectedCategory);
    if (index < 0) return;

    final screenWidth = MediaQuery.of(context).size.width;
    final totalChipWidth = _chipWidth + _spacing;
    final targetOffset =
        index * totalChipWidth - (screenWidth / 2) + (_chipWidth / 2);

    final maxScroll = _scrollController.position.maxScrollExtent;
    final safeOffset = targetOffset.clamp(0.0, maxScroll);

    if (initial) {
      _scrollController.jumpTo(safeOffset);
    } else {
      _scrollController.animateTo(
        safeOffset,
        duration: const Duration(milliseconds: 350),
        curve: Curves.easeInOut,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 50,
      child: ListView.separated(
        controller: _scrollController,
        scrollDirection: Axis.horizontal,
        separatorBuilder: (_, __) => const SizedBox(width: _spacing),
        itemCount: ListeningCategory.values.length,
        itemBuilder: (context, index) {
          final category = ListeningCategory.values[index];
          final isSelected = category == widget.selectedCategory;

          return AnimatedContainer(
            duration: const Duration(milliseconds: 300),
            curve: Curves.easeInOut,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            transform: Matrix4.identity()
              ..scaleByDouble(
                isSelected ? 1.1 : 1.0,
                isSelected ? 1.1 : 1.0,
                1.0,
                1.0,
              ),
            child: ChoiceChip(
              label: Text(
                category.displayName,
                style: AppTextStyles.font14Black.copyWith(
                  color: isSelected ? Colors.white : Colors.black87,
                  fontWeight: FontWeight.w600,
                ),
              ),
              selected: isSelected,
              onSelected: (_) {
                widget.selectCategory(category);
                _scrollToSelected(); // scroll سلس عند اختيار chip جديد
              },
              selectedColor: AppColors.primary,
              showCheckmark: false,
              backgroundColor: Colors.grey[200],
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20),
              ),
              elevation: isSelected ? 6 : 1,
              shadowColor: Colors.black26,
            ),
          );
        },
      ),
    );
  }
}
