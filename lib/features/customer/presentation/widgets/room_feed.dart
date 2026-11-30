import 'package:flutter/material.dart';
import 'package:hamrokotha/core/constants/app_colors.dart';
import 'package:hamrokotha/core/constants/app_sizes.dart';
import 'package:hamrokotha/core/utils/responsive.dart';
import 'package:hamrokotha/features/landing/presentation/widgets/landing_toggle_view.dart';
import 'package:hamrokotha/shared/models/listing_model.dart';
import 'package:hamrokotha/shared/widgets/firebase_ads_carousel.dart';

import 'listing_card.dart';

// ── Block model (pure, testable) ────────────────────────────────────────────

/// One unit of the repeating room/ad pattern:
///
/// - list mode: 3 rows → ad → repeat.
/// - grid mode: 4 cards (two full 2-column rows) → ad → repeat.
/// Everything scrolls vertically; there is no horizontal swipe row.
sealed class RoomFeedBlock {
  const RoomFeedBlock();
}

/// Up to [verticalChunkSize] rooms rendered vertically
/// (list rows or grid cards).
class RoomChunkBlock extends RoomFeedBlock {
  final List<ListingModel> rooms;
  const RoomChunkBlock(this.rooms);
}

/// Scrolling ad banner ([PromoBannerCarousel]).
class AdBlock extends RoomFeedBlock {
  const AdBlock();
}

/// Splits [listings] into the repeating chunk / ad pattern without
/// dropping or duplicating rooms. Ads consume no rooms (they never take a
/// slot from the listing sequence) and are only emitted when more rooms
/// remain, so the feed never ends with a trailing ad.
///
/// [verticalChunkSize] is layout-driven, not a content limit:
/// - 3 in list mode — one ad after every 3 room rows;
/// - 4 in grid mode — one ad after every 4 cards, i.e. always after two
///   complete 2-column rows, never mid-row.
///
/// Filtering, sorting and pagination all happen upstream on the plain
/// room list; this function only re-slices that result, so ads can never
/// shift, hide or duplicate a listing.
List<RoomFeedBlock> buildRoomFeedBlocks(
  List<ListingModel> listings, {
  int verticalChunkSize = 3,
}) {
  final blocks = <RoomFeedBlock>[];
  final chunk = verticalChunkSize <= 0 ? 3 : verticalChunkSize;
  var i = 0;
  while (i < listings.length) {
    final end = (i + chunk).clamp(0, listings.length);
    blocks.add(RoomChunkBlock(listings.sublist(i, end)));
    i = end;
    // Ad after every three content items — never trailing.
    if (i < listings.length) blocks.add(const AdBlock());
  }
  return blocks;
}

// ── Section header with manual toggle ───────────────────────────────────────

/// Room-listing section header: title left, optional "View All" action,
/// manual list/grid toggle on the side — same [LandingToggleView] design
/// and behavior as the Landing Screen. The toggle never auto-switches;
/// [isGrid] clearly drives the icon + semantics.
class RoomSectionHeader extends StatelessWidget {
  final String title;
  final TextStyle? titleStyle;
  final String? actionLabel;
  final VoidCallback? onAction;
  final bool isGrid;
  final VoidCallback onToggle;

  const RoomSectionHeader({
    super.key,
    required this.title,
    required this.isGrid,
    required this.onToggle,
    this.titleStyle,
    this.actionLabel,
    this.onAction,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Expanded(
          child: Text(
            title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style:
                titleStyle ??
                const TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.3,
                  height: 1.3,
                  color: AppColors.textPrimary,
                ),
          ),
        ),
        if (actionLabel != null && onAction != null) ...[
          TextButton.icon(
            onPressed: onAction,
            style: TextButton.styleFrom(
              minimumSize: const Size(48, 48),
              padding: const EdgeInsets.symmetric(horizontal: 8),
              tapTargetSize: MaterialTapTargetSize.padded,
            ),
            icon: const Icon(Icons.arrow_forward_rounded, size: 16),
            label: Text(
              actionLabel!,
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          const SizedBox(width: 4),
        ],
        Semantics(
          label: isGrid ? 'Grid view active' : 'List view active',
          button: true,
          child: LandingToggleView(isGrid: isGrid, onToggle: onToggle),
        ),
      ],
    );
  }
}

