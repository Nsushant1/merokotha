import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:hamrokotha/core/constants/app_colors.dart';
import 'package:hamrokotha/core/constants/app_sizes.dart';
import 'package:hamrokotha/core/router/app_routes.dart';
import 'package:hamrokotha/features/analytics/data/analytics_repository.dart';
import 'package:hamrokotha/features/auth/providers/auth_provider.dart';
import 'package:hamrokotha/features/owner/data/inquiry_repository.dart';
import 'package:hamrokotha/features/owner/presentation/widgets/inquiry_card.dart';
import 'package:hamrokotha/shared/models/analytics_model.dart';
import 'package:hamrokotha/shared/models/inquiry_model.dart';
import 'package:hamrokotha/shared/models/user_model.dart';

class OwnerRecentInquiries extends ConsumerWidget {
  const OwnerRecentInquiries({super.key});

  /// Mirrors the full inbox accept flow (analytics + chat navigation) so
  /// accepting from the home hub behaves identically to the inbox.
  Future<void> _acceptAndChat(
    BuildContext context,
    WidgetRef ref,
    UserModel user,
    InquiryModel inq,
  ) async {
    try {
      final chatId = await ref
          .read(inquiryRepositoryProvider)
          .acceptInquiry(
            inquiryId: inq.id,
            inquiry: inq,
            ownerName: user.name,
            ownerPhotoUrl: user.photoUrl,
          );
      ref
          .read(analyticsRepositoryProvider)
          .logEvent(
            listingId: inq.listingId,
            ownerId: inq.ownerId,
            type: AnalyticsEventType.inquiryAccepted,
            visitorId: user.id,
          );
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Accepted! Chat opened with ${inq.customerName}'),
            backgroundColor: AppColors.success,
          ),
        );
        context.push(AppRoutes.chatThread.replaceAll(':chatId', chatId));
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to accept: $e'),
            backgroundColor: AppColors.error,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Shared listener with the inbox tabs (see listerInquiriesProvider):
    // no extra stream, no per-build resubscription.
    final user = ref.watch(currentUserProvider).asData?.value;
    if (user == null) return const SizedBox.shrink();
    final pending = inquiriesByStatus(
      ref.watch(listerInquiriesProvider(user.id)).asData?.value ?? [],
      InquiryStatus.pending,
    );
    if (pending.isEmpty) {
      return Container(
        padding: const EdgeInsets.all(AppSizes.md),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(AppSizes.radiusLg),
          boxShadow: AppSizes.shadowCard,
        ),
        child: Row(
          children: [
            Container(
              width: 34,
              height: 34,
              decoration: const BoxDecoration(
                color: AppColors.primaryLight,
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.check_circle_rounded,
                color: AppColors.primary,
                size: 18,
              ),
            ),
            const SizedBox(width: 12),
            const Text(
              'No pending inquiries',
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w500,
                color: AppColors.grey600,
              ),
            ),
          ],
        ),
      );
    }
    return Column(
      children: pending
          .take(2)
          .map(
            (inq) => Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: InquiryCard(
                inquiry: inq,
                onAccept: () => _acceptAndChat(context, ref, user, inq),
                onDecline: () =>
                    ref.read(inquiryRepositoryProvider).declineInquiry(inq.id),
              ),
            ),
          )
          .toList(),
    );
  }
}
