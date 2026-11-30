import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:hamrokotha/features/customer/providers/customers_providers.dart';
import 'package:hamrokotha/features/customer/providers/room_view_mode_provider.dart';

import 'package:hamrokotha/core/constants/app_colors.dart';
import 'package:hamrokotha/core/constants/app_sizes.dart';
import 'package:hamrokotha/core/constants/listing_options.dart';
import 'package:hamrokotha/core/i18n/localization.dart';
import 'package:hamrokotha/core/router/app_routes.dart';
import 'package:hamrokotha/core/theme/app_decorations.dart';
import 'package:hamrokotha/shared/models/listing_model.dart';
import 'package:hamrokotha/shared/widgets/mk_widgets.dart';
import 'package:hamrokotha/features/auth/providers/auth_provider.dart';
import 'package:hamrokotha/features/home/providers/agent_application_providers.dart';
import 'package:hamrokotha/shared/models/agent_application_model.dart';
import 'package:hamrokotha/features/customer/presentation/widgets/customer_widgets.dart';
import 'package:hamrokotha/features/owner/providers/owner_providers.dart';
import 'package:hamrokotha/features/owner/presentation/widgets/owner_widgets.dart';
import 'package:hamrokotha/features/home/presentation/widgets/home_bottom_nav.dart';
import 'package:hamrokotha/shared/widgets/shimmer_loading.dart';

/// Shared home for every regular user.
///
/// Browsing (search, feed, favourites, map) is identical for all users.
/// Owner capabilities — stats, quick actions, pending inquiries and the
/// my-listings preview — appear as an "owner hub" section whenever the
/// user has listings or pending inquiries; otherwise a compact post-a-room
/// card advertises the capability. No role switching is required for any
/// of it: every account can both browse and post.
class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Intentionally subscription-free: the header, owner hub and feed
    // below each watch only their own inputs, so a favourite toggle,
    // filter edit or profile write rebuilds one section, not the page.
    // `ref` is used for reads (refresh, navigation callbacks) only.
    return Scaffold(
      backgroundColor: AppColors.backgroundSecondary,
      body: SafeArea(
        bottom: false,
        child: RefreshIndicator(
          color: AppColors.primary,
          onRefresh: () async {
            ref.invalidate(activeListingsProvider);
            ref.invalidate(ownerListingsProvider);
            ref.invalidate(pendingInquiryCountProvider);
            ref.invalidate(currentUserProvider);
          },
          child: CustomScrollView(
            slivers: [
              const _HeaderSlivers(),

              // ── Dynamic sponsored ads (Firebase, 'home' placement) ──
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(
                    AppSizes.pagePadding,
                    16,
                    AppSizes.pagePadding,
                    0,
                  ),
                  child: FirebasePromoCarousel(slot: 'home'),
                ),
              ),

              // ── Owner hub (conditional) ──
              const _OwnerHubSlivers(),

              // ── Filter chips + explore feed ──
              const _FeedSlivers(),

              const SliverToBoxAdapter(child: SizedBox(height: 100)),
            ],
          ),
        ),
      ),

      // Post-a-room stays one thumb-tap away everywhere on Home; icon-only
      // deep-blue circle (no label) keeps the hierarchy calm. Map companion
      // stays a quiet white circle.
      floatingActionButton: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Semantics(
            button: true,
            label: 'Post a room for free',
            child: GestureDetector(
              onTap: () => context.push(AppRoutes.uploadListing),
              child: Container(
                width: 56,
                height: 56,
                decoration: BoxDecoration(
                  gradient: AppColors.brandGradient,
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: Colors.white.withValues(alpha: 0.9),
                    width: 2,
                  ),
                  boxShadow: AppSizes.shadowButton,
                ),
                child: const Icon(
                  Icons.add_rounded,
                  size: 30,
                  color: Colors.white,
                ),
              ),
            ),
          ),
          const SizedBox(height: 12),
          FloatingActionButton.small(
            heroTag: 'home_map',
            onPressed: () => context.push(AppRoutes.customerMap),
            tooltip: 'Browse on map',
            backgroundColor: Colors.white,
            foregroundColor: AppColors.primary,
            shape: CircleBorder(side: BorderSide(color: AppColors.border)),
            child: const Icon(Icons.map_rounded),
          ),
        ],
      ),

      bottomNavigationBar: const HomeBottomNav(currentIndex: 0),
    );
  }
}

