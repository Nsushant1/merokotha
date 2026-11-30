import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hamrokotha/features/customer/data/saved_searches_repository.dart';
import 'package:hamrokotha/features/customer/presentation/screens/saved_searches_screen.dart';
import 'package:hamrokotha/shared/models/listing_model.dart';
import 'package:hamrokotha/shared/models/saved_search_model.dart';

SavedSearchModel _search({String id = 's1', DateTime? lastCheckedAt}) =>
    SavedSearchModel(
      id: id,
      name: 'Budget rooms',
      query: 'koteshwor',
      roomType: 'room',
      furnishing: 'furnished',
      minRent: 8000,
      maxRent: 15000,
      facilities: const ['wifi'],
      verifiedOnly: true,
      sort: ListingSort.priceAsc,
      lat: 27.7,
      lng: 85.3,
      radiusKm: 3,
      lastCheckedAt: lastCheckedAt,
      createdAt: DateTime(2026, 1, 1),
    );

void main() {
  test('searchFilterFromSaved maps every field', () {
    final f = searchFilterFromSaved(_search());
    expect(f.query, 'koteshwor');
    expect(f.categoryL1Id, 'room');
    expect(f.purpose, isNull);
    expect(f.furnishing?.name, 'furnished');
    expect(f.minRent, 8000);
    expect(f.maxRent, 15000);
    expect(f.facilities, ['wifi']);
    expect(f.verifiedOnly, isTrue);
    expect(f.sort, ListingSort.priceAsc);
    expect(f.lat, 27.7);
    expect(f.lng, 85.3);
    expect(f.radiusKm, 3);
  });

  test('searchFilterFromSaved carries the sale purpose', () {
    final s = SavedSearchModel(
      id: 's9',
      name: 'Land for sale',
      purpose: ListingPurpose.sale,
      createdAt: DateTime(2026, 1, 1),
    );
    expect(searchFilterFromSaved(s).purpose, ListingPurpose.sale);
  });

  test('unknown furnishing falls back to unfurnished', () {
    final s = SavedSearchModel(
      id: 's2',
      name: 'x',
      furnishing: 'penthouse',
      createdAt: DateTime(2026, 1, 1),
    );
    expect(searchFilterFromSaved(s).furnishing?.name, 'unfurnished');
  });

  test('counts key is stable per search, changes with lastCheckedAt', () {
    final a = _search();
    expect(savedSearchCountsKey(a), savedSearchCountsKey(_search()));
    expect(
      savedSearchCountsKey(a),
      isNot(
        savedSearchCountsKey(
          _search(lastCheckedAt: DateTime(2026, 5, 1, 12)),
        ),
      ),
    );
  });

  testWidgets('tile shows cached counts without firing a query', (
    tester,
  ) async {
    final model = _search();
    final key = savedSearchCountsKey(model);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          mySavedSearchesProvider.overrideWith(
            (ref) => Stream.value([model]),
          ),
          savedSearchCountsProvider(
            key,
          ).overrideWithValue(const AsyncValue.data((3, 1))),
        ],
        child: const MaterialApp(home: SavedSearchesScreen()),
      ),
    );
    await tester.pump();
    expect(find.text('3 matches · 1 new'), findsOneWidget);
  });

  testWidgets('tile surfaces count errors with a retry action', (tester) async {
    final model = _search();
    final key = savedSearchCountsKey(model);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          mySavedSearchesProvider.overrideWith(
            (ref) => Stream.value([model]),
          ),
          savedSearchCountsProvider(key).overrideWithValue(
            AsyncValue<(int, int)>.error(Exception('offline'), StackTrace.empty),
          ),
        ],
        child: const MaterialApp(home: SavedSearchesScreen()),
      ),
    );
    await tester.pump();
    expect(
      find.text('Could not count matches. Tap to retry.'),
      findsOneWidget,
    );
  });
}
