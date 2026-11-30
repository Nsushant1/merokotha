import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:hamrokotha/core/constants/app_colors.dart';
import 'package:hamrokotha/core/constants/app_sizes.dart';
import 'package:hamrokotha/core/router/app_routes.dart';
import 'package:hamrokotha/features/customer/presentation/widgets/customer_widgets.dart';
import 'package:hamrokotha/features/home/presentation/widgets/home_bottom_nav.dart';
import 'package:hamrokotha/features/customer/providers/customers_providers.dart';
import 'package:hamrokotha/shared/widgets/mk_widgets.dart';
import 'package:hamrokotha/shared/widgets/shimmer_loading.dart';

/// Saved properties list matching design.jpeg list rows:
/// dense horizontal rows with red/blue badges + red prices.
class FavouritesScreen extends ConsumerWidget {
  const FavouritesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final favListingsAsync = ref.watch(favouriteListingsProvider);
    final favIds = ref.watch(favouriteIdsProvider).asData?.value ?? [];

    return Scaffold(
      backgroundColor: AppColors.backgroundSecondary,
      appBar: const MkAppBar(title: 'Saved Properties'),
      body: favListingsAsync.when(
        loading: () => ShimmerLoading(
          child: ListView.separated(
            padding: const EdgeInsets.all(AppSizes.pagePadding),
            physics: const NeverScrollableScrollPhysics(),
            itemCount: 5,
            separatorBuilder: (_, _) => const SizedBox(height: 12),
            itemBuilder: (_, _) => Container(
              height: 148,
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(AppSizes.radiusLg),
                border: Border.all(color: AppColors.border),
              ),
              child: const Row(
                children: [
                  ShimmerBox(width: 120, height: 120),
                  SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        ShimmerBox(height: 14, width: 140),
                        SizedBox(height: 8),
                        ShimmerBox(height: 12, width: 90),
                        SizedBox(height: 8),
                        ShimmerBox(height: 13, width: 70),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        error: (e, _) => MkErrorWidget(
          message: e.toString(),
          onRetry: () => ref.invalidate(favouriteListingsProvider),
        ),
        data: (listings) {
          if (listings.isEmpty) {
            return MkEmptyState(
              title: 'No saved places yet',
              subtitle:
                  'Tap the heart on any listing to save it here for later',
              icon: Icons.favorite_outline_rounded,
              actionLabel: 'Browse rooms',
              onAction: () => context.go(AppRoutes.home),
            );
          }

          // Count header lives outside the list (a previous revision
          // smuggled it in as list item 0, breaking semantics order and
          // scroll restoration).
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 12),
                child: Text(
                  '${listings.length} saved ${listings.length == 1 ? 'place' : 'places'}',
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textSecondary,
                  ),
                ),
              ),
              Expanded(
                child: ListView.separated(
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 100),
                  itemCount: listings.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 12),
                  itemBuilder: (_, i) {
                    final l = listings[i];
                    return ListingRow(
                      listing: l,
                      isFavourited: favIds.contains(l.id),
                      onFavourite: () =>
                          ref.read(favouriteProvider.notifier).toggle(l),
                      onTap: () => context.push(
                        AppRoutes.roomDetail.replaceAll(':id', l.id),
                      ),
                    );
                  },
                ),
              ),
            ],
          );
        },
      ),
      bottomNavigationBar: const HomeBottomNav(currentIndex: 1),
    );
  }
}
