import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hamrokotha/core/constants/app_colors.dart';
import 'package:hamrokotha/core/constants/app_sizes.dart';
import 'package:hamrokotha/features/auth/data/user_repository.dart';
import 'package:hamrokotha/shared/models/listing_model.dart';
import 'package:hamrokotha/shared/models/user_model.dart' show PublicProfile;
import 'package:hamrokotha/shared/widgets/mk_widgets.dart';

/// "Listed by" card on the room detail screen.
///
/// Owner-posted listings render exactly as before (owner name + House Owner
/// label). For agent-posted listings ([ListingModel.isAgentListed]) the
/// real-owner contact stored on the listing is masked: the card shows the
/// agent's public profile instead (fetched via [UserRepository]) with an
/// Agent badge. The owner name/phone are never rendered here.
class RoomOwnerCard extends ConsumerStatefulWidget {
  final ListingModel listing;
  const RoomOwnerCard({super.key, required this.listing});

  @override
  ConsumerState<RoomOwnerCard> createState() => _RoomOwnerCardState();
}

class _RoomOwnerCardState extends ConsumerState<RoomOwnerCard> {
  // Public name/photo only — full user docs are restricted to the owner
  // and admins, so display code must never fetch them.
  Future<PublicProfile?>? _agentFuture;

  @override
  void initState() {
    super.initState();
    if (widget.listing.isAgentListed) {
      _agentFuture = ref
          .read(userRepositoryProvider)
          .getPublicProfile(widget.listing.ownerId);
    }
  }

  @override
  Widget build(BuildContext context) {
    final listing = widget.listing;
    if (!listing.isAgentListed) {
      return _OwnerCard(
        name: listing.hideDisplayName ? 'Property Owner' : listing.ownerName,
        photoUrl: listing.ownerPhotoUrl,
      );
    }

    return FutureBuilder<PublicProfile?>(
      future: _agentFuture,
      builder: (context, snap) {
        final agent = snap.data;
        final hidden =
            agent?.hideDisplayName ?? listing.hideDisplayName;
        return _AgentCard(
          name: hidden ? 'Agent' : (agent?.name ?? 'Agent'),
          photoUrl: listing.ownerPhotoUrl ?? agent?.photoUrl,
        );
      },
    );
  }
}

/// Original owner rendering — unchanged.
class _OwnerCard extends StatelessWidget {
  final String name;
  final String? photoUrl;
  const _OwnerCard({required this.name, required this.photoUrl});

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Container(
      padding: const EdgeInsets.all(AppSizes.cardPadding),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border.all(color: AppColors.border, width: 1),
        borderRadius: BorderRadius.circular(AppSizes.radiusLg),
        boxShadow: AppSizes.shadowCard,
      ),
      child: Row(
        children: [
          UserAvatar(name: name, photoUrl: photoUrl, size: 44),
          const SizedBox(width: 14),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(name, style: textTheme.titleSmall),
              const SizedBox(height: 2),
              Text('House Owner', style: textTheme.bodySmall),
            ],
          ),
        ],
      ),
    );
  }
}

/// Agent rendering — same layout, Agent badge instead of House Owner label.
class _AgentCard extends StatelessWidget {
  final String name;
  final String? photoUrl;
  const _AgentCard({required this.name, required this.photoUrl});

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Container(
      padding: const EdgeInsets.all(AppSizes.cardPadding),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border.all(color: AppColors.border, width: 1),
        borderRadius: BorderRadius.circular(AppSizes.radiusLg),
        boxShadow: AppSizes.shadowCard,
      ),
      child: Row(
        children: [
          UserAvatar(name: name, photoUrl: photoUrl, size: 44),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(name, style: textTheme.titleSmall),
                const SizedBox(height: 4),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.agentLight,
                    borderRadius: BorderRadius.circular(AppSizes.radiusFull),
                    border: Border.all(
                      color: AppColors.agentPrimary.withValues(alpha: 0.2),
                      width: 1,
                    ),
                  ),
                  child: const Text(
                    'Agent',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.2,
                      color: AppColors.agentPrimary,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
