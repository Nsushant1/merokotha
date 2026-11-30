import 'package:flutter/material.dart';
import 'package:hamrokotha/core/constants/listing_options.dart';
import 'package:hamrokotha/shared/widgets/mk_chip.dart';

/// Horizontal category filter — unified [MkChip] pill system.
/// API unchanged: [selected] + [onSelect] behave exactly as before.
class LandingCategoryRow extends StatelessWidget {
  final String? selected;
  final ValueChanged<String?> onSelect;

  const LandingCategoryRow({
    super.key,
    required this.selected,
    required this.onSelect,
  });

  @override
  Widget build(BuildContext context) {
    return MkChipRow(
      children: [
        MkChip(
          label: 'All',
          selected: selected == null,
          onTap: () => onSelect(null),
        ),
        for (final c in kRoomTypeOptions)
          MkChip(
            label: c.$2,
            selected: selected == c.$1,
            onTap: () => onSelect(selected == c.$1 ? null : c.$1),
          ),
      ],
    );
  }
}
