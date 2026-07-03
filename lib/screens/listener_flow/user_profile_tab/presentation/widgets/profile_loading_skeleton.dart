import 'package:flutter/material.dart';
import 'package:skeletonizer/skeletonizer.dart';
import 'package:liste/screens/listener_flow/user_home_tab/presentation/screens/widgets/home_page_theme.dart';

class ProfileLoadingSkeleton extends StatelessWidget {
  const ProfileLoadingSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    return Skeletonizer(
      child: CustomScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        slivers: [
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Expanded(
                        child: Bone.multiText(
                          lines: 2,
                          style: TextStyle(fontSize: 24),
                        ),
                      ),
                      Bone.circle(size: 40),
                      const SizedBox(width: 8),
                      Bone.circle(size: 40),
                    ],
                  ),
                  const SizedBox(height: 16),
                  _SkeletonCard(
                    child: Column(
                      children: [
                        const Bone.circle(size: 76),
                        const SizedBox(height: 14),
                        Bone.text(words: 2, style: const TextStyle(fontSize: 18)),
                        const SizedBox(height: 8),
                        Bone.text(words: 3, style: const TextStyle(fontSize: 13)),
                        const SizedBox(height: 18),
                        Row(
                          children: List.generate(
                            3,
                            (_) => Expanded(
                              child: Padding(
                                padding: const EdgeInsets.symmetric(horizontal: 4),
                                child: Bone(
                                  borderRadius: BorderRadius.circular(14),
                                  height: 72,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 100),
            sliver: SliverList(
              delegate: SliverChildListDelegate([
                _SkeletonCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Bone.multiText(
                              lines: 2,
                              style: const TextStyle(fontSize: 14),
                            ),
                          ),
                          Bone.circle(size: 44),
                        ],
                      ),
                      const SizedBox(height: 18),
                      Bone(
                        height: 8,
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                Bone.text(words: 2, style: const TextStyle(fontSize: 16)),
                const SizedBox(height: 12),
                _SkeletonCard(
                  child: Column(
                    children: [
                      Row(
                        children: [
                          Bone(
                            width: 52,
                            height: 52,
                            borderRadius: BorderRadius.circular(14),
                          ),
                          const SizedBox(width: 14),
                          const Expanded(
                            child: Bone.multiText(
                              lines: 2,
                              style: TextStyle(fontSize: 14),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 18),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: List.generate(
                          7,
                          (_) => Bone.circle(size: 32),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                Bone.text(words: 2, style: const TextStyle(fontSize: 16)),
                const SizedBox(height: 12),
                _SkeletonCard(
                  child: Row(
                    children: List.generate(
                      3,
                      (_) => Expanded(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 4),
                          child: Bone(
                            height: 96,
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Bone.text(words: 2, style: const TextStyle(fontSize: 16)),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: List.generate(
                    4,
                    (_) => Bone(
                      width: 88,
                      height: 34,
                      borderRadius: BorderRadius.circular(20),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                _SkeletonCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Bone.text(words: 3, style: const TextStyle(fontSize: 16)),
                      const SizedBox(height: 10),
                      Bone.multiText(
                        lines: 2,
                        style: const TextStyle(fontSize: 13),
                      ),
                      const SizedBox(height: 16),
                      Bone(
                        height: 48,
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),
                Bone.text(words: 2, style: const TextStyle(fontSize: 16)),
                const SizedBox(height: 12),
                ...List.generate(
                  2,
                  (_) => Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: _SkeletonCard(
                      child: Row(
                        children: [
                          Bone(
                            width: 56,
                            height: 56,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          const SizedBox(width: 12),
                          const Expanded(
                            child: Bone.multiText(
                              lines: 2,
                              style: TextStyle(fontSize: 14),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ]),
            ),
          ),
        ],
      ),
    );
  }
}

class _SkeletonCard extends StatelessWidget {
  const _SkeletonCard({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: HomePageTheme.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: HomePageTheme.hairline),
      ),
      child: child,
    );
  }
}
