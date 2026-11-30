import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:share_plus/share_plus.dart';
import 'package:hamrokotha/core/constants/app_colors.dart';
import 'package:hamrokotha/core/constants/app_sizes.dart';
import 'package:hamrokotha/core/router/app_routes.dart';
import 'package:hamrokotha/core/utils/formatters.dart';
import 'package:hamrokotha/features/auth/providers/pending_inquiry_provider.dart';
import 'package:hamrokotha/shared/models/listing_model.dart';
import 'package:hamrokotha/shared/widgets/login_sheet.dart';
import 'package:hamrokotha/shared/widgets/mk_button.dart';

class RoomBottomCTA extends ConsumerWidget {
  final ListingModel listing;
  final AsyncValue userAsync;

  const RoomBottomCTA({
    super.key,
    required this.listing,
    required this.userAsync,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) => Container(
    padding: EdgeInsets.fromLTRB(
      AppSizes.pagePadding,
      AppSizes.md,
      AppSizes.pagePadding,
      MediaQuery.of(context).padding.bottom + AppSizes.md,
    ),
    decoration: BoxDecoration(
      color: Colors.white,
      border: const Border(top: BorderSide(color: AppColors.border)),
      boxShadow: AppSizes.shadowRaised,
    ),
    child: Row(
      children: [
        Semantics(
          button: true,
          label: 'Share this listing',
          child: Tooltip(
            message: 'Share this listing',
            child: Material(
              color: Colors.white,
              borderRadius: BorderRadius.circular(AppSizes.radiusMd),
              child: InkWell(
                borderRadius: BorderRadius.circular(AppSizes.radiusMd),
                onTap: () {
                  final price = Formatters.amount(listing.displayPrice);
                  final address = listing.address ?? '';
                  final isSale = listing.isForSale;
                  Share.share(
                    'Check out this ${listing.roomTypeLabel} on HamroKotha: '
                    '${listing.title} - Rs. $price${isSale ? '' : '/mo'}'
                    '${address.isNotEmpty ? ' at $address' : ''}',
                  );
                },
                child: Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    border: Border.all(color: AppColors.border),
                    borderRadius: BorderRadius.circular(AppSizes.radiusMd),
                  ),
                  child: const Icon(
                    Icons.share_outlined,
                    size: 20,
                    color: AppColors.textPrimary,
                  ),
                ),
              ),
            ),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: MkButton(
            label: listing.isAgentListed ? 'Message agent' : 'Message owner',
            height: 48,
            prefixIcon: Icons.message_outlined,
            variant: MkButtonVariant.primary,
            onPressed: () {
              final me = userAsync.asData?.value;
              if (me == null) {
                // Remember the room so post-sign-in can resume straight
                // into its inquiry flow instead of losing the selection.
                ref.read(pendingInquiryProvider.notifier).set(listing);
                showLoginSheet(context);
                return;
              }
              if (listing.isOwnedBy(me.id)) {
                ScaffoldMessenger.of(context)
                  ..hideCurrentSnackBar()
                  ..showSnackBar(
                    const SnackBar(
                      content: Text(
                        'This is your own listing — inquiries work when other seekers message you.',
                      ),
                    ),
                  );
                return;
              }
              context.push(
                AppRoutes.inquire.replaceAll(':id', listing.id),
                extra: listing,
              );
            },
          ),
        ),
      ],
    ),
  );
}