/// Brand header, greeting and search field.
///
/// Owns this section's only `currentUserProvider` subscription, shared by
/// the avatar, greeting and location — profile writes no longer rebuild
/// the feed or owner hub below.
class _HeaderSlivers extends ConsumerWidget {
  const _HeaderSlivers();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final userAsync = ref.watch(currentUserProvider);
    // Firebase display name as a fallback when the profile document has
    // no name yet — the greeting must never show a generic placeholder
    // for a signed-in user whose name is known to Auth.
    final authName =
        ref.watch(authStateProvider).value?.displayName?.trim() ?? '';
    return SliverMainAxisGroup(
      slivers: [
        // ── Brand header (logo + bell + avatar) ──
        SliverToBoxAdapter(
          child: Container(
            color: Colors.white,
            padding: const EdgeInsets.fromLTRB(
              AppSizes.pagePadding,
              14,
              AppSizes.pagePadding,
              0,
            ),
            child: Row(
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(10),
                  child: Image.asset(
                    'assets/merokotha.png',
                    width: 34,
                    height: 34,
                    fit: BoxFit.cover,
                  ),
                ),
                const SizedBox(width: 9),
                Expanded(
                  child: RichText(
                    text: TextSpan(
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.3,
                      ),
                      children: [
                        TextSpan(
                          text: 'Hamro ',
                          style: TextStyle(color: AppColors.primary),
                        ),
                        TextSpan(
                          text: 'Kotha',
                          style: TextStyle(color: AppColors.accent),
                        ),
                      ],
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                const _AgentEntry(),
                const SizedBox(width: 10),
                userAsync.when(
                  data: (u) => GestureDetector(
                    onTap: () => context.push(AppRoutes.profile),
                    child: Container(
                      padding: const EdgeInsets.all(2),
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(color: AppColors.primary, width: 2),
                      ),
                      child: UserAvatar(
                        name: u?.name ?? 'User',
                        photoUrl: u?.photoUrl,
                        size: 36,
                        backgroundColor: AppColors.primaryLight,
                      ),
                    ),
                  ),
                  loading: () => const SizedBox(width: 42, height: 42),
                  error: (_, _) => const SizedBox.shrink(),
                ),
              ],
            ),
          ),
        ),
        // ── Greeting + search ──
        SliverToBoxAdapter(
          child: Container(
            decoration: AppDecorations.headerBand,
            padding: const EdgeInsets.fromLTRB(
              AppSizes.pagePadding,
              16,
              AppSizes.pagePadding,
              20,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                userAsync.when(
                  data: (u) {
                    final profileName = u?.name.trim() ?? '';
                    final name = profileName.isNotEmpty
                        ? profileName
                        : (authName.isNotEmpty ? authName : 'there');
                    return OwnerGreeting(name: name);
                  },
                  // Neutral skeleton while the profile loads — never a
                  // wrong generic name.
                  loading: () => const ShimmerLoading(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        ShimmerBox(width: 110, height: 12),
                        SizedBox(height: 6),
                        ShimmerBox(width: 150, height: 26),
                      ],
                    ),
                  ),
                  error: (_, _) => const SizedBox.shrink(),
                ),
                const SizedBox(height: 4),
                userAsync.when(
                  data: (u) => Row(
                    children: [
                      const Icon(
                        Icons.location_on_rounded,
                        size: 14,
                        color: AppColors.primary,
                      ),
                      const SizedBox(width: 4),
                      Expanded(
                        child: Text(
                          u?.location ?? 'Kathmandu',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      ),
                    ],
                  ),
                  loading: () => const SizedBox.shrink(),
                  error: (_, _) => const SizedBox.shrink(),
                ),
                const SizedBox(height: 18),
                MkSearchField.readOnly(
                  hint: tr(ref, 'home_search_hint'),
                  onTap: () => context.push(AppRoutes.search),
                  suffix: MkSearchSuffixButton(
                    icon: Icons.tune_rounded,
                    onTap: () => context.push(AppRoutes.search),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

/// Owner hub (stats, quick actions, pending inquiries, listings preview)
/// or the post-a-room CTA when the user has neither.
///
/// Owns the `ownerListingsProvider` and `pendingInquiryCountProvider`
/// subscriptions, so hub updates never rebuild the header or feed.
class _OwnerHubSlivers extends ConsumerWidget {
  const _OwnerHubSlivers();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final myListingsAsync = ref.watch(ownerListingsProvider);
    final pending = ref.watch(pendingInquiryCountProvider).asData?.value ?? 0;
    final myListings = myListingsAsync.asData?.value ?? [];
    final showOwnerHub = myListings.isNotEmpty || pending > 0;

    return SliverMainAxisGroup(
      slivers: [
        if (showOwnerHub) ...[
          const SliverToBoxAdapter(child: SizedBox(height: 20)),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSizes.pagePadding,
              ),
              child: myListingsAsync.when(
                data: (l) => OwnerStatsRow(listings: l),
                loading: () => const _StatsSkeleton(),
                error: (e, _) => MkErrorWidget(
                  message: e.toString(),
                  onRetry: () => ref.invalidate(ownerListingsProvider),
                ),
              ),
            ),
          ),
          const SliverToBoxAdapter(child: SizedBox(height: 24)),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSizes.pagePadding,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  OwnerSectionHeader(title: 'Quick actions'),
                  const SizedBox(height: 12),
                  const OwnerQuickActions(),
                ],
              ),
            ),
          ),
          const SliverToBoxAdapter(child: SizedBox(height: 28)),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSizes.pagePadding,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  OwnerSectionHeader(
                    title: 'Pending inquiries',
                    onSeeAll: () => context.push(AppRoutes.ownerInquiries),
                  ),
                  const SizedBox(height: 12),
                  const OwnerRecentInquiries(),
                ],
              ),
            ),
          ),
          const SliverToBoxAdapter(child: SizedBox(height: 28)),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSizes.pagePadding,
              ),
              child: OwnerSectionHeader(
                title: 'My listings',
                onSeeAll: () => context.push(AppRoutes.myListings),
              ),
            ),
          ),
          const SliverToBoxAdapter(child: SizedBox(height: 12)),
          const _MyListingsPreview(),
        ] else ...[
          const SliverToBoxAdapter(child: SizedBox(height: 20)),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSizes.pagePadding,
              ),
              child: _PostRoomCta(
                onTap: () => context.push(AppRoutes.uploadListing),
              ),
            ),
          ),
        ],
      ],
    );
  }
}

