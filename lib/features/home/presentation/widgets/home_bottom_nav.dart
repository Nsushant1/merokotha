import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:hamrokotha/core/constants/app_colors.dart';
import 'package:hamrokotha/core/i18n/localization.dart';
import 'package:hamrokotha/core/router/app_routes.dart';
import 'package:hamrokotha/features/chat/providers/chat_providers.dart';
import 'package:hamrokotha/shared/widgets/mk_bottom_nav.dart';

// Index map: 0 = Home, 1 = Saved, 2 = My Listings, 3 = Messages,
// 4 = Profile. Shared by every regular user: browsing and posting are
// capabilities of one account, so a single nav covers both. Posting a
// room stays one tap away via My Listings (+), the Home post card, and
// the upload route.
class HomeBottomNav extends ConsumerWidget {
  final int currentIndex;
  const HomeBottomNav({super.key, required this.currentIndex});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final unread = ref.watch(totalUnreadProvider).asData?.value ?? 0;

    return MkBottomNav(
      currentIndex: currentIndex,
      accentColor: AppColors.primary,
      items: [
        MkBottomNavItem(
          icon: Icons.home_outlined,
          activeIcon: Icons.home_rounded,
          label: tr(ref, 'nav_home'),
        ),
        MkBottomNavItem(
          icon: Icons.favorite_outline_rounded,
          activeIcon: Icons.favorite_rounded,
          label: tr(ref, 'nav_saved'),
        ),
        MkBottomNavItem(
          icon: Icons.house_outlined,
          activeIcon: Icons.house_rounded,
          label: tr(ref, 'nav_listings'),
        ),
        MkBottomNavItem(
          icon: Icons.chat_bubble_outline_rounded,
          activeIcon: Icons.chat_bubble_rounded,
          label: tr(ref, 'nav_messages'),
          badgeCount: unread,
        ),
        MkBottomNavItem(
          icon: Icons.person_outline_rounded,
          activeIcon: Icons.person_rounded,
          label: tr(ref, 'nav_profile'),
        ),
      ],
      // Tab switches replace the stack instead of piling onto it, so the
      // system back button exits the current section instead of walking
      // back through previously visited tabs.
      onTap: (i) {
        switch (i) {
          case 0:
            context.go(AppRoutes.home);
          case 1:
            context.go(AppRoutes.favourites);
          case 2:
            context.go(AppRoutes.myListings);
          case 3:
            context.go(AppRoutes.chatList);
          case 4:
            context.go(AppRoutes.profile);
        }
      },
    );
  }
}
