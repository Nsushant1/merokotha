import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:hamrokotha/features/auth/providers/auth_provider.dart';
import 'package:hamrokotha/features/customer/data/listings_repository.dart';
import 'package:hamrokotha/shared/models/listing_model.dart' show FurnishingType;
import 'package:hamrokotha/shared/models/saved_search_model.dart';
import 'package:hamrokotha/shared/providers/firebase_providers.dart';

class SavedSearchesRepository {
  final FirebaseFirestore _db;
  SavedSearchesRepository(this._db);

  CollectionReference<Map<String, dynamic>> _col(String uid) =>
      _db.collection('users').doc(uid).collection('savedSearches');

  Stream<List<SavedSearchModel>> watchSavedSearches(String uid) {
    return _col(uid)
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((s) => s.docs.map(SavedSearchModel.fromSnapshot).toList());
  }

  Future<String> saveSearch(String uid, SavedSearchModel search) async {
    final ref = await _col(uid).add(search.toMap());
    return ref.id;
  }

  Future<void> deleteSearch(String uid, String searchId) async {
    await _col(uid).doc(searchId).delete();
  }

  Future<void> markSeen(String uid, String searchId) async {
    await _col(uid).doc(searchId).update({
      'lastCheckedAt': FieldValue.serverTimestamp(),
    });
  }
}

final savedSearchesRepositoryProvider = Provider<SavedSearchesRepository>(
  (ref) => SavedSearchesRepository(ref.watch(firebaseFirestoreProvider)),
);

/// Saved searches of the signed-in user.
final mySavedSearchesProvider = StreamProvider<List<SavedSearchModel>>((ref) {
  final user = ref.watch(authStateProvider).asData?.value;
  if (user == null) return Stream.value(const <SavedSearchModel>[]);
  return ref.watch(savedSearchesRepositoryProvider).watchSavedSearches(user.uid);
});

/// Converts a saved search back into a live [SearchFilter].
/// Single source for the screen opener and the match-count provider below.
SearchFilter searchFilterFromSaved(SavedSearchModel s) => SearchFilter(
  query: s.query,
  categoryL1Id: s.roomType,
  purpose: s.purpose,
  furnishing: s.furnishing == null
      ? null
      : FurnishingType.values.firstWhere(
          (e) => e.name == s.furnishing,
          orElse: () => FurnishingType.unfurnished,
        ),
  minRent: s.minRent,
  maxRent: s.maxRent,
  facilities: s.facilities,
  verifiedOnly: s.verifiedOnly,
  sort: s.sort,
  lat: s.lat,
  lng: s.lng,
  radiusKm: s.radiusKm,
);

/// Cache key for one search's match counts. Embeds `lastCheckedAt` so a
/// count refreshes exactly when its own search changes — opening one search
/// (`markSeen`) no longer refetches every other tile on screen.
String savedSearchCountsKey(SavedSearchModel s) =>
    '${s.id}@${s.lastCheckedAt?.millisecondsSinceEpoch ?? 0}';

/// Match counts for one saved search: (total, newSinceLastChecked).
///
/// Lives in a provider (not tile state) so counts survive list rebuilds and
/// are shared by every consumer. Same queries as before — one capped
/// `searchListings` (limit 50) per search — but each search fetches at most
/// once per key instead of once per tile creation. Errors surface with a
/// retry instead of a permanent "Counting matches…" placeholder.
final savedSearchCountsProvider =
    FutureProvider.autoDispose.family<(int, int), String>((ref, key) async {
      final searches = ref.watch(mySavedSearchesProvider).asData?.value;
      final sep = key.lastIndexOf('@');
      final id = sep < 0 ? key : key.substring(0, sep);
      SavedSearchModel? match;
      if (searches != null) {
        for (final s in searches) {
          if (s.id == id) {
            match = s;
            break;
          }
        }
      }
      if (match == null) return (0, 0);
      final since = match.lastCheckedAt;
      final results = await ref
          .read(listingsRepositoryProvider)
          .searchListings(searchFilterFromSaved(match));
      final fresh = since == null
          ? results.length
          : results.where((l) => l.createdAt.isAfter(since)).length;
      return (results.length, fresh);
    });
