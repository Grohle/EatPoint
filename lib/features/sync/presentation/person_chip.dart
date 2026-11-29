import 'package:flutter/material.dart';
import 'package:opennutritracker/features/sync/presentation/member_avatar.dart';

/// EatPoint: a chip that picks a person of the household.
///
/// Chosen, it fills in the accent colour and its avatar turns into a check
/// on white, ringed in the person's colour, so the choice reads at a glance
/// whatever that colour is. (A plain [FilterChip] draws its dark check on
/// top of the avatar, where a dark member colour hides it.)
class PersonChip extends StatelessWidget {
  final String name;

  /// What picks the person's colour: their member id.
  final String colourKey;
  final bool selected;

  /// Null disables the chip.
  final ValueChanged<bool>? onSelected;

  const PersonChip({
    super.key,
    required this.name,
    required this.colourKey,
    required this.selected,
    required this.onSelected,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final colour = memberColor(colourKey);
    return FilterChip(
      showCheckmark: false,
      selected: selected,
      selectedColor: scheme.primary,
      // Chosen and locked (the only one left to plan for): still shown as
      // chosen, not greyed out.
      disabledColor: selected ? scheme.primary : null,
      labelStyle: selected
          ? TextStyle(color: scheme.onPrimary, fontWeight: FontWeight.w700)
          : null,
      avatar: selected
          ? Container(
              width: 20,
              height: 20,
              decoration: BoxDecoration(
                color: scheme.onPrimary,
                shape: BoxShape.circle,
                border: Border.all(color: colour, width: 2.5),
              ),
              child: Icon(Icons.check_rounded, size: 13, color: scheme.primary),
            )
          : MemberAvatar(name: name, colourKey: colourKey, radius: 10),
      label: Text(name),
      onSelected: onSelected,
    );
  }
}