/// Category chips plus the explore feed.
///
/// Subscribes to the feed inputs only — and to the filter via `select`,
/// so edits to unrelated filter fields (price, sorting, …) made on the
/// search screen no longer rebuild the home feed.
class _FeedSlivers extends ConsumerWidget {
  const _FeedSlivers();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final listingsAsync = ref.watch(activeListingsProvider);
    final favIds = ref.watch(favouriteIdsProvider).asData?.value ?? [];
    final isGrid = ref.watch(roomViewModeProvider);
    final selectedL1 = ref.watch(
      searchFilterProvider.select((f) => f.categoryL1Id),
    );

    return SliverMainAxisGroup(
      slivers: [
        // ── Filter chips ──
        SliverToBoxAdapter(
          child: Column(
            children: [
              const SizedBox(height: 16),
              _CategoryChipRow(
                selected: selectedL1,
                onSelect: (id) => ref
                    .read(searchFilterProvider.notifier)
                    .setCategory(categoryL1Id: id),
              ),
              const SizedBox(height: 20),
            ],
          ),
        ),

        // ── Explore feed ──
        listingsAsync.when(
          loading: () =>
              const SliverToBoxAdapter(child: _ListingFeedSkeleton()),
          error: (e, _) => SliverToBoxAdapter(
            child: MkErrorWidget(
              message: e.toString(),
              onRetry: () => ref.invalidate(activeListingsProvider),
            ),
          ),
          data: (allListings) {
            final listings = selectedL1 == null
                ? allListings
                : allListings.where((l) => l.roomType == selectedL1).toList();

            if (listings.isEmpty) {
              return SliverToBoxAdapter(
                child: MkEmptyState(
                  title: 'No rooms found',
                  subtitle: selectedL1 != null
                      ? 'No rooms in this category. Try a different type.'
                      : 'No listings yet. Check back soon.',
                  icon: Icons.house_outlined,
                ),
              );
            }

            return SliverMainAxisGroup(
              slivers: [
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSizes.pagePadding,
                    ),
                    child: RoomSectionHeader(
                      title:
                          '${tr(ref, 'home_explore')} (${listings.length})',
                      actionLabel: tr(ref, 'home_view_all'),
                      onAction: () => context.push(AppRoutes.search),
                      isGrid: isGrid,
                      onToggle: () =>
                          ref.read(roomViewModeProvider.notifier).toggle(),
                    ),
                  ),
                ),
                const SliverToBoxAdapter(child: SizedBox(height: 14)),
                RoomFeedSlivers(
                  listings: listings,
                  isGrid: isGrid,
                  favouriteIds: favIds,
                  onFavourite: (l) =>
                      ref.read(favouriteProvider.notifier).toggle(l),
                  onTap: (l) => context.push(
                    AppRoutes.roomDetail.replaceAll(':id', l.id),
                  ),
                ),
              ],
            );
          },
        ),
      ],
    );
  }
}

