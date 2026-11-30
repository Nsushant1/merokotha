import 'package:flutter_test/flutter_test.dart';
import 'package:hamrokotha/shared/models/listing_model.dart';
import 'package:hamrokotha/shared/models/saved_search_model.dart';

ListingModel _room({String id = 'r1', String owner = 'o1', String? agent}) =>
    ListingModel(
      id: id,
      ownerId: owner,
      ownerName: 'Owner',
      agentId: agent,
      title: 'Room',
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

void main() {
  test('roomTypeLabelFor maps persisted ids to display labels', () {
    expect(ListingModel.roomTypeLabelFor('house'), 'House');
    expect(ListingModel.roomTypeLabelFor('land'), 'Land');
    expect(ListingModel.roomTypeLabelFor('flat'), 'Flat');
    expect(ListingModel.roomTypeLabelFor('unknown-id'), 'Other');
    expect(ListingModel.roomTypeLabelFor(null), 'Other');
  });

  test('instance label delegates to the static mapping', () {
    expect(_room().roomTypeLabel, 'Room');
  });

  test('saved-search summary uses display labels, not raw ids', () {
    final s = SavedSearchModel(
      id: 's1',
      name: 'x',
      roomType: 'house',
      createdAt: DateTime(2026, 1, 1),
    );
    expect(s.summary, contains('House'));
    expect(s.summary, isNot(contains('house ·')));
  });

  test('isOwnedBy matches owner and posting agent, rejects others', () {
    final listing = _room(owner: 'o1', agent: 'a1');
    expect(listing.isOwnedBy('o1'), isTrue);
    expect(listing.isOwnedBy('a1'), isTrue);
    expect(listing.isOwnedBy('seeker'), isFalse);
    expect(listing.isOwnedBy(null), isFalse);
    expect(_room(owner: 'o1').isOwnedBy('a1'), isFalse);
  });

  test('rent is the default purpose; sale drives price and labels', () {
    final rent = _room();
    expect(rent.purpose, ListingPurpose.rent);
    expect(rent.isForRent, isTrue);
    expect(rent.isForSale, isFalse);
    expect(rent.displayPrice, 10000);
    expect(rent.purposeLabel, 'For Rent');

    final sale = _room().copyWith(
      purpose: ListingPurpose.sale,
      salePrice: 5000000,
    );
    expect(sale.isForSale, isTrue);
    expect(sale.isForRent, isFalse);
    expect(sale.displayPrice, 5000000);
    expect(sale.purposeLabel, 'For Sale');
  });

  test('legacy maps without purpose decode as rent', () {
    final map = {
      'ownerId': 'o1',
      'ownerName': 'Owner',
      'title': 'Room',
      'roomType': 'apartment',
      'rentPerMonth': 12000,
      'depositAmount': 5000,
      'floor': 1,
      'totalFloors': 2,
      'furnishing': 'unfurnished',
      'facilities': <String>[],
      'description': 'desc',
      'photoUrls': <String>[],
      'status': 'active',
    };
    final listing = ListingModel.fromMap(map, 'legacy');
    expect(listing.purpose, ListingPurpose.rent);
    expect(listing.displayPrice, 12000);
  });

  test('saved-search summary mentions the purpose', () {
    final s = SavedSearchModel(
      id: 's2',
      name: 'y',
      purpose: ListingPurpose.sale,
      createdAt: DateTime(2026, 1, 1),
    );
    expect(s.summary, contains('For Sale'));
  });
}
