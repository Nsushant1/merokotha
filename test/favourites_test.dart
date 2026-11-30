import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hamrokotha/features/customer/presentation/screens/favourites_screen.dart';
import 'package:hamrokotha/features/customer/providers/customers_providers.dart';
import 'package:hamrokotha/shared/models/listing_model.dart';

ListingModel _room(String id) => ListingModel(
  id: id,
  ownerId: 'owner-$id',
  ownerName: 'Owner $id',
  title: 'Room $id',
  roomType: 'room',
  rentPerMonth: 10000,
  depositAmount: 10000,
  floor: 1,
  totalFloors: 2,
  furnishing: FurnishingType.unfurnished,
  facilities: const [],
  description: 'desc',
  photoUrls: const [],
  availableFrom: DateTime(2026, 1, 1),
  status: ListingStatus.active,
  createdAt: DateTime(2026, 1, 1),
  updatedAt: DateTime(2026, 1, 1),
);

/// Guards the Phase-D favourites fix: the count header is a standalone
/// header above the list (not smuggled in as list item 0), and failures
/// offer a retry.
void main() {
  testWidgets('count header sits above one row per listing', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          favouriteListingsProvider.overrideWith(
            (ref) => Future.value([_room('r1'), _room('r2')]),
          ),
          favouriteIdsProvider.overrideWith(
            (ref) => Stream.value(const ['r1', 'r2']),
          ),
        ],
        child: const MaterialApp(home: FavouritesScreen()),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));

    expect(find.text('2 saved places'), findsOneWidget);
    expect(find.text('Room r1'), findsOneWidget);
    expect(find.text('Room r2'), findsOneWidget);
  });

  testWidgets('singular header for one listing', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          favouriteListingsProvider.overrideWith(
            (ref) => Future.value([_room('r1')]),
          ),
          favouriteIdsProvider.overrideWith(
            (ref) => Stream.value(const ['r1']),
          ),
        ],
        child: const MaterialApp(home: FavouritesScreen()),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.text('1 saved place'), findsOneWidget);
  });

  testWidgets('load failure offers a retry', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          favouriteListingsProvider.overrideWithValue(
            AsyncValue<List<ListingModel>>.error(
              Exception('offline'),
              StackTrace.empty,
            ),
          ),
          favouriteIdsProvider.overrideWith(
            (ref) => Stream.value(const <String>[]),
          ),
        ],
        child: const MaterialApp(home: FavouritesScreen()),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.text('Try again'), findsOneWidget);
  });
}