/// "Become Agent" entry in the header actions, in place of the old
/// notification bell (inquiries stay reachable via the Home owner hub,
/// My inquiries, and Messages).
///
/// Hidden for verified agents and admins (they have nothing to apply
/// for). Shows an hourglass + "Pending" while an application is under
/// review — both open the existing `/apply-agent` route, which renders
/// the matching status.
class _AgentEntry extends ConsumerWidget {
  const _AgentEntry();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(currentUserProvider).asData?.value;
    if (user == null || user.isVerifiedAgent || user.isAdmin) {
      return const SizedBox.shrink();
    }
    final pending =
        ref.watch(myAgentApplicationProvider).asData?.value?.status ==
        AgentApplicationStatus.pending;
    return GestureDetector(
      onTap: () => context.push(AppRoutes.applyAgent),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          gradient: pending ? null : AppColors.brandGradient,
          color: pending ? AppColors.warning : null,
          borderRadius: BorderRadius.circular(AppSizes.radiusFull),
          boxShadow: const [
            BoxShadow(
              color: Color(0x330757B8),
              blurRadius: 12,
              offset: Offset(0, 4),
            ),
          ],
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              pending ? Icons.hourglass_top_rounded : Icons.badge_outlined,
              size: 16,
              color: Colors.white,
            ),
            const SizedBox(width: 6),
            Text(
              pending ? 'Pending' : 'Become Agent',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w800,
                letterSpacing: 0.1,
                color: Colors.white,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// High-contrast card advertising free posting for users without
/// listings yet. Deep-blue gradient + warm gold FREE badge + white
/// Post pill — elegant, calm, and consistent with the rest of the app.
class _PostRoomCta extends StatelessWidget {
  final VoidCallback onTap;
  const _PostRoomCta({required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Consumer(
      builder: (context, ref, _) => Container(
        decoration: BoxDecoration(
          gradient: AppColors.brandGradient,
          borderRadius: BorderRadius.circular(AppSizes.radiusLg),
          boxShadow: AppSizes.shadowButton,
        ),
        clipBehavior: Clip.antiAlias,
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: onTap,
            splashColor: Colors.white.withValues(alpha: 0.18),
            highlightColor: Colors.white.withValues(alpha: 0.08),
            child: Padding(
              padding: const EdgeInsets.all(AppSizes.cardPadding),
              child: Row(
                children: [
                  Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.2),
                      borderRadius: BorderRadius.circular(AppSizes.radiusMd),
                      border: Border.all(
                        color: Colors.white.withValues(alpha: 0.4),
                      ),
                    ),
                    child: const Icon(
                      Icons.add_home_rounded,
                      color: Colors.white,
                      size: 24,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Flexible(
                              child: Text(
                                tr(ref, 'home_post_room'),
                                style: const TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: -0.2,
                                  color: Colors.white,
                                ),
                              ),
                            ),
                            const SizedBox(width: 6),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: AppColors.gold,
                                borderRadius: BorderRadius.circular(
                                  AppSizes.radiusFull,
                                ),
                              ),
                              child: Text(
                                tr(ref, 'home_free'),
                                style: const TextStyle(
                                  fontSize: 10,
                                  fontWeight: FontWeight.w900,
                                  letterSpacing: 0.6,
                                  color: AppColors.goldDark,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 2),
                        Text(
                          tr(ref, 'home_post_room_sub'),
                          style: TextStyle(
                            fontSize: 12.5,
                            color: Colors.white.withValues(alpha: 0.85),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 12),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 10,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(
                        AppSizes.radiusFull,
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          tr(ref, 'home_post'),
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w800,
                            color: AppColors.primaryDark,
                          ),
                        ),
                        const SizedBox(width: 4),
                        const Icon(
                          Icons.arrow_forward_rounded,
                          size: 16,
                          color: AppColors.primaryDark,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// First 3 own listings with status toggle + delete.
class _MyListingsPreview extends ConsumerWidget {
  const _MyListingsPreview();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final listingsAsync = ref.watch(ownerListingsProvider);
    return listingsAsync.when(
      loading: () => const SliverToBoxAdapter(
        child: Padding(
          padding: EdgeInsets.symmetric(horizontal: AppSizes.pagePadding),
          child: _ListingsSkeleton(),
        ),
      ),
      error: (e, _) => SliverToBoxAdapter(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSizes.pagePadding),
          child: MkErrorWidget(
            message: e.toString(),
            onRetry: () => ref.invalidate(ownerListingsProvider),
          ),
        ),
      ),
      data: (listings) {
        if (listings.isEmpty) {
          return SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSizes.pagePadding,
              ),
              child: MkEmptyState(
                title: 'No listings yet',
                subtitle:
                    'Tap "Add listing" to post your first room and start receiving inquiries.',
                icon: Icons.house_outlined,
                actionLabel: 'Add listing',
                onAction: () => context.push(AppRoutes.uploadListing),
              ),
            ),
          );
        }
        return SliverList(
          delegate: SliverChildBuilderDelegate((context, index) {
            final l = listings[index];
            return Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSizes.pagePadding,
                0,
                AppSizes.pagePadding,
                12,
              ),
              child: OwnerListingCard(
                listing: l,
                onStatusChange: (status) => ref
                    .read(listingStatusProvider.notifier)
                    .toggle(l.id, status),
                onDelete: () => _confirmDelete(context, ref, l),
              ),
            );
          }, childCount: listings.take(3).length),
        );
      },
    );
  }
}

void _confirmDelete(BuildContext context, WidgetRef ref, ListingModel l) {
  showDialog(
    context: context,
    builder: (_) => AlertDialog(
      titlePadding: const EdgeInsets.fromLTRB(24, 24, 24, 8),
      contentPadding: const EdgeInsets.fromLTRB(24, 0, 24, 8),
      title: const Text(
        'Delete listing?',
        style: TextStyle(fontWeight: FontWeight.w700, color: AppColors.grey900),
      ),
      content: Text(
        'Delete "${l.title}"? This cannot be undone.',
        style: const TextStyle(
          fontSize: 14,
          color: AppColors.grey600,
          height: 1.4,
        ),
      ),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppSizes.radiusLg),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text(
            'Cancel',
            style: TextStyle(color: AppColors.grey600),
          ),
        ),
        TextButton(
          onPressed: () {
            Navigator.pop(context);
            ref.read(listingStatusProvider.notifier).delete(l.id);
          },
          child: const Text(
            'Delete',
            style: TextStyle(
              color: AppColors.error,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ],
    ),
  );
}

class _StatsSkeleton extends StatelessWidget {
  const _StatsSkeleton();

