import 'package:flutter/material.dart';
import 'package:hamrokotha/features/owner/presentation/widgets/owner_widgets.dart';
import 'package:hamrokotha/shared/models/listing_model.dart';

/// Rent / Sale selector shared by the owner and agent listing forms.
///
/// Works for every property type (room, flat, apartment, house, office,
/// shop, land, other) — purpose is orthogonal to room type.
class ListingPurposeSelector extends StatelessWidget {
  final ListingPurpose selected;
  final ValueChanged<ListingPurpose> onChanged;

  const ListingPurposeSelector({
    super.key,
    required this.selected,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return SegmentSelector<ListingPurpose>(
      values: ListingPurpose.values,
      selected: selected,
      label: (p) => p == ListingPurpose.sale ? 'For Sale' : 'For Rent',
      onChanged: onChanged,
    );
  }
}
