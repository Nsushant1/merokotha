import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:hamrokotha/core/constants/app_colors.dart';
import 'package:hamrokotha/core/constants/app_sizes.dart';
import 'package:hamrokotha/core/router/app_routes.dart';
import 'package:hamrokotha/shared/models/listing_model.dart';
import 'package:hamrokotha/shared/widgets/status_badge.dart';

class OwnerListingCard extends StatelessWidget {
  final ListingModel listing;
  final void Function(ListingStatus) onStatusChange;
  final VoidCallback onDelete;

  /// Route pushed by the edit button. Defaults to the owner upload screen;
  /// agent screens pass [AppRoutes.agentUpload] so edits stay in-flow.
  final String? editRoute;

  const OwnerListingCard({
    super.key,
    required this.listing,
    required this.onStatusChange,
    required this.onDelete,
    this.editRoute,
  });

  @override
  Widget build(BuildContext context) {
    final isActive = listing.status == ListingStatus.active;
    final isRented = listing.status == ListingStatus.rented;
    final isSuspended = listing.status == ListingStatus.suspended;

    Color statusColor;
    String statusLabel;
    if (isActive) {
      statusColor = AppColors.success;
      statusLabel = 'Active';
    } else if (isRented) {
      statusColor = AppColors.primary;
      statusLabel = 'Rented';
    } else if (isSuspended) {
      statusColor = AppColors.error;
      statusLabel = 'Suspended';
    } else {
      statusColor = AppColors.warning;
      statusLabel = 'Paused';
    }

    final textTheme = Theme.of(context).textTheme;
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(AppSizes.radiusLg),
        border: Border.all(color: AppColors.border, width: 1),
        boxShadow: AppSizes.shadowCard,
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Stack(
            children: [
              AspectRatio(
                aspectRatio: 16 / 9,
                child: listing.photoUrls.isNotEmpty
                    ? CachedNetworkImage(
                        imageUrl: listing.photoUrls.first,
                        fit: BoxFit.cover,
                        fadeInDuration: const Duration(milliseconds: 300),
                        placeholder: (context, url) =>
                            const _ImagePlaceholder(),
                        errorWidget: (context, url, error) =>
                            const _ImagePlaceholder(),
                      )
                    : const _ImagePlaceholder(),
              ),
              Positioned(
                top: 10,
                left: 10,
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: statusColor,
                        borderRadius: BorderRadius.circular(
                          AppSizes.radiusFull,
                        ),
                      ),
                      child: Text(
                        statusLabel,
                        style: const TextStyle(
                          fontSize: 12,
                          color: Colors.white,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 0.2,
                        ),
                      ),
                    ),
                    const SizedBox(width: 6),
                    ListingTypeBadge(
                      label: listing.purposeLabel,
                      forSale: listing.isForSale,
                    ),
                  ],
                ),
              ),
            ],
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  listing.title,
                  style: textTheme.titleSmall,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 4),
                if ((listing.address ?? '').isNotEmpty) ...[
                  Row(
                    children: [
                      const Icon(
                        Icons.location_on_rounded,
                        size: 13,
                        color: AppColors.primary,
                      ),
                      const SizedBox(width: 4),
                      Expanded(
                        child: Text(
                          listing.address ?? '',
                          style: textTheme.bodySmall,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                ],
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Rs. ${listing.displayPrice.toStringAsFixed(0)}${listing.isForRent ? '/mo' : ''}',
                      style: textTheme.titleSmall?.copyWith(
                        color: AppColors.price,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    Row(
                      children: [
                        _IconBtn(
                          icon: Icons.visibility_outlined,
                          color: AppColors.info,
                          tooltip: 'View listing',
                          onTap: () => context.push(
                            AppRoutes.roomDetail.replaceAll(':id', listing.id),
                          ),
                        ),
                        const SizedBox(width: 6),
                        _IconBtn(
                          icon: Icons.edit_outlined,
                          color: AppColors.grey600,
                          tooltip: 'Edit listing',
                          onTap: () => context.push(
                            editRoute ?? AppRoutes.uploadListing,
                            extra: listing,
                          ),
                        ),
                        const SizedBox(width: 6),
                        _StatusMenuBtn(
                          listing: listing,
                          onStatusChange: onStatusChange,
                        ),
                        const SizedBox(width: 6),
                        _IconBtn(
                          icon: Icons.delete_outline_rounded,
                          color: AppColors.error,
                          tooltip: 'Delete listing',
                          onTap: onDelete,
                        ),
                      ],
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

void _noop() {}

class _StatusMenuBtn extends StatelessWidget {
  final ListingModel listing;
  final void Function(ListingStatus) onStatusChange;

  const _StatusMenuBtn({required this.listing, required this.onStatusChange});

  @override
  Widget build(BuildContext context) {
    if (listing.status == ListingStatus.suspended) {
      // Suspended listings are frozen for listers — only admins can restore.
      return const _IconBtn(
        icon: Icons.lock_outline_rounded,
        color: AppColors.error,
        tooltip: 'Suspended — contact support to restore',
        onTap: _noop,
      );
    }
    if (listing.status == ListingStatus.rented) {
      return _IconBtn(
        icon: Icons.home_rounded,
        color: AppColors.primary,
        onTap: () => onStatusChange(ListingStatus.active),
        tooltip: 'Mark as Available',
      );
    }

    final isActive = listing.status == ListingStatus.active;
    final iconColor = isActive ? AppColors.warning : AppColors.success;
    final icon = isActive
        ? Icons.pause_circle_outline_rounded
        : Icons.play_circle_outline_rounded;

    return Container(
      width: 34,
      height: 34,
      decoration: BoxDecoration(
        color: iconColor.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(8),
      ),
      child: PopupMenuButton<ListingStatus>(
        onSelected: onStatusChange,
        padding: EdgeInsets.zero,
        iconSize: 18,
        icon: Icon(icon, size: 18, color: iconColor),
        constraints: const BoxConstraints(minWidth: 34, minHeight: 34),
        itemBuilder: (_) => [
          PopupMenuItem(
            value: isActive ? ListingStatus.paused : ListingStatus.active,
            child: Text(isActive ? 'Pause listing' : 'Resume listing'),
          ),
          const PopupMenuItem(
            value: ListingStatus.rented,
            child: Text('Mark as Rented'),
          ),
        ],
      ),
    );
  }
}

class _ImagePlaceholder extends StatelessWidget {
  const _ImagePlaceholder();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      height: double.infinity,
      color: AppColors.primaryLight,
      child: const Icon(
        Icons.house_outlined,
        size: 48,
        color: AppColors.primary,
      ),
    );
  }
}

class _IconBtn extends StatelessWidget {
  final IconData icon;
  final Color color;
  final VoidCallback onTap;
  final String? tooltip;

  const _IconBtn({
    required this.icon,
    required this.color,
    required this.onTap,
    this.tooltip,
  });

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip ?? '',
      child: Material(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(8),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(8),
          child: Padding(
            padding: const EdgeInsets.all(8),
            child: Icon(icon, size: 18, color: color),
          ),
        ),
      ),
    );
  }
}
