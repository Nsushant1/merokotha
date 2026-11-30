import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geolocator/geolocator.dart';
import 'package:go_router/go_router.dart';
import 'package:latlong2/latlong.dart';
import 'package:hamrokotha/core/constants/app_colors.dart';
import 'package:hamrokotha/core/constants/app_sizes.dart';
import 'package:hamrokotha/core/router/app_routes.dart';
import 'package:hamrokotha/core/utils/formatters.dart';
import 'package:hamrokotha/features/customer/providers/customers_providers.dart';

import 'dart:ui' as ui;

import 'package:cached_network_image/cached_network_image.dart';
import 'package:hamrokotha/shared/models/listing_model.dart';
import 'package:hamrokotha/shared/widgets/mk_widgets.dart';
import 'package:hamrokotha/shared/widgets/shimmer_loading.dart';

class CustomerMapScreen extends ConsumerStatefulWidget {
  const CustomerMapScreen({super.key});

  @override
  ConsumerState<CustomerMapScreen> createState() => _CustomerMapScreenState();
}

class _CustomerMapScreenState extends ConsumerState<CustomerMapScreen> {
  final _mapController = MapController();
  ListingModel? _selectedListing;
  bool _locating = false;

  /// Marker cache: rebuilding every marker (and the marker layer diff) on
  /// each setState is wasted when neither the data nor the selection
  /// changed — e.g. locate-button spinners or deselect taps on an empty
  /// selection. Invalidated by list identity or selection change.
  List<ListingModel>? _markerSource;
  String? _markerSelectedId;
  List<Marker>? _markerCache;

  static const _kathmandu = LatLng(27.7172, 85.3240);

  @override
  void dispose() {
    _mapController.dispose();
    super.dispose();
  }

