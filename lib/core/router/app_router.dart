import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:hamrokotha/features/owner/presentation/screens/my_listing_screen.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import 'package:hamrokotha/features/auth/presentation/screens/banned_screen.dart';
import 'package:hamrokotha/features/auth/presentation/screens/google_login_screen.dart';
import 'package:hamrokotha/features/auth/presentation/screens/onboarding_screen.dart';
import 'package:hamrokotha/features/auth/providers/auth_provider.dart';
import 'package:hamrokotha/features/home/presentation/screens/agent_application_screen.dart';
import 'package:hamrokotha/features/home/presentation/screens/home_screen.dart';import 'package:hamrokotha/features/home/presentation/screens/my_inquiries_screen.dart';
import 'package:hamrokotha/features/home/presentation/screens/profile_screen.dart';
import 'package:hamrokotha/shared/models/listing_model.dart';
import 'package:hamrokotha/shared/models/user_model.dart';
import 'package:hamrokotha/core/router/app_routes.dart';

import 'package:hamrokotha/features/landing/presentation/screens/landing_screen.dart';
import 'package:hamrokotha/features/owner/presentation/screens/upload_listing_screen.dart';
import 'package:hamrokotha/features/owner/presentation/screens/owner_inquiries_screen.dart';
import 'package:hamrokotha/features/owner/presentation/screens/owner_map_screen.dart';
import 'package:hamrokotha/features/customer/presentation/screens/search_screen.dart';
import 'package:hamrokotha/features/customer/presentation/screens/customer_map_screen.dart';
import 'package:hamrokotha/features/customer/presentation/screens/room_detail_screen.dart';
import 'package:hamrokotha/features/customer/presentation/screens/favourites_screen.dart';
import 'package:hamrokotha/features/customer/presentation/screens/inquire_screen.dart';
import 'package:hamrokotha/features/chat/presentation/screens/chat_list_screen.dart';
import 'package:hamrokotha/features/chat/presentation/screens/chat_thread_screen.dart';
import 'package:hamrokotha/features/settings/presentation/screens/settings_screen.dart';
import 'package:hamrokotha/features/agent/presentation/screens/agent_home_screen.dart';
import 'package:hamrokotha/features/agent/presentation/screens/agent_upload_screen.dart';
import 'package:hamrokotha/features/agent/presentation/screens/agent_listings_screen.dart';
import 'package:hamrokotha/features/agent/presentation/screens/agent_inquiries_screen.dart';
import 'package:hamrokotha/features/agent/presentation/screens/agent_profile_screen.dart';
import 'package:hamrokotha/features/admin/presentation/screens/admin_home_screen.dart';
import 'package:hamrokotha/features/admin/presentation/screens/admin_users_screen.dart';
import 'package:hamrokotha/features/admin/presentation/screens/admin_user_detail_screen.dart';
import 'package:hamrokotha/features/admin/presentation/screens/admin_listings_screen.dart';
import 'package:hamrokotha/features/admin/presentation/screens/admin_inquiries_screen.dart';
import 'package:hamrokotha/features/admin/presentation/screens/admin_ads_screen.dart';
import 'package:hamrokotha/features/admin/presentation/screens/admin_ad_form_screen.dart';
import 'package:hamrokotha/features/admin/presentation/screens/admin_reports_screen.dart';
import 'package:hamrokotha/features/admin/presentation/screens/admin_history_screen.dart';
import 'package:hamrokotha/features/admin/presentation/screens/admin_analytics_screen.dart';
import 'package:hamrokotha/features/agent/presentation/screens/agent_directory_screen.dart';
import 'package:hamrokotha/features/agent/presentation/screens/agent_public_profile_screen.dart';
import 'package:hamrokotha/features/analytics/presentation/owner_analytics_screen.dart';
import 'package:hamrokotha/features/customer/presentation/screens/saved_searches_screen.dart';
import 'package:hamrokotha/features/moderation/presentation/my_reports_screen.dart';
import 'package:hamrokotha/shared/models/ad_model.dart';

part 'app_router.g.dart';

/// Refresh signal for [appRouter].
///
/// Auth/profile changes must re-evaluate `redirect` WITHOUT recreating the
/// [GoRouter] instance. The router used to `watch` the async auth providers
/// directly, so every sign-in / profile-load emission built a brand-new
/// router — and `MaterialApp.router` dropped the current stack and snapped
/// back to [initialLocation] (`/`), which is the sign-in loop. Listening
/// here notifies the same router instead, so navigation state survives.
class _RouterRefreshNotifier extends ChangeNotifier {
  void ping() => notifyListeners();
}

final routerRefreshProvider = Provider<ChangeNotifier>((ref) {
  final notifier = _RouterRefreshNotifier();
  ref.listen(authStateProvider, (_, _) => notifier.ping());
  ref.listen(currentUserProvider, (_, _) => notifier.ping());
  ref.onDispose(notifier.dispose);
  return notifier;
}, name: 'routerRefreshProvider');

