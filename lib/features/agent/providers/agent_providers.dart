import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import 'package:hamrokotha/shared/models/listing_model.dart';
import 'package:hamrokotha/features/agent/data/agent_repository.dart';
import 'package:hamrokotha/features/auth/providers/auth_provider.dart';
import 'package:hamrokotha/features/owner/data/inquiry_repository.dart';

part 'agent_providers.g.dart';

/// Listings posted by the signed-in agent (via `agentId`), newest first.
@riverpod
Stream<List<ListingModel>> agentListings(Ref ref) {
  final user = ref.watch(authStateProvider).asData?.value;
  if (user == null) return const Stream.empty();
  return ref.watch(agentRepositoryProvider).watchAgentListings(user.uid);
}

/// Pending inquiries on the agent's listings.
/// Works via the shared inquiry repo because agent listings carry
/// `ownerId == agent uid`.
@riverpod
Stream<int> agentPendingInquiryCount(Ref ref) {
  final user = ref.watch(authStateProvider).asData?.value;
  if (user == null) return Stream.value(0);
  return ref.watch(inquiryRepositoryProvider).watchPendingCount(user.uid);
}

class AgentUploadState {
  final bool isLoading;
  final String? error;
  final bool success;

  const AgentUploadState({
    this.isLoading = false,
    this.error,
    this.success = false,
  });

  AgentUploadState copyWith({
    bool? isLoading,
    String? error,
    bool? success,
    bool clearError = false,
  }) => AgentUploadState(
    isLoading: isLoading ?? this.isLoading,
    error: clearError ? null : (error ?? this.error),
    success: success ?? this.success,
  );
}

@riverpod
class AgentUploadNotifier extends _$AgentUploadNotifier {
  @override
  AgentUploadState build() => const AgentUploadState();

