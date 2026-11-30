import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:hamrokotha/core/constants/app_colors.dart';
import 'package:hamrokotha/core/constants/app_sizes.dart';
import 'package:hamrokotha/core/router/app_routes.dart';
import 'package:hamrokotha/core/theme/app_decorations.dart';
import 'package:hamrokotha/core/utils/formatters.dart';
import 'package:hamrokotha/core/utils/responsive.dart';
import 'package:hamrokotha/features/auth/providers/auth_provider.dart';
import 'package:hamrokotha/features/customer/presentation/widgets/listing_card.dart';
import 'package:hamrokotha/features/customer/presentation/widgets/room_feed.dart';
import 'package:hamrokotha/shared/widgets/firebase_ads_carousel.dart';
import 'package:hamrokotha/features/customer/providers/customers_providers.dart';
import 'package:hamrokotha/features/customer/providers/room_view_mode_provider.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:hamrokotha/shared/models/listing_model.dart';
import 'package:hamrokotha/shared/models/user_model.dart';
import 'package:hamrokotha/shared/widgets/login_sheet.dart';
import 'package:hamrokotha/shared/widgets/shimmer_loading.dart';

/// Shared guest guard for the favourite buttons: signed-out users get the
/// login sheet, everyone else toggles the listing favourite.
void _toggleFavourite(
  BuildContext context,
  WidgetRef ref,
  UserModel? user,
  ListingModel listing,
) {
  if (user == null) {
    showLoginSheet(context);
    return;
  }
  ref.read(favouriteProvider.notifier).toggle(listing);
}

/// Full "More rooms" section for Room Detail, rendered as lazily-built
/// slivers so every relevant listing is shown without an arbitrary cap.
///
/// Splice directly into the detail [CustomScrollView.slivers] — cards are
/// built only when scrolled into view (same lazy pattern as
/// [RoomFeedSlivers]), so the uncapped list stays smooth. Header,
/// spacing, columns and card UI are unchanged from the boxed version.
class MoreRoomsSlivers extends ConsumerWidget {
  final String excludeListingId;

  const MoreRoomsSlivers({super.key, required this.excludeListingId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final similarAsync = ref.watch(similarListingsProvider(excludeListingId));
    final userAsync = ref.watch(currentUserProvider);
    final favIds = ref.watch(favouriteIdsProvider).asData?.value ?? [];
    // Shared with Landing/Home/Search: list is the default everywhere.
    final isGrid = ref.watch(roomViewModeProvider);
    final textTheme = Theme.of(context).textTheme;

    return similarAsync.when(
      loading: () => const SliverToBoxAdapter(child: SizedBox.shrink()),
      error: (_, _) => const SliverToBoxAdapter(child: SizedBox.shrink()),
      data: (listings) {
        if (listings.isEmpty) {
          return const SliverToBoxAdapter(child: SizedBox.shrink());
        }

        final columns = MkBreakpoints.isMobile(context) ? 2 : 3;

        // Related-room ads: one in-feed promo after every 3 listings
        // (after the 3rd, 6th, 9th, …), reusing the shared room/ad
        // splitter so rooms are never dropped, shifted or duplicated.
        // Sorting/filtering happen upstream in `similarListingsProvider`;
        // this only re-slices that result. Never ends with a trailing ad.
        final blocks = buildRoomFeedBlocks(listings, verticalChunkSize: 3);
        final favSet = favIds.toSet();
        var adIndex = 0;

        final contentSlivers = <Widget>[];
        for (final block in blocks) {
          switch (block) {
            case RoomChunkBlock(:final rooms):
              if (rooms.isEmpty) break;
              if (isGrid) {
                contentSlivers.add(
                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(20, 0, 20, 0),
                    sliver: SliverGrid(
                      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: columns,
                        mainAxisSpacing: 14,
                        crossAxisSpacing: 14,
                        childAspectRatio: 0.68,
                      ),
                      delegate: SliverChildBuilderDelegate((ctx, i) {
                        final listing = rooms[i];
                        final isFav = favSet.contains(listing.id);
                        return _RoomGridCard(
                          key: ValueKey('more-grid-${listing.id}'),
                          listing: listing,
                          isFav: isFav,
                          onFavourite: () => _toggleFavourite(
                            context,
                            ref,
                            userAsync.asData?.value,
                            listing,
                          ),
                          onTap: () => context.push(
                            AppRoutes.roomDetail.replaceAll(':id', listing.id),
                          ),
                        );
                      }, childCount: rooms.length),
                    ),
                  ),
                );
              } else {
                contentSlivers.add(
                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(20, 0, 20, 0),
                    sliver: SliverList.separated(
                      itemCount: rooms.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 12),
                      itemBuilder: (ctx, i) {
                        final listing = rooms[i];
                        return ListingRow(
                          key: ValueKey('more-row-${listing.id}'),
                          listing: listing,
                          isFavourited: favSet.contains(listing.id),
                          onFavourite: () => _toggleFavourite(
                            context,
                            ref,
                            userAsync.asData?.value,
                            listing,
                          ),
                          onTap: () => context.push(
                            AppRoutes.roomDetail.replaceAll(':id', listing.id),
                          ),
                        );
                      },
                    ),
                  ),
                );
              }
              contentSlivers.add(
                const SliverToBoxAdapter(child: SizedBox(height: 12)),
              );
            case AdBlock():
              // Stable key per ad position so scrolling/rebuilding never
              // duplicates or swaps ad slots (same pattern as RoomFeedSlivers).
              final key = ValueKey('more-rooms-ad-$adIndex');
              adIndex++;
              contentSlivers.add(
                const SliverToBoxAdapter(child: SizedBox(height: 4)),
              );
              contentSlivers.add(
                SliverToBoxAdapter(
                  key: key,
                  child: const Padding(
                    padding: EdgeInsets.fromLTRB(20, 0, 20, 0),
                    child: FirebaseInFeedPromo(slot: 'home'),
                  ),
                ),
              );
              contentSlivers.add(
                const SliverToBoxAdapter(child: SizedBox(height: 16)),
              );
          }
        }