  @override
  Widget build(BuildContext context) {
    return ShimmerLoading(
      child: Row(
        children: [
          for (var i = 0; i < 3; i++) ...[
            if (i > 0) const SizedBox(width: 10),
            Expanded(
              child: ShimmerBox(
                height: 96,
                borderRadius: BorderRadius.circular(AppSizes.radiusMd),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _ListingsSkeleton extends StatelessWidget {
  const _ListingsSkeleton();

  @override
  Widget build(BuildContext context) {
    return ShimmerLoading(
      child: Column(
        children: List.generate(
          2,
          (index) => const Padding(
            padding: EdgeInsets.only(bottom: 12),
            child: ShimmerBox(height: 120, width: double.infinity),
          ),
        ),
      ),
    );
  }
}

class _ListingFeedSkeleton extends StatelessWidget {
  const _ListingFeedSkeleton();

  @override
  Widget build(BuildContext context) {
    return ShimmerLoading(
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSizes.pagePadding,
          vertical: 6,
        ),
        child: Column(
          children: List.generate(
            3,
            (_) => Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Container(
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(AppSizes.radiusLg),
                  boxShadow: AppSizes.shadowCard,
                ),
                padding: const EdgeInsets.all(14),
                child: Row(
                  children: [
                    ShimmerBox(
                      height: 120,
                      width: 120,
                      borderRadius: BorderRadius.circular(AppSizes.radiusMd),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          ShimmerBox(
                            height: 15,
                            width: 150,
                            borderRadius: BorderRadius.circular(4),
                          ),
                          const SizedBox(height: 8),
                          ShimmerBox(
                            height: 13,
                            width: 100,
                            borderRadius: BorderRadius.circular(4),
                          ),
                          const SizedBox(height: 8),
                          ShimmerBox(
                            height: 13,
                            width: 70,
                            borderRadius: BorderRadius.circular(4),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _CategoryChipRow extends StatelessWidget {
  final String? selected;
  final ValueChanged<String?> onSelect;

  const _CategoryChipRow({required this.selected, required this.onSelect});

  @override
  Widget build(BuildContext context) {
    return MkChipRow(
      children: [
        MkChip(
          label: 'All',
          selected: selected == null,
          onTap: () => onSelect(null),
        ),
        ...kRoomTypeOptions.map(
          (c) => MkChip(
            label: c.$2,
            selected: selected == c.$1,
            onTap: () => onSelect(selected == c.$1 ? null : c.$1),
          ),
        ),
      ],
    );
  }
}
