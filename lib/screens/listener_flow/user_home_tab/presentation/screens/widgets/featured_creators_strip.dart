import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:liste/core/utils/app_texts.dart';
import 'package:liste/screens/listener_flow/user_home_tab/presentation/screens/widgets/home_page_theme.dart';
import 'package:liste/screens/listener_flow/user_home_tab/presentation/screens/widgets/home_section_header.dart';

class FeaturedCreatorsStrip extends StatelessWidget {
  const FeaturedCreatorsStrip({
    super.key,
    required this.onOpen,
  });

  final ValueChanged<String> onOpen;

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: FirebaseFirestore.instance
          .collection('users')
          .where('isPremium', isEqualTo: true)
          .limit(12)
          .snapshots(),
      builder: (context, snap) {
        final docs = snap.data?.docs ?? const [];
        final talkers = docs.where((d) {
          final type = (d.data()['type'] ?? '').toString().toLowerCase();
          return type.contains('talk') || type.contains('writer') || type.contains('creator');
        }).toList();
        if (talkers.isEmpty) return const SizedBox.shrink();
        return Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
                child: HomeSectionHeader(title: AppTexts.premiumFeaturedCreators),
              ),
              SizedBox(
                height: 92,
                child: ListView.separated(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  scrollDirection: Axis.horizontal,
                  itemCount: talkers.length,
                  separatorBuilder: (_, __) => const SizedBox(width: 10),
                  itemBuilder: (context, index) {
                    final data = talkers[index].data();
                    final name = (data['username'] ?? '').toString().trim();
                    final image = (data['image'] ?? '').toString();
                    return InkWell(
                      onTap: () => onOpen(talkers[index].id),
                      child: SizedBox(
                        width: 72,
                        child: Column(
                          children: [
                            CircleAvatar(
                              radius: 26,
                              backgroundImage:
                                  image.startsWith('http') ? NetworkImage(image) : null,
                              child: image.startsWith('http')
                                  ? null
                                  : const Icon(Icons.mic_rounded),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              name.isEmpty ? AppTexts.premium : name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                                color: HomePageTheme.inkPrimary,
                              ),
                            ),
                          ],
                        ),
                      ),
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