  /// Centers the map on the device's actual location, requesting
  /// permission first. Falls back to Kathmandu with an explanation when
  /// location is unavailable or denied.
  Future<void> _goToMyLocation() async {
    if (_locating) return;
    setState(() => _locating = true);
    try {
      if (!await Geolocator.isLocationServiceEnabled()) {
        _notice('Location services are off. Showing Kathmandu.');
        _mapController.move(_kathmandu, 13);
        return;
      }
      var perm = await Geolocator.checkPermission();
      if (perm == LocationPermission.denied) {
        perm = await Geolocator.requestPermission();
      }
      if (perm == LocationPermission.denied ||
          perm == LocationPermission.deniedForever) {
        _notice(
          'Location permission denied. Showing Kathmandu — '
          'enable it in settings to see rooms near you.',
        );
        _mapController.move(_kathmandu, 13);
        return;
      }
      final pos = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.medium,
      );
      _mapController.move(LatLng(pos.latitude, pos.longitude), 14);
    } catch (_) {
      _notice('Could not get your location. Showing Kathmandu.');
      _mapController.move(_kathmandu, 13);
    } finally {
      if (mounted) setState(() => _locating = false);
    }
  }

  void _notice(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  List<Marker> _buildMarkers(List<ListingModel> listings) {
    final selectedId = _selectedListing?.id;
    if (_markerCache != null &&
        identical(_markerSource, listings) &&
        _markerSelectedId == selectedId) {
      return _markerCache!;
    }
    _markerSource = listings;
    _markerSelectedId = selectedId;
    return _markerCache = listings.where((l) => l.geoPoint != null).map((l) {
      final isSelected = _selectedListing?.id == l.id;
      // Boxes carry headroom above the pill + pointer so long prices
      // (single-line, see _PriceMarker) never overflow the bottom, even
      // with enlarged system text.
      return Marker(
        point: LatLng(l.geoPoint!.latitude, l.geoPoint!.longitude),
        width: isSelected ? 104 : 92,
        height: isSelected ? 52 : 46,
        child: GestureDetector(
          onTap: () => setState(() {
            _selectedListing = _selectedListing?.id == l.id ? null : l;
          }),
          child: _PriceMarker(price: l.displayPrice, isSelected: isSelected),
        ),
      );
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final listingsAsync = ref.watch(mapListingsProvider);

    return Scaffold(
      body: Stack(
        children: [
          listingsAsync.when(
            loading: () => const MkLoading(fullScreen: false),
            error: (e, _) => MkErrorWidget(
              message: e.toString(),
              onRetry: () => ref.invalidate(mapListingsProvider),
            ),
            data: (listings) => FlutterMap(
              mapController: _mapController,
              options: MapOptions(
                initialCenter: _kathmandu,
                initialZoom: 13,
                maxZoom: 19,
                minZoom: 8,
                onTap: (_, _) => setState(() => _selectedListing = null),
              ),
              children: [
                // OSM tile layer
                TileLayer(
                  urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                  userAgentPackageName: 'com.merokotha.app',
                  maxZoom: 19,
                ),
                // Price markers
                MarkerLayer(markers: _buildMarkers(listings)),
              ],
            ),
          ),

          Positioned(
            top: MediaQuery.of(context).padding.top + 8,
            left: 12,
            right: 12,
            child: Row(
              children: [
                MkMapButton(
                  icon: Icons.arrow_back_ios_new_rounded,
                  tooltip: 'Back',
                  onTap: () => context.pop(),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Semantics(
                    button: true,
                    label: 'Search on map',
                    hint: 'Opens search',
                    child: Material(
                      color: Colors.transparent,
                      borderRadius: BorderRadius.circular(AppSizes.radiusMd),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(AppSizes.radiusMd),
                        onTap: () => context.push(AppRoutes.search),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 11,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(
                              AppSizes.radiusMd,
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withValues(alpha: 0.08),
                                blurRadius: 8,
                              ),
                            ],
                          ),
                          child: const Row(
                            children: [
                              Icon(
                                Icons.search_rounded,
                                size: 18,
                                color: AppColors.grey400,
                              ),
                              SizedBox(width: 8),
                              Text(
                                'Search on map...',
                                style: TextStyle(
                                  fontSize: 14,
                                  color: AppColors.grey600,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                MkMapButton(
                  icon: _locating
                      ? Icons.hourglass_top_rounded
                      : Icons.my_location_rounded,
                  tooltip: 'Go to my location',
                  onTap: _goToMyLocation,
                ),
              ],
            ),
          ),

          listingsAsync.when(
            data: (listings) {
              final count = listings.where((l) => l.geoPoint != null).length;
              return Positioned(
                top: MediaQuery.of(context).padding.top + 62,
                left: 0,
                right: 0,
                child: Center(
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.customerPrimary,
                      borderRadius: BorderRadius.circular(AppSizes.radiusFull),
                      boxShadow: [
                        BoxShadow(
                          color: AppColors.customerPrimary.withValues(
                            alpha: 0.3,
                          ),
                          blurRadius: 8,
                        ),
                      ],
                    ),
                    child: Text(
                      '$count room${count == 1 ? '' : 's'} on map',
                      style: const TextStyle(
                        fontSize: 12,
                        color: Colors.white,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
              );
            },
            loading: () => const SizedBox.shrink(),
            error: (_, _) => const SizedBox.shrink(),
          ),

          if (_selectedListing != null)
            Positioned(
              bottom: 90,
              left: 12,
              right: 12,
              child: _ListingPreviewCard(
                listing: _selectedListing!,
                onTap: () => context.push(
                  AppRoutes.roomDetail.replaceAll(':id', _selectedListing!.id),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _PriceMarker extends StatelessWidget {
  final double price;
  final bool isSelected;

  const _PriceMarker({required this.price, required this.isSelected});

  String get _label => 'NPR ${Formatters.amount(price)}';

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          decoration: BoxDecoration(
            color: isSelected ? AppColors.customerPrimary : Colors.white,
            borderRadius: BorderRadius.circular(AppSizes.radiusFull),
            border: Border.all(
              color: isSelected ? AppColors.customerPrimary : AppColors.grey200,
              width: isSelected ? 0 : 1,
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: isSelected ? 0.2 : 0.1),
                blurRadius: isSelected ? 8 : 4,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Text(
            _label,
            // Single line: a wrapping price was overflowing the fixed
            // marker box from the bottom. Bounded by the pill, so long
            // prices ellipsize instead of growing the pin.
            maxLines: 1,
            softWrap: false,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: isSelected ? 13 : 12,
              fontWeight: FontWeight.w700,
              color: isSelected ? Colors.white : AppColors.grey900,
            ),
          ),
        ),
        // Triangle pointer
        CustomPaint(
          size: const Size(12, 6),
          painter: _TrianglePainter(
            color: isSelected ? AppColors.customerPrimary : Colors.white,
          ),
        ),
      ],
    );
  }
}

class _TrianglePainter extends CustomPainter {
  final Color color;
  const _TrianglePainter({required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = color;
    final path = ui.Path()
      ..moveTo(0, 0)
      ..lineTo(size.width / 2, size.height)
      ..lineTo(size.width, 0)
      ..close();
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(_TrianglePainter old) => old.color != color;
}

class _ListingPreviewCard extends ConsumerWidget {
  final ListingModel listing;
  final VoidCallback onTap;

  const _ListingPreviewCard({required this.listing, required this.onTap});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Favourite state lives here — not in the map screen — so toggling a
    // heart rebuilds this card only, not the FlutterMap and all markers.
    final favIds = ref.watch(favouriteIdsProvider).asData?.value ?? [];
    final isFavourited = favIds.contains(listing.id);
    return Semantics(
      button: true,
      label: 'Open ${listing.title}',
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(AppSizes.radiusLg),
        child: InkWell(
          borderRadius: BorderRadius.circular(AppSizes.radiusLg),
          onTap: onTap,
          child: Container(
            padding: const EdgeInsets.all(AppSizes.md),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(AppSizes.radiusLg),
              boxShadow: AppSizes.shadowRaised,
            ),
            child: Row(
              children: [
                // Photo
                ClipRRect(
                  borderRadius: BorderRadius.circular(AppSizes.radiusMd),
                  child: listing.photoUrls.isNotEmpty
                      ? CachedNetworkImage(
                          imageUrl: listing.photoUrls.first,
                          cacheKey: 'customer-map-${listing.id}',
                          memCacheWidth: 200,
                          maxWidthDiskCache: 400,
                          width: 76,
                          height: 76,
                          fit: BoxFit.cover,
                          placeholder: (_, _) => ShimmerLoading(
                            child: ShimmerBox(
                              width: 76,
                              height: 76,
                              borderRadius: BorderRadius.zero,
                            ),
                          ),
                          errorWidget: (_, _, _) => _imgPlaceholder,
                        )
                      : _imgPlaceholder,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        listing.title,
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: AppColors.grey900,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 3),
                      if (listing.address != null)
                        Text(
                          listing.address!,
                          style: const TextStyle(
                            fontSize: 12,
                            color: AppColors.grey600,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      const SizedBox(height: 6),
                      Row(
                        children: [
                          // Bounded so long prices ellipsize instead of
                          // overflowing the row on narrow screens.
                          Expanded(
                            child: PriceBadge(
                              amount: listing.displayPrice,
                              showPerMonth: listing.isForRent,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.grey50,
                              borderRadius: BorderRadius.circular(
                                AppSizes.radiusFull,
                              ),
                            ),
                            child: Text(
                              listing.roomTypeLabel,
                              style: const TextStyle(
                                fontSize: 11,
                                color: AppColors.grey600,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                // Fav button (44px target, labelled; nested taps win the
                // gesture arena so this never opens the detail beneath).
                Semantics(
                  button: true,
                  label: isFavourited
                      ? 'Remove ${listing.title} from favourites'
                      : 'Save ${listing.title} to favourites',
                  child: Tooltip(
                    message: isFavourited
                        ? 'Remove from favourites'
                        : 'Save to favourites',
                    child: Material(
                      color: Colors.white,
                      shape: const CircleBorder(),
                      child: InkWell(
                        customBorder: const CircleBorder(),
                        onTap: () => ref
                            .read(favouriteProvider.notifier)
                            .toggle(listing),
                        child: Container(
                          width: 44,
                          height: 44,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: AppColors.border,
                              width: 1,
                            ),
                          ),
                          child: Icon(
                            isFavourited
                                ? Icons.favorite_rounded
                                : Icons.favorite_border_rounded,
                            color: isFavourited
                                ? AppColors.error
                                : AppColors.grey400,
                            size: 20,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget get _imgPlaceholder => Container(
    width: 76,
    height: 76,
    color: AppColors.grey50,
    child: const Icon(Icons.image_outlined, color: AppColors.grey100, size: 28),
  );
}
