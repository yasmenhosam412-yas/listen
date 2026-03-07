import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:liste/core/routes/routes.dart';
import 'package:liste/core/utils/app_texts.dart';

import '../../../data/models/popular_content_model.dart';

class SearchLangRow extends StatelessWidget {
  final bool isEnglish;
  final VoidCallback changeLang;
  final Function(EpisodeModel, Duration,List<EpisodeModel>) onSelectNew;

  const SearchLangRow({
    super.key,
    required this.isEnglish,
    required this.changeLang,
    required this.onSelectNew,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: ElevatedButton.icon(
            onPressed: changeLang,
            icon: const Icon(Icons.language, size: 18),
            label: Text(isEnglish ? "EN" : "AR"),
            style: ElevatedButton.styleFrom(
              elevation: 0,
              backgroundColor: Colors.grey[200],
              foregroundColor: Colors.black87,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            ),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: ElevatedButton.icon(
            onPressed: () {
              context.pushNamed(
                Routes.search,
                extra: {
                  "new": onSelectNew,
                  "lang": isEnglish ? "ENGLISH" : "ARABIC",
                },
              );
            },
            icon: const Icon(Icons.search, size: 18),
            label: Text(AppTexts.search),
            style: ElevatedButton.styleFrom(
              elevation: 0,
              backgroundColor: Colors.grey[200],
              foregroundColor: Colors.black87,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            ),
          ),
        ),
        const SizedBox(width: 12),
      ],
    );
  }
}
