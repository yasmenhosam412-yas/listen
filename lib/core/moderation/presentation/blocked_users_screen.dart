import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:liste/core/moderation/data/moderation_service.dart';
import 'package:liste/core/services/service_locator.dart';
import 'package:liste/core/utils/app_colors.dart';
import 'package:liste/core/utils/app_texts.dart';
import 'package:liste/core/utils/toasts.dart';
import 'package:liste/screens/listener_flow/user_home_tab/presentation/screens/widgets/home_page_theme.dart';

class BlockedUsersScreen extends StatelessWidget {
  const BlockedUsersScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final service = sl<ModerationService>();
    final rtl = Directionality.of(context) == TextDirection.rtl;

    return Scaffold(
      backgroundColor: HomePageTheme.canvas,
      appBar: AppBar(
        backgroundColor: HomePageTheme.surface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        title: Text(
          AppTexts.blockedUsers,
          style: TextStyle(
            fontWeight: FontWeight.w700,
            color: HomePageTheme.inkPrimary,
          ),
        ),
        leading: IconButton(
          onPressed: () => Navigator.of(context).maybePop(),
          icon: Icon(
            rtl ? Icons.arrow_forward_rounded : Icons.arrow_back_rounded,
            color: HomePageTheme.inkPrimary,
          ),
        ),
      ),
      body: StreamBuilder<List<BlockedUserEntry>>(
        stream: service.watchBlockedUsers(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting &&
              !snapshot.hasData) {
            return const Center(
              child: CircularProgressIndicator(color: AppColors.primary2),
            );
          }
          final users = snapshot.data ?? const [];
          if (users.isEmpty) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Text(
                  AppTexts.blockedUsersEmpty,
                  textAlign: TextAlign.center,
                  style: TextStyle(color: HomePageTheme.inkMuted, height: 1.4),
                ),
              ),
            );
          }

          return ListView.separated(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
            itemCount: users.length,
            separatorBuilder: (_, _) => const SizedBox(height: 8),
            itemBuilder: (context, index) {
              final entry = users[index];
              return Container(
                decoration: BoxDecoration(
                  color: HomePageTheme.surface,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: HomePageTheme.hairline),
                ),
                child: ListTile(
                  leading: CircleAvatar(
                    backgroundColor: AppColors.primary2.withValues(alpha: 0.12),
                    backgroundImage: entry.image.isNotEmpty
                        ? CachedNetworkImageProvider(entry.image)
                        : null,
                    child: entry.image.isEmpty
                        ? Icon(Icons.person_rounded, color: AppColors.primary2)
                        : null,
                  ),
                  title: Text(
                    entry.username,
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      color: HomePageTheme.inkPrimary,
                    ),
                  ),
                  trailing: TextButton(
                    onPressed: () async {
                      try {
                        await service.unblockUser(entry.userId);
                        Toasts.displayToast(AppTexts.userUnblockedSuccess);
                      } catch (_) {
                        Toasts.displayToast(AppTexts.unexpectedError);
                      }
                    },
                    child: Text(
                      AppTexts.unblockUser,
                      style: const TextStyle(
                        color: AppColors.primary2,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}