  /// Posts a room on behalf of an owner. Only admin-verified agents may post
  /// (also enforced by Firestore rules); the guard below fails fast in UI.
  ///
  /// Privacy: the listing's public `ownerName` is the AGENT's display name.
  /// The real-owner [ownerName]/[ownerPhone] live only in the restricted
  /// `ownerContact` subcollection — never top-level, where public listing
  /// reads would expose them.
  Future<String?> uploadAgentListing({
    required String agentId,
    required String agentDisplayName,
    String? agentPhotoUrl,
    required String ownerName,
    required String ownerPhone,
    required String title,
    required String roomType,
    required double rentPerMonth,
    required double depositAmount,
    double salePrice = 0,
    ListingPurpose purpose = ListingPurpose.rent,
    required int floor,
    required int totalFloors,
    required FurnishingType furnishing,
    required List<String> facilities,
    required String description,
    required DateTime availableFrom,
    GeoPoint? geoPoint,
    String? address,
    String? nearbyLandmarks,
    String? publicPhone,
    String? whatsappNumber,
    bool hideDisplayName = false,
  }) async {
    state = state.copyWith(isLoading: true, clearError: true);

    try {
      final caller = await ref.read(currentUserProvider.future);
      if (caller?.isVerifiedAgent != true) {
        state = state.copyWith(
          isLoading: false,
          error: 'Only verified agents can post rooms.',
        );
        return null;
      }

      final now = DateTime.now();
      // Real-owner phone goes to the restricted `ownerContact`
      // subcollection — never top-level, where public listing reads would
      // expose it. `ownerName` stays top-level (displayed on the agent's
      // own screens and to admins).
      final listing = ListingModel(
        id: '',
        ownerId: agentId,
        ownerName: agentDisplayName,
        agentId: agentId,
        ownerPhone: null,
        ownerPhotoUrl: agentPhotoUrl,
        title: title,
        rentPerMonth: purpose == ListingPurpose.sale ? 0 : rentPerMonth,
        depositAmount: purpose == ListingPurpose.sale ? 0 : depositAmount,
        salePrice: purpose == ListingPurpose.sale ? salePrice : 0,
        purpose: purpose,
        floor: floor,
        totalFloors: totalFloors,
        furnishing: furnishing,
        facilities: facilities,
        description: description,
        photoUrls: const [],
        geoPoint: geoPoint,
        address: address,
        nearbyLandmarks: nearbyLandmarks,
        availableFrom: availableFrom,
        status: ListingStatus.active,
        // Rooms publish immediately — no admin approval step.
        verificationStatus: VerificationStatus.verified,
        publicPhone: _cleanAgentPhone(publicPhone),
        whatsappNumber: _cleanAgentPhone(whatsappNumber),
        hideDisplayName: hideDisplayName,
        createdAt: now,
        updatedAt: now,
        roomType: roomType,
      );

      final repo = ref.read(agentRepositoryProvider);
      final id = await repo.createAgentListing(listing);
      // Same permissions as the listing write above, so a failure here
      // implies the create failed too — surfaced as one error.
      await repo.saveOwnerContact(
        listingId: id,
        name: ownerName,
        phone: ownerPhone,
      );

      state = state.copyWith(isLoading: false, success: true);
      return id;
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        error: 'Failed to save listing. Please try again.',
      );
      return null;
    }
  }

  Future<void> updateExistingAgentListing({
    required String listingId,
    required String agentDisplayName,
    required String ownerName,
    required String ownerPhone,
    required String title,
    required String roomType,
    required double rentPerMonth,
    required double depositAmount,
    double? salePrice,
    ListingPurpose? purpose,
    required int floor,
    required int totalFloors,
    required FurnishingType furnishing,
    required List<String> facilities,
    required String description,
    required DateTime availableFrom,
    GeoPoint? geoPoint,
    String? address,
    String? nearbyLandmarks,
    String? publicPhone,
    String? whatsappNumber,
    bool? hideDisplayName,
  }) async {
    state = state.copyWith(isLoading: true, clearError: true);
    try {
      final repo = ref.read(agentRepositoryProvider);
      final data = <String, Object?>{
        'ownerName': agentDisplayName,
        // Drop any legacy top-level phone (rules allow removal, never
        // setting); the contact lives in `ownerContact` now.
        'ownerPhone': FieldValue.delete(),
        'title': title,
        'roomType': roomType,
        'rentPerMonth': rentPerMonth,
        'depositAmount': depositAmount,
        'floor': floor,
        'totalFloors': totalFloors,
        'furnishing': furnishing.name,
        'facilities': facilities,
        'description': description,
        'availableFrom': Timestamp.fromDate(availableFrom),
        'geoPoint': ?geoPoint,
        'address': ?address,
        'nearbyLandmarks': ?nearbyLandmarks,
        // Listers never touch the verification field: rooms publish
        // immediately with no approval step.
        'publicPhone': _cleanAgentPhone(publicPhone),
        'whatsappNumber': _cleanAgentPhone(whatsappNumber),
        'hideDisplayName': ?hideDisplayName,
      };
      if (purpose != null) data['purpose'] = purpose.name;
      if (salePrice != null) data['salePrice'] = salePrice;
      await repo.updateAgentListing(listingId, data);
      await repo.saveOwnerContact(
        listingId: listingId,
        name: ownerName,
        phone: ownerPhone,
      );
      state = state.copyWith(isLoading: false, success: true);
    } catch (_) {
      state = state.copyWith(
        isLoading: false,
        error: 'Failed to update listing. Please try again.',
      );
    }
  }

  void reset() => state = const AgentUploadState();
}

/// Normalizes an optional phone field: blank becomes null.
String? _cleanAgentPhone(String? v) {
  final t = v?.trim() ?? '';
  return t.isEmpty ? null : t;
}

@riverpod
class AgentListingStatusNotifier extends _$AgentListingStatusNotifier {
  @override
  AsyncValue<void> build() => const AsyncData(null);

  Future<void> toggle(String listingId, ListingStatus newStatus) async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(
      () => ref
          .read(agentRepositoryProvider)
          .toggleAgentListingStatus(listingId, newStatus),
    );
  }

  Future<void> delete(String listingId) async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(
      () => ref.read(agentRepositoryProvider).deleteAgentListing(listingId),
    );
  }
}
