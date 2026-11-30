import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:hamrokotha/core/constants/app_colors.dart';
import 'package:hamrokotha/core/constants/app_sizes.dart';
import 'package:hamrokotha/core/router/app_routes.dart';
import 'package:hamrokotha/core/utils/formatters.dart';
import 'package:hamrokotha/core/utils/validators.dart';
import 'package:hamrokotha/features/auth/providers/auth_provider.dart';
import 'package:hamrokotha/features/customer/presentation/widgets/customer_widgets.dart';
import 'package:hamrokotha/features/customer/providers/customers_providers.dart';
import 'package:hamrokotha/shared/models/listing_model.dart';
import 'package:hamrokotha/shared/widgets/mk_widgets.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:hamrokotha/shared/widgets/shimmer_loading.dart';

/// Route entry for `/customer/inquire/:id`.
///
/// Callers navigating in-app pass the already-loaded [listing] via `extra`.
/// Direct navigation (deep link, refresh, state restoration) carries no
/// `extra`, so the listing is fetched by id instead of crashing on a cast.
class InquireRouteScreen extends ConsumerWidget {
  final String listingId;
  final ListingModel? listing;

  const InquireRouteScreen({super.key, required this.listingId, this.listing});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final initial = listing;
    if (initial != null) return InquireScreen(listing: initial);

    final detail = ref.watch(listingDetailProvider(listingId));
    return detail.when(
      loading: () => Scaffold(
        appBar: AppBar(
          leading: BackButton(onPressed: () => context.pop()),
          backgroundColor: Colors.white,
        ),
        body: const MkLoading(),
      ),
      error: (e, _) => Scaffold(
        appBar: AppBar(
          leading: BackButton(onPressed: () => context.pop()),
          backgroundColor: Colors.white,
        ),
        body: MkErrorWidget(
          message: 'Could not load this room: $e',
          onRetry: () => ref.invalidate(listingDetailProvider(listingId)),
        ),
      ),
      data: (loaded) => loaded == null
          ? Scaffold(
              appBar: AppBar(
                leading: BackButton(onPressed: () => context.pop()),
                backgroundColor: Colors.white,
              ),
              body: MkErrorWidget(
                message: 'This room is no longer available.',
                onRetry: () => context.go(AppRoutes.home),
              ),
            )
          : InquireScreen(listing: loaded),
    );
  }
}

class InquireScreen extends ConsumerStatefulWidget {
  final ListingModel listing;
  const InquireScreen({super.key, required this.listing});

  @override
  ConsumerState<InquireScreen> createState() => _InquireScreenState();
}

class _InquireScreenState extends ConsumerState<InquireScreen> {
  final _formKey = GlobalKey<FormState>();
  final _messageCtrl = TextEditingController();
  DateTime _moveInDate = DateTime.now().add(const Duration(days: 7));
  bool _submitted = false;

  @override
  void initState() {
    super.initState();
    // Pre-fill a polite default message
    _messageCtrl.text =
        'Hi, I am interested in renting this room. Could you please share more details about availability?';
  }

  @override
  void dispose() {
    _messageCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    FocusScope.of(context).unfocus();

    final user = ref.read(currentUserProvider).value;
    if (user == null) return;
    // Belt-and-braces with the room CTA guard: owners cannot inquire
    // about their own listings (e.g. via a shared inquiry link).
    if (widget.listing.isOwnedBy(user.id)) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(
            content: Text('You cannot inquire about your own listing.'),
          ),
        );
      return;
    }

    final success = await ref
        .read(sendInquiryProvider.notifier)
        .send(
          listing: widget.listing,
          customerName: user.name,
          customerId: user.id,
          customerPhotoUrl: user.photoUrl,
          ownerName: widget.listing.ownerName,
          ownerPhotoUrl: widget.listing.ownerPhotoUrl,
          message: _messageCtrl.text.trim(),
          moveInDate: _moveInDate,
        );

    if (success && mounted) {
      setState(() {
        _submitted = true;
      });
    }
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _moveInDate,
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 365)),
      builder: (ctx, child) => Theme(
        data: Theme.of(ctx).copyWith(
          colorScheme: const ColorScheme.light(
            primary: AppColors.customerPrimary,
          ),
        ),
        child: child!,
      ),
    );
    if (picked != null) setState(() => _moveInDate = picked);
  }

  @override
  Widget build(BuildContext context) {
    final sendState = ref.watch(sendInquiryProvider);

    ref.listen(sendInquiryProvider, (_, next) {
      if (next.error != null) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(next.error!),
            backgroundColor: AppColors.error,
          ),
        );
      }
    });

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: const MkAppBar(title: 'Send inquiry'),
      body: _submitted
          ? _SuccessView(listing: widget.listing)
          : _FormView(
              listing: widget.listing,
              formKey: _formKey,
              messageCtrl: _messageCtrl,
              moveInDate: _moveInDate,
              onPickDate: _pickDate,
              onSubmit: _submit,
              isLoading: sendState.isLoading,
            ),
    );
  }
}