/// Destination for a signed-in user based on their loaded profile.
String _roleHome(UserModel user) {
  if (user.isBanned == true) return AppRoutes.banned;
  if (user.isAdmin == true) return AppRoutes.adminHome;
  if (user.isVerifiedAgent == true) return AppRoutes.agentHome;
  return AppRoutes.home;
}

@Riverpod(keepAlive: true)
GoRouter appRouter(Ref ref, String startLocation) {
  // Stable instance: only the refresh listenable is watched, so auth and
  // profile emissions re-run `redirect` on this same router. Live values
  // are read (not watched) inside `redirect`.
  final refresh = ref.watch(routerRefreshProvider);

  return GoRouter(
    // Decided once by the startup bootstrap in main.dart: the first route
    // is already the destination (landing/home/admin/agent/onboarding/
    // banned), so nothing mounts a splash screen or redirects afterward.
    initialLocation: startLocation,
    debugLogDiagnostics: false,
    refreshListenable: refresh,
    redirect: (context, state) {
      final authState = ref.read(authStateProvider);
      if (authState.isLoading) return null;

      final isLoggedIn = authState.value != null;
      final loc = state.matchedLocation;

      final publicRoutes = [
        AppRoutes.landing,
        AppRoutes.login,
        AppRoutes.onboarding,
      ];

      if (!isLoggedIn &&
          !publicRoutes.contains(loc) &&
          !loc.startsWith('/customer/room/')) {
        return AppRoutes.login;
      }

      // Authenticated users with a profile never stay on the entry
      // screens: they go to their role home. While the profile is still
      // loading (or a read transiently fails) the current location is
      // kept so nothing flickers, loops, or misroutes. Users without a
      // profile document are left alone — the post-auth flow already
      // moved them to onboarding, and forcing them back would trap
      // onboarding back-navigation in a login bounce.
      if (isLoggedIn &&
          (loc == AppRoutes.landing || loc == AppRoutes.login)) {
        final profile = ref.read(currentUserProvider);
        if (profile.isLoading || profile.hasError) return null;
        final user = profile.value;
        if (user == null) return null;
        final destination = _roleHome(user);
        return destination == loc ? null : destination;
      }

      final user = ref.read(currentUserProvider).asData?.value;

      // Suspended accounts see only the banned screen (with a sign-out
      // action) until an admin lifts the ban. Writes are already rejected
      // by Firestore rules; this makes the state explicit instead of a
      // series of silent failures.
      if (isLoggedIn && (user?.isBanned ?? false) && loc != AppRoutes.banned) {
        return AppRoutes.banned;
      }

      // Admin screens are never reachable without the superAdmin role.
      // Verified agents land on their own interface; everyone else lands
      // on the shared home. There are no walls between regular
      // capabilities — browsing and posting belong to one account.
      if (isLoggedIn && loc.startsWith('/admin')) {
        if (user == null) return null; // profile still loading — decide later
        if (!user.isAdmin) {
          return user.isVerifiedAgent ? AppRoutes.agentHome : AppRoutes.home;
        }
      }

      // The Agent interface requires an approved application. Unverified
      // visitors (including pending applicants) go to the shared home,
      // where the profile explains their application status.
      if (isLoggedIn && loc.startsWith('/agent')) {
        if (user == null) return null; // profile still loading — decide later
        if (!user.isVerifiedAgent && !user.isAdmin) {
          return AppRoutes.home;
        }
      }

      return null;
    },
    routes: [
      GoRoute(
        path: AppRoutes.landing,
        builder: (_, _) => const LandingScreen(),
      ),
      GoRoute(
        path: AppRoutes.login,
        builder: (_, _) => const GoogleLoginScreen(),
      ),
      GoRoute(
        path: AppRoutes.onboarding,
        builder: (_, _) => const OnboardingScreen(),
      ),
      GoRoute(path: AppRoutes.banned, builder: (_, _) => const BannedScreen()),
      GoRoute(path: AppRoutes.home, builder: (_, _) => const HomeScreen()),
      GoRoute(
        path: AppRoutes.profile,
        builder: (_, _) => const ProfileScreen(),
      ),
      GoRoute(
        path: AppRoutes.myInquiries,
        builder: (_, _) => const MyInquiriesScreen(),
      ),
      GoRoute(
        path: AppRoutes.myReports,
        builder: (_, _) => const MyReportsScreen(),
      ),
      GoRoute(
        path: AppRoutes.savedSearches,
        builder: (_, _) => const SavedSearchesScreen(),
      ),
      GoRoute(
        path: AppRoutes.agents,
        builder: (_, _) => const AgentDirectoryScreen(),
      ),
      GoRoute(
        path: AppRoutes.agentDetail,
        builder: (_, state) =>
            AgentPublicProfileScreen(uid: state.pathParameters['uid']!),
      ),
      GoRoute(
        path: AppRoutes.applyAgent,
        builder: (_, _) => const AgentApplicationScreen(),
      ),
      GoRoute(
        path: AppRoutes.uploadListing,
        builder: (_, state) =>
            UploadListingScreen(listing: state.extra as ListingModel?),
      ),
      GoRoute(
        path: AppRoutes.myListings,
        builder: (_, _) => const MyListingsScreen(),
      ),
      GoRoute(
        path: AppRoutes.ownerInquiries,
        builder: (_, _) => const OwnerInquiriesScreen(),
      ),
      GoRoute(
        path: AppRoutes.ownerMap,
        builder: (_, _) => const OwnerMapScreen(),
      ),
      GoRoute(
        path: AppRoutes.ownerAnalytics,
        builder: (_, _) => const OwnerAnalyticsScreen(),
      ),
      GoRoute(path: AppRoutes.search, builder: (_, _) => const SearchScreen()),
      GoRoute(
        path: AppRoutes.customerMap,
        builder: (_, _) => const CustomerMapScreen(),
      ),
      GoRoute(
        path: AppRoutes.favourites,
        builder: (_, _) => const FavouritesScreen(),
      ),
      GoRoute(
        path: AppRoutes.roomDetail,
        builder: (_, state) =>
            RoomDetailScreen(listingId: state.pathParameters['id']!),
      ),
      GoRoute(
        path: AppRoutes.inquire,
        builder: (_, state) => InquireRouteScreen(
          listingId: state.pathParameters['id']!,
          listing: state.extra is ListingModel
              ? state.extra as ListingModel
              : null,
        ),
      ),
      GoRoute(
        path: AppRoutes.chatList,
        builder: (_, _) => const ChatListScreen(),
      ),
      GoRoute(
        path: AppRoutes.settings,
        builder: (_, _) => const SettingsScreen(),
      ),
      GoRoute(
        path: AppRoutes.chatThread,
        builder: (_, state) =>
            ChatThreadScreen(chatId: state.pathParameters['chatId']!),
      ),
      GoRoute(
        path: AppRoutes.adminHome,
        builder: (_, _) => const AdminHomeScreen(),
      ),
      GoRoute(
        path: AppRoutes.adminUsers,
        builder: (_, _) => const AdminUsersScreen(),
      ),
      GoRoute(
        path: AppRoutes.adminListings,
        builder: (_, _) => const AdminListingsScreen(),
      ),
      GoRoute(
        path: AppRoutes.adminInquiries,
        builder: (_, _) => const AdminInquiriesScreen(),
      ),
      GoRoute(
        path: AppRoutes.adminAds,
        builder: (_, _) => const AdminAdsScreen(),
      ),
      GoRoute(
        path: AppRoutes.adminAdForm,
        builder: (_, state) => AdminAdFormScreen(ad: state.extra as AdModel?),
      ),
      GoRoute(
        path: AppRoutes.adminReports,
        builder: (_, _) => const AdminReportsScreen(),
      ),
      GoRoute(
        path: AppRoutes.adminHistory,
        builder: (_, _) => const AdminHistoryScreen(),
      ),
      GoRoute(
        path: AppRoutes.adminAnalytics,
        builder: (_, _) => const AdminAnalyticsScreen(),
      ),
      GoRoute(
        path: AppRoutes.adminUserDetail,
        builder: (_, state) =>
            AdminUserDetailScreen(uid: state.pathParameters['uid']!),
      ),
      GoRoute(
        path: AppRoutes.agentHome,
        builder: (_, _) => const AgentHomeScreen(),
      ),
      GoRoute(
        path: AppRoutes.agentUpload,
        builder: (_, state) =>
            AgentUploadScreen(listing: state.extra as ListingModel?),
      ),
      GoRoute(
        path: AppRoutes.agentListings,
        builder: (_, _) => const AgentListingsScreen(),
      ),
      GoRoute(
        path: AppRoutes.agentInquiries,
        builder: (_, _) => const AgentInquiriesScreen(),
      ),
      GoRoute(
        path: AppRoutes.agentProfile,
        builder: (_, _) => const AgentProfileScreen(),
      ),
    ],
    errorBuilder: (context, state) => Scaffold(
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(
              Icons.error_outline_rounded,
              size: 48,
              color: Colors.grey,
            ),
            const SizedBox(height: 12),
            Text(
              'Page not found',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 8),
            TextButton(
              onPressed: () => context.go(AppRoutes.landing),
              child: const Text('Go home'),
            ),
          ],
        ),
      ),
    ),
  );
}
