import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:liste/core/moderation/data/moderation_service.dart';
import 'package:liste/core/services/service_locator.dart';
import 'package:liste/core/session/app_session_reset.dart';
import 'package:liste/core/utils/app_texts.dart';
import 'package:liste/core/utils/toasts.dart';
import 'package:liste/screens/auth/data/datasource/remote/apple_sign_in_client.dart';
import 'package:liste/screens/auth/data/helpers/apple_firebase_reauth.dart';
import '../../../../../core/routes/routes.dart';
import '../../../../../core/utils/app_text_styles.dart';

class AccountActions extends StatelessWidget {
  const AccountActions({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: Colors.grey.shade100),
      ),
      child: Column(
        children: [
          _buildActionTile(
            icon: Icons.logout_rounded,
            title: AppTexts.logout,
            color: Colors.redAccent,
            onTap: () => _showLogoutDialog(context),
          ),
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 16),
            child: Divider(height: 1),
          ),
          _buildActionTile(
            icon: Icons.delete_forever_rounded,
            title: AppTexts.deleteAccount,
            color: Colors.grey.shade600,
            onTap: () => _showDeleteAccountDialog(context),
          ),
        ],
      ),
    );
  }

  Widget _buildActionTile({
    required IconData icon,
    required String title,
    required Color color,
    required VoidCallback onTap,
  }) {
    return ListTile(
      onTap: onTap,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      leading: Container(
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.1),
          shape: BoxShape.circle,
        ),
        child: Icon(icon, color: color, size: 20),
      ),
      title: Text(
        title,
        style: AppTextStyles.font14Black.copyWith(
          fontWeight: FontWeight.bold,
          color: color.withValues(alpha: 0.8),
        ),
      ),
      trailing: const Icon(
        Icons.chevron_right_rounded,
        color: Colors.grey,
        size: 20,
      ),
    );
  }

  void _showLogoutDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        title: Text(
          AppTexts.logout,
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        content: Text(AppTexts.confirmLogoutMessage),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: Text(
              AppTexts.cancel,
              style: const TextStyle(color: Colors.grey),
            ),
          ),
          Container(
            margin: const EdgeInsets.only(right: 8),
            child: ElevatedButton(
              onPressed: () async {
                await AppSessionReset.logout(context);
                if (context.mounted) {
                  Navigator.pop(dialogContext);
                  context.go(Routes.login);
                }
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.redAccent,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                elevation: 0,
              ),
              child: Text(
                AppTexts.yes,
                style: const TextStyle(color: Colors.white),
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _showDeleteAccountDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        title: Text(
          AppTexts.deleteAccount,
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        content: Text(AppTexts.deleteAccountFullMessage),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: Text(
              AppTexts.cancel,
              style: const TextStyle(color: Colors.grey),
            ),
          ),
          ElevatedButton(
            onPressed: () async {
              Navigator.pop(dialogContext);
              try {
                final user = FirebaseAuth.instance.currentUser;
                if (user != null && userHasAppleProvider(user)) {
                  await revokeAppleTokenIfNeeded(
                    user: user,
                    appleSignInClient: sl<AppleSignInClient>(),
                  );
                }
                await sl<ModerationService>().deleteAccountCompletely();
              } on ModerationException catch (e) {
                if (e.code == 'cancelled') return;
                if (context.mounted) {
                  Toasts.displayToast(AppTexts.accountDeletionFailed);
                }
                return;
              } catch (e) {
                if (isAppleAuthorizationCanceled(e)) return;
                if (context.mounted) {
                  Toasts.displayToast(AppTexts.accountDeletionFailed);
                }
                return;
              }
              if (!context.mounted) return;
              AppSessionReset.dispatchBlocResets(context);
              await AppSessionReset.clearLocalCaches();
              if (!context.mounted) return;
              context.go(Routes.login);
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.redAccent,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            child: Text(
              AppTexts.yes,
              style: const TextStyle(color: Colors.white),
            ),
          ),
        ],
      ),
    );
  }
}
