import 'package:flutter_test/flutter_test.dart';
import 'package:hamrokotha/features/customer/presentation/widgets/room_feed.dart';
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

/// Rooms carried by chunk blocks, in order.
List<String> _roomIds(List<RoomFeedBlock> blocks) => [
  for (final b in blocks)
    if (b is RoomChunkBlock) for (final r in b.rooms) r.id,
];

/// Sizes of each room chunk, in order.
List<int> _chunkSizes(List<RoomFeedBlock> blocks) => [
  for (final b in blocks)
    if (b is RoomChunkBlock) b.rooms.length,
];

int _adCount(List<RoomFeedBlock> blocks) =>
    blocks.whereType<AdBlock>().length;

void main() {
  group('list layout (ad after every 3 rooms)', () {
    test('seven rooms interleave as 3 / ad / 3 / ad / 1', () {
      final listings = List.generate(7, (i) => _room('r$i'));
      final blocks = buildRoomFeedBlocks(listings);
      expect(blocks, hasLength(5));
      expect(_chunkSizes(blocks), [3, 3, 1]);
      expect(blocks[1], isA<AdBlock>());
      expect(blocks[3], isA<AdBlock>());
      expect(blocks.last, isA<RoomChunkBlock>());
    });

    test('exactly three rooms produce a single chunk with no ad', () {
      final blocks = buildRoomFeedBlocks(List.generate(3, (i) => _room('r$i')));
      expect(blocks, hasLength(1));
      expect(blocks.single, isA<RoomChunkBlock>());
    });

    test('six rooms end on rooms, never a trailing ad', () {
      final blocks = buildRoomFeedBlocks(List.generate(6, (i) => _room('r$i')));
      expect(_chunkSizes(blocks), [3, 3]);
      expect(_adCount(blocks), 1);
      expect(blocks.last, isA<RoomChunkBlock>());
    });

    test('single room renders without any ad block', () {
      final blocks = buildRoomFeedBlocks([_room('only')]);
      expect(blocks, hasLength(1));
      expect(blocks.single, isA<RoomChunkBlock>());
    });
  });

  group('grid layout (ad after every 4 rooms)', () {
    test('nine rooms interleave as 4 / ad / 4 / ad / 1', () {
      final listings = List.generate(9, (i) => _room('r$i'));
      final blocks = buildRoomFeedBlocks(listings, verticalChunkSize: 4);
      expect(blocks, hasLength(5));
      expect(_chunkSizes(blocks), [4, 4, 1]);
      expect(blocks[1], isA<AdBlock>());
      expect(blocks[3], isA<AdBlock>());
      expect(blocks.last, isA<RoomChunkBlock>());
    });

    test('exactly four rooms produce a single chunk with no ad', () {
      final blocks = buildRoomFeedBlocks(
        List.generate(4, (i) => _room('r$i')),
        verticalChunkSize: 4,
      );
      expect(blocks, hasLength(1));
      expect(blocks.single, isA<RoomChunkBlock>());
    });

    test('eight rooms end on rooms, never a trailing ad', () {
      final blocks = buildRoomFeedBlocks(
        List.generate(8, (i) => _room('r$i')),
        verticalChunkSize: 4,
      );
      expect(_chunkSizes(blocks), [4, 4]);
      expect(_adCount(blocks), 1);
      expect(blocks.last, isA<RoomChunkBlock>());
    });

    test('ads always follow complete 2-column rows', () {
      // Every non-final chunk is full, so an ad never splits a row.
      final blocks = buildRoomFeedBlocks(
        List.generate(11, (i) => _room('r$i')),
        verticalChunkSize: 4,
      );
      final sizes = _chunkSizes(blocks);
      expect(sizes.sublist(0, sizes.length - 1), everyElement(4));
      expect(blocks.last, isA<RoomChunkBlock>());
    });
  });

  group('invariants (both layouts)', () {
    test('empty feed produces no blocks (no trailing ad)', () {
      expect(buildRoomFeedBlocks([]), isEmpty);
    });

    test('rooms are never dropped, duplicated or reordered', () {
      for (final chunk in [3, 4]) {
        final listings = List.generate(10, (i) => _room('r$i'));
        final ids = _roomIds(
          buildRoomFeedBlocks(listings, verticalChunkSize: chunk),
        );
        expect(ids, hasLength(10));
        expect(ids.toSet(), hasLength(10));
        expect(ids, orderedEquals(List.generate(10, (i) => 'r$i')));
      }
    });

    test('structual sweep: 0..12 rooms keep order, full chunks and no trailing ad', () {
      for (final chunk in [3, 4]) {
        for (var n = 0; n <= 12; n++) {
          final listings = List.generate(n, (i) => _room('r$i'));
          final blocks = buildRoomFeedBlocks(
            listings,
            verticalChunkSize: chunk,
          );
          if (n == 0) {
            expect(blocks, isEmpty);
            continue;
          }
          // No rooms lost, none duplicated, order preserved.
          expect(_roomIds(blocks), orderedEquals(List.generate(n, (i) => 'r$i')));
          // Every chunk except the last is full.
          final sizes = _chunkSizes(blocks);
          expect(sizes.sublist(0, sizes.length - 1), everyElement(chunk));
          expect(sizes.last, inInclusiveRange(1, chunk));
          // Exactly one ad between chunks — never first, never last.
          expect(_adCount(blocks), sizes.length - 1);
          expect(blocks.first, isA<RoomChunkBlock>());
          expect(blocks.last, isA<RoomChunkBlock>());
          for (var k = 1; k < blocks.length; k += 2) {
            expect(blocks[k], isA<AdBlock>());
          }
        }
      }
    });

    test('sale listings flow through the feed like rentals', () {
      final sale = _room('sale').copyWith(
        purpose: ListingPurpose.sale,
        salePrice: 5000000,
      );
      final blocks = buildRoomFeedBlocks([_room('r0'), sale, _room('r2')]);
      expect(blocks, hasLength(1));
      expect(_roomIds(blocks), ['r0', 'sale', 'r2']);
    });
  });
}
