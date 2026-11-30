import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:hamrokotha/core/constants/app_colors.dart';
import 'package:hamrokotha/core/constants/app_sizes.dart';
import 'package:hamrokotha/core/i18n/localization.dart';
import 'package:hamrokotha/core/router/app_routes.dart';
import 'package:hamrokotha/features/auth/providers/pending_inquiry_provider.dart';
import 'package:hamrokotha/features/customer/providers/room_view_mode_provider.dart';
import 'package:hamrokotha/features/notification/notification_providers.dart';
import 'package:hamrokotha/shared/widgets/mk_app_bar.dart';
import 'package:hamrokotha/shared/widgets/profile_section.dart';

/// App settings. Every row performs its real action — account info opens the
/// editable profile, sign-out ends the session, the push switch registers /
/// unregisters this device's FCM token, language persists to the user
/// document, and room view drives every listing feed. Unsupported items
/// (account deletion, theme, hosted legal pages) are deliberately absent.
class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  Future<void> _signOut(BuildContext context, WidgetRef ref) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: Text(tr(ref, 'settings_sign_out')),
        content: Text(tr(ref, 'settings_sign_out_confirm')),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppSizes.radiusLg),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(tr(ref, 'common_cancel')),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(
              tr(ref, 'settings_sign_out'),
              style: const TextStyle(color: AppColors.error),
            ),
          ),
        ],
      ),
    );
    if (confirm != true || !context.mounted) return;
    await signOutAndClearSession(ref);
    if (context.mounted) context.go(AppRoutes.login);
  }

  void _openAccountInfo(BuildContext context) {
    // The profile screen is the account editor (name, phone, photo).
    if (context.canPop()) {
      context.pop();
    } else {
      context.go(AppRoutes.profile);
    }
  }

  void _openAbout(BuildContext context, WidgetRef ref) {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => Padding(
        padding: EdgeInsets.fromLTRB(
          20,
          12,
          20,
          MediaQuery.of(context).viewInsets.bottom + 20,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: AppColors.border,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 12),
            Text(
              tr(ref, 'settings_about'),
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w800,
                color: AppColors.grey900,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              tr(ref, 'settings_about_body'),
              style: const TextStyle(
                fontSize: 14,
                height: 1.5,
                color: AppColors.grey600,
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Text(
                  tr(ref, 'settings_version'),
                  style: const TextStyle(
                    fontSize: 13,
                    color: AppColors.grey600,
                  ),
                ),
                const Spacer(),
                // Matches pubspec.yaml version; kept in sync with the
                // version row on the profile screen.
                const Text(
                  '1.0.0',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: AppColors.grey900,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              child: TextButton(
                onPressed: () => Navigator.pop(context),
                child: Text(tr(ref, 'common_close')),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final pushEnabled = ref.watch(pushNotificationsProvider);
    final localeCode = ref.watch(localeProvider);
    final isGrid = ref.watch(roomViewModeProvider);

    return Scaffold(
      backgroundColor: AppColors.backgroundSecondary,
      // Explicit leading (instead of MkAppBar's default back button) so a
      // deep-linked /settings with an empty stack still has a way back.
      appBar: MkAppBar(
        title: tr(ref, 'settings_title'),
        leading: Padding(
          padding: const EdgeInsets.only(left: 12),
          child: MkCircleButton(
            icon: Icons.arrow_back_ios_new_rounded,
            tooltip: 'Back',
            onTap: () {
              if (context.canPop()) {
                context.pop();
              } else {
                context.go(AppRoutes.profile);
              }
            },
          ),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(AppSizes.pagePadding),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ProfileSectionCard(
              title: tr(ref, 'settings_account'),
              children: [
                ProfileSettingsTile(
                  icon: Icons.person_outline_rounded,
                  label: tr(ref, 'settings_account_info'),
                  trailing: const Icon(
                    Icons.chevron_right_rounded,
                    color: AppColors.grey400,
                  ),
                  onTap: () => _openAccountInfo(context),
                ),
                const ProfileDivider(),
                ProfileSettingsTile(
                  icon: Icons.logout_rounded,
                  label: tr(ref, 'settings_sign_out'),
                  trailing: const Icon(
                    Icons.chevron_right_rounded,
                    color: AppColors.grey400,
                  ),
                  onTap: () => _signOut(context, ref),
                ),
              ],
            ),
            const SizedBox(height: 16),
            ProfileSectionCard(
              title: tr(ref, 'settings_notifications'),
              children: [
                ProfileSettingsTile(
                  icon: Icons.notifications_outlined,
                  label: tr(ref, 'settings_push'),
                  trailing: Switch(
                    value: pushEnabled,
                    onChanged: (v) => ref
                        .read(pushNotificationsProvider.notifier)
                        .setEnabled(v),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            ProfileSectionCard(
              title: tr(ref, 'settings_preferences'),
              children: [
                ProfileSettingsTile(
                  icon: Icons.language_rounded,
                  label: tr(ref, 'settings_language'),
                  trailing: SegmentedButton<String>(
                    style: SegmentedButton.styleFrom(
                      visualDensity: VisualDensity.compact,
                    ),
                    segments: const [
                      ButtonSegment(value: 'en', label: Text('EN')),
                      ButtonSegment(value: 'ne', label: Text('ने')),
                    ],
                    selected: {localeCode},
                    onSelectionChanged: (s) =>
                        ref.read(localeProvider.notifier).setLocale(s.first),
                  ),
                ),
                const ProfileDivider(),
                ProfileSettingsTile(
                  icon: Icons.view_list_rounded,
                  label: tr(ref, 'settings_room_view'),
                  trailing: SegmentedButton<bool>(
                    style: SegmentedButton.styleFrom(
                      visualDensity: VisualDensity.compact,
                    ),
                    segments: [
                      ButtonSegment(
                        value: false,
                        label: Text(tr(ref, 'settings_list')),
                      ),
                      ButtonSegment(
                        value: true,
                        label: Text(tr(ref, 'settings_grid')),
                      ),
                    ],
                    selected: {isGrid},
                    onSelectionChanged: (s) => ref
                        .read(roomViewModeProvider.notifier)
                        .setGrid(s.first),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            ProfileSectionCard(
              title: tr(ref, 'settings_support'),
              children: [
                ProfileSettingsTile(
                  icon: Icons.info_outline_rounded,
                  label: tr(ref, 'settings_about'),
                  trailing: const Icon(
                    Icons.chevron_right_rounded,
                    color: AppColors.grey400,
                  ),
                  onTap: () => _openAbout(context, ref),
                ),
              ],
            ),
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }
}