        return SliverMainAxisGroup(
          slivers: [
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 0),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Expanded(
                      child: Text(
                        'More rooms for you',
                        style: textTheme.titleLarge,
                      ),
                    ),
                    Text('${listings.length} found', style: textTheme.bodySmall),
                  ],
                ),
              ),
            ),
            const SliverToBoxAdapter(child: SizedBox(height: 14)),
            ...contentSlivers,
          ],
        );
      },
    );
  }
}

// ── Responsive grid card — unified card system ───────────────────────────────

class _RoomGridCard extends StatelessWidget {
  final ListingModel listing;
  final bool isFav;
  final VoidCallback onFavourite;
  final VoidCallback onTap;

  const _RoomGridCard({
    super.key,
    required this.listing,
    required this.isFav,
    required this.onFavourite,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final radius = BorderRadius.circular(AppSizes.radiusLg);
    return Material(
      color: Colors.transparent,
      borderRadius: radius,
      child: InkWell(
        onTap: onTap,
        borderRadius: radius,
        child: Container(
          decoration: AppDecorations.card,
          clipBehavior: Clip.hardEdge,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Photo with rounded top corners
              Expanded(
                flex: 5,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    listing.photoUrls.isNotEmpty
                        ? CachedNetworkImage(
                            imageUrl: listing.photoUrls.first,
                            fit: BoxFit.cover,
                            placeholder: (_, _) =>
                                const ShimmerLoading(child: ShimmerBox()),
                            errorWidget: (_, _, _) => _placeholder,
                          )
                        : _placeholder,

                    // Room type badge
                    Positioned(
                      top: 8,
                      left: 8,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(
                            AppSizes.radiusSm,
                          ),
                          border: Border.all(color: AppColors.border, width: 1),
                        ),
                        child: Text(
                          listing.roomTypeLabel,
                          style: textTheme.labelSmall?.copyWith(
                            fontSize: 10,
                            color: AppColors.grey900,
                          ),
                        ),
                      ),
                    ),

                    // Favourite button
                    Positioned(
                      top: 8,
                      right: 8,
                      child: GestureDetector(
                        onTap: onFavourite,
                        child: Container(
                          width: 32,
                          height: 32,
                          decoration: BoxDecoration(
                            color: Colors.white,
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: AppColors.border,
                              width: 1,
                            ),
                            boxShadow: AppSizes.shadowCard,
                          ),
                          child: Icon(
                            isFav
                                ? Icons.favorite_rounded
                                : Icons.favorite_border_rounded,
                            size: 16,
                            color: isFav ? AppColors.error : AppColors.grey400,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              // Info section
              Expanded(
                flex: 4,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            listing.title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: textTheme.titleSmall?.copyWith(fontSize: 14),
                          ),
                          if (listing.address != null) ...[
                            const SizedBox(height: 4),
                            Row(
                              children: [
                                const Icon(
                                  Icons.place_outlined,
                                  size: 12,
                                  color: AppColors.grey400,
                                ),
                                const SizedBox(width: 3),
                                Expanded(
                                  child: Text(
                                    listing.address!,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: textTheme.bodySmall?.copyWith(
                                      fontSize: 11,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ],
                      ),

                      Row(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  Formatters.npr(listing.displayPrice),
                                  style: textTheme.titleSmall?.copyWith(
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                                if (listing.isForRent)
                                  Text(
                                    '/month',
                                    style: textTheme.bodySmall?.copyWith(
                                      fontSize: 11,
                                    ),
                                  ),
                              ],
                            ),
                          ),
                          Container(
                            width: 28,
                            height: 28,
                            decoration: BoxDecoration(
                              color: AppColors.customerPrimary,
                              borderRadius: BorderRadius.circular(
                                AppSizes.radiusSm,
                              ),
                            ),
                            child: const Icon(
                              Icons.arrow_forward_rounded,
                              color: Colors.white,
                              size: 15,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget get _placeholder => Container(
    color: AppColors.surfaceContainer,
    child: const Center(
      child: Icon(Icons.home_outlined, size: 28, color: AppColors.grey200),
    ),
  );
}