class _FormView extends StatelessWidget {
  final ListingModel listing;
  final GlobalKey<FormState> formKey;
  final TextEditingController messageCtrl;
  final DateTime moveInDate;
  final VoidCallback onPickDate;
  final VoidCallback onSubmit;
  final bool isLoading;

  const _FormView({
    required this.listing,
    required this.formKey,
    required this.messageCtrl,
    required this.moveInDate,
    required this.onPickDate,
    required this.onSubmit,
    required this.isLoading,
  });

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(AppSizes.pagePadding),
      child: Form(
        key: formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(AppSizes.radiusLg),
                border: Border.all(color: AppColors.border),
                boxShadow: AppSizes.shadowCard,
              ),
              child: Row(
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(AppSizes.radiusMd),
                    child: listing.photoUrls.isNotEmpty
                        ? CachedNetworkImage(
                            imageUrl: listing.photoUrls.first,
                            width: 64,
                            height: 64,
                            fit: BoxFit.cover,
                            placeholder: (_, _) => ShimmerLoading(
                              child: ShimmerBox(
                                width: 64,
                                height: 64,
                                borderRadius: BorderRadius.zero,
                              ),
                            ),
                          )
                        : Container(
                            width: 64,
                            height: 64,
                            color: AppColors.primaryLight,
                            child: const Icon(
                              Icons.home_outlined,
                              color: AppColors.primary,
                            ),
                          ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          listing.title,
                          style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                            color: AppColors.textPrimary,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 4),
                        PriceBadge(
                          amount: listing.displayPrice,
                          showPerMonth: listing.isForRent,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 24),

            const Text(
              'Preferred move-in date',
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w800,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 10),
            Semantics(
              button: true,
              label: 'Choose preferred move-in date',
              child: Material(
                color: Colors.white,
                borderRadius: BorderRadius.circular(AppSizes.radiusMd),
                child: InkWell(
                  borderRadius: BorderRadius.circular(AppSizes.radiusMd),
                  onTap: onPickDate,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 16,
                    ),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(AppSizes.radiusMd),
                      border: Border.all(color: AppColors.border),
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 36,
                          height: 36,
                          decoration: BoxDecoration(
                            color: AppColors.primaryLight,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: const Icon(
                            Icons.calendar_today_outlined,
                            size: 18,
                            color: AppColors.primaryDark,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Text(
                          Formatters.date(moveInDate),
                          style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w500,
                            color: AppColors.grey900,
                          ),
                        ),
                        const Spacer(),
                        const Icon(
                          Icons.chevron_right_rounded,
                          size: 20,
                          color: AppColors.grey400,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),

            const SizedBox(height: 20),

            MkTextField(
              label: listing.isAgentListed
                  ? 'Message to agent'
                  : 'Message to owner',
              hint: 'Write your inquiry...',
              controller: messageCtrl,
              validator: (v) => Validators.required(v, fieldName: 'Message'),
              maxLines: 5,
            ),

            const SizedBox(height: 8),
            const Text(
              'Be polite and mention your preferences. Owners respond faster to detailed inquiries.',
              style: TextStyle(fontSize: 12, color: AppColors.grey600),
            ),

            const SizedBox(height: 32),

            MkButton(
              label: 'Send inquiry',
              onPressed: onSubmit,
              isLoading: isLoading,
              prefixIcon: Icons.send_rounded,
            ),

            const SizedBox(height: 40),
          ],
        ),
      ),
    );
  }
}

class _SuccessView extends StatelessWidget {
  final ListingModel listing;
  const _SuccessView({required this.listing});

  @override
  Widget build(BuildContext context) {
    // Scrollable so enlarged text (up to 200%) never overflows on short
    // screens; centered while the content fits.
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(AppSizes.pagePadding),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 80,
              height: 80,
              decoration: BoxDecoration(
                color: AppColors.successLight,
                borderRadius: BorderRadius.circular(AppSizes.radiusXl),
              ),
              child: const Icon(
                Icons.check_rounded,
                size: 44,
                color: AppColors.success,
              ),
            ),
            const SizedBox(height: 20),
            const Text(
              'Inquiry sent!',
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.w700,
                color: AppColors.grey900,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              listing.isAgentListed
                  ? 'The agent will review your message and respond soon. You\'ll be notified when they reply.'
                  : 'The owner will review your message and respond soon. You\'ll be notified when they reply.',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 14,
                color: AppColors.grey600,
                height: 1.5,
              ),
            ),

            const SizedBox(height: 32),

            // Status tracker
            const InquiryStatusTracker(status: 'pending'),

            const SizedBox(height: 40),

            // Buttons
            MkButton(
              label: 'Back to listing',
              // Deep links land here with no room-detail route beneath, so
              // fall back to opening the listing instead of exiting the app.
              onPressed: () => context.canPop()
                  ? context.pop()
                  : context.go(
                      AppRoutes.roomDetail.replaceAll(':id', listing.id),
                    ),
              variant: MkButtonVariant.outline,
            ),
            const SizedBox(height: 12),
            MkButton(
              label: 'Browse more rooms',
              onPressed: () => context.go(AppRoutes.home),
              variant: MkButtonVariant.ghost,
            ),
          ],
        ),
      ),
    );
  }
}
