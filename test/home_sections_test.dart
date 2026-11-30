import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hamrokotha/features/admin/providers/ads_providers.dart';
import 'package:hamrokotha/features/auth/providers/auth_provider.dart';
import 'package:hamrokotha/features/customer/providers/customers_providers.dart';
import 'package:hamrokotha/features/home/presentation/screens/home_screen.dart';
import 'package:hamrokotha/features/owner/providers/owner_providers.dart';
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

/// Guards the B3 rebuild-scope refactor: the decomposed home must render
/// every section with identical behavior — header, post-room CTA (no
/// listings), category chips, and the explore feed.
Widget _harness({required List<ListingModel> listings}) {
  return ProviderScope(
    overrides: [
      currentUserProvider.overrideWith((ref) => Stream.value(null)),
      activeListingsProvider.overrideWith((ref) => Stream.value(listings)),
      favouriteIdsProvider.overrideWith((ref) => Stream.value(const [])),
      ownerListingsProvider.overrideWith((ref) => Stream.value(const [])),
      pendingInquiryCountProvider.overrideWith((ref) => Stream.value(0)),
      activeAdsProvider('home').overrideWith((ref) => Stream.value(const [])),
    ],
    child: const MaterialApp(home: HomeScreen()),
  );
}

void main() {
  testWidgets('home renders header, CTA, chips and feed', (tester) async {
    await tester.pumpWidget(_harness(listings: [_room('r1'), _room('r2')]));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));

    // Header + search + CTA (no owner listings).
    expect(
      find.byWidgetPredicate(
        (w) =>
            w is RichText && w.text.toPlainText() == 'Hamro Kotha',
      ),
      findsOneWidget,
    );
    expect(find.text('Have a room to rent?'), findsOneWidget);
    expect(find.text('Post FREE'), findsOneWidget);
    // Explore feed with both rooms (scrolls below the fold into view,
    // which also builds the category chips above it). The chip row is
    // itself scrollable, so the page scrollable is passed explicitly.
    await tester.scrollUntilVisible(
      find.text('All'),
      600,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('All'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Room r1'),
      600,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Room r1'), findsOneWidget);
    expect(find.text('Room r2'), findsOneWidget);
  });

  testWidgets('owner hub replaces the CTA when listings exist', (
    tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          currentUserProvider.overrideWith((ref) => Stream.value(null)),
          activeListingsProvider.overrideWith(
            (ref) => Stream.value([_room('r1')]),
          ),
          favouriteIdsProvider.overrideWith((ref) => Stream.value(const [])),
          ownerListingsProvider.overrideWith(
            (ref) => Stream.value([_room('mine')]),
          ),
          pendingInquiryCountProvider.overrideWith((ref) => Stream.value(0)),
          activeAdsProvider(
            'home',
          ).overrideWith((ref) => Stream.value(const [])),
        ],
        child: const MaterialApp(home: HomeScreen()),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));

    await tester.scrollUntilVisible(
      find.text('Quick actions'),
      600,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Quick actions'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('My listings'),
      600,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('My listings'), findsOneWidget);
  });
}