// ── Feed slivers (single shared implementation) ─────────────────────────────

/// Shared repeating room/ad feed for Customer Home and Search Results.
///
/// Consumes [listings] once (no extra API calls); favourites, loading,
/// error, empty, and detail navigation stay in the calling screen.
/// Vertical chunks respect [isGrid] (rows vs 2/3-col cards); the
/// horizontal grid and ad banners are identical in both modes.
class RoomFeedSlivers extends StatelessWidget {
  final List<ListingModel> listings;
  final bool isGrid;
  final List<String> favouriteIds;
  final void Function(ListingModel) onFavourite;
  final void Function(ListingModel) onTap;

  const RoomFeedSlivers({
    super.key,
    required this.listings,
    required this.isGrid,
    required this.favouriteIds,
    required this.onFavourite,
    required this.onTap,
  });

  int _gridColumns(BuildContext context) {
    if (MkBreakpoints.isDesktop(context)) return 3;
    if (MkBreakpoints.isTablet(context)) return 2;
    return 2;
  }

  @override
  Widget build(BuildContext context) {
    // List rows take an ad every 3 rooms; grid cards every 4 so an ad
    // always follows two complete rows — both via the same shared
    // splitter, so home, search and landing stay in sync.
    final blocks = buildRoomFeedBlocks(
      listings,
      verticalChunkSize: isGrid ? 4 : 3,
    );
    // O(1) favourite lookups per card (was O(n) List.contains per card).
    final favSet = favouriteIds.toSet();
    final slivers = <Widget>[];

    for (final block in blocks) {
      switch (block) {
        case RoomChunkBlock(:final rooms):
          if (rooms.isEmpty) break;
          if (isGrid) {
            slivers.add(
              SliverPadding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSizes.pagePadding,
                ),
                sliver: SliverGrid(
                  gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: _gridColumns(context),
                    mainAxisSpacing: 12,
                    crossAxisSpacing: 12,
                    // ListingCard is taller than LandingGridCard (132px photo
                    // + full body), so cells need extra height — 0.72 clipped
                    // ~6px off the card bottom.
                    childAspectRatio: 0.66,
                  ),
                  delegate: SliverChildBuilderDelegate((ctx, i) {
                    final l = rooms[i];
                    return ListingCard(
                      key: ValueKey('grid-${l.id}'),
                      listing: l,
                      isFavourited: favSet.contains(l.id),
                      onFavourite: () => onFavourite(l),
                      onTap: () => onTap(l),
                    );
                  }, childCount: rooms.length),
                ),
              ),
            );
          } else {
            slivers.add(
              SliverPadding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSizes.pagePadding,
                ),
                sliver: SliverList.separated(
                  itemCount: rooms.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 12),
                  itemBuilder: (_, i) {
                    final l = rooms[i];
                    return ListingRow(
                      key: ValueKey('row-${l.id}'),
                      listing: l,
                      isFavourited: favSet.contains(l.id),
                      onFavourite: () => onFavourite(l),
                      onTap: () => onTap(l),
                    );
                  },
                ),
              ),
            );
          }
          slivers.add(const SliverToBoxAdapter(child: SizedBox(height: 12)));
        case AdBlock():
          slivers.add(const SliverToBoxAdapter(child: SizedBox(height: 4)));
          slivers.add(
            const SliverToBoxAdapter(
              child: Padding(
                padding: EdgeInsets.symmetric(horizontal: AppSizes.pagePadding),
                // In-feed slots prefer active Firebase ads, falling back to
                // the bundled designs when none are live.
                child: FirebaseInFeedPromo(slot: 'home'),
              ),
            ),
          );
          slivers.add(const SliverToBoxAdapter(child: SizedBox(height: 16)));
      }
    }

    return SliverMainAxisGroup(slivers: slivers);
  }
}
