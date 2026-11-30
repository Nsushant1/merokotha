import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hamrokotha/core/utils/formatters.dart';
import 'package:hamrokotha/features/admin/providers/ads_providers.dart';
import 'package:hamrokotha/features/auth/providers/auth_provider.dart';
import 'package:hamrokotha/features/customer/presentation/screens/room_detail_screen.dart';
import 'package:hamrokotha/features/customer/providers/customers_providers.dart';
import 'package:hamrokotha/shared/models/listing_model.dart';
import 'package:hamrokotha/shared/widgets/mk_widgets.dart';

ListingModel _testListing() => ListingModel(
  id: 'r1',
  ownerId: 'owner-1',
  ownerName: 'Owner',
  title: 'Sunny room',
  roomType: 'room',
  rentPerMonth: 8000,
  depositAmount: 0,
  floor: 2,
  totalFloors: 4,
  furnishing: FurnishingType.unfurnished,
  facilities: const [],
  description: 'A nice room.',
  photoUrls: const [],
  availableFrom: DateTime(2025, 1, 1),
  status: ListingStatus.active,
  createdAt: DateTime(2025, 1, 1),
  updatedAt: DateTime(2025, 1, 1),
);

/// Guards the Room Detail ad placement: exactly one in-feed promo directly
/// below the listed date, on phone and desktop widths, with no overflow.
void main() {
  Future<ProviderContainer> pumpDetail(WidgetTester tester, Size size) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    final container = ProviderContainer(
      overrides: [
        listingDetailProvider('r1').overrideWith((ref) async => _testListing()),
        similarListingsProvider(
          'r1',
        ).overrideWith((ref) => Future.value(const <ListingModel>[])),
        favouriteIdsProvider.overrideWith((ref) => Stream.value(const [])),
        currentUserProvider.overrideWith((ref) => Stream.value(null)),
        activeAdsProvider('home').overrideWith((ref) => Stream.value(const [])),
      ],
    );
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const MaterialApp(
          home: RoomDetailScreen(listingId: 'r1'),
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    return container;
  }

  Future<void> tearDownDetail(
    WidgetTester tester,
    ProviderContainer container,
  ) async {
    // Unmount before disposing the container: the detail screen reads
    // providers in dispose().
    await tester.pumpWidget(const SizedBox.shrink());
    container.dispose();
  }

  testWidgets('ad sits directly below the listed date', (tester) async {
    final container = await pumpDetail(tester, const Size(800, 600));

    expect(find.byType(FirebaseInFeedPromo), findsOneWidget);
    final listedText =
        'Listed ${Formatters.timeAgo(DateTime(2025, 1, 1))}';
    final listedY = tester.getCenter(find.text(listedText)).dy;
    final adY = tester.getCenter(find.byType(FirebaseInFeedPromo)).dy;
    // First spec pill below the ad (icon + label row).
    final pillY = tester.getCenter(find.byType(MkSpecPill).first).dy;
    expect(adY, greaterThan(listedY));
    expect(pillY, greaterThan(adY));

    await tearDownDetail(tester, container);
  });

  testWidgets('ad placement does not overflow on a narrow phone', (
    tester,
  ) async {
    // Test fonts render wider than production fonts; shrink text so the
    // pre-existing info rows lay out as on a real device.
    tester.platformDispatcher.textScaleFactorTestValue = 0.8;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    final container = await pumpDetail(tester, const Size(360, 740));

    expect(find.byType(FirebaseInFeedPromo), findsOneWidget);
    // No RenderFlex overflow: the promo renders within the screen width.
    final adRect = tester.getRect(find.byType(FirebaseInFeedPromo));
    expect(adRect.width, lessThanOrEqualTo(360));

    await tearDownDetail(tester, container);
  });
}
