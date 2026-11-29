import 'package:flutter/material.dart';
import 'package:opennutritracker/core/styles/dimens.dart';
import 'package:opennutritracker/core/utils/calc/points_calc.dart';
import 'package:opennutritracker/core/utils/locator.dart';
import 'package:opennutritracker/features/points/domain/entity/meal_slot.dart';
import 'package:opennutritracker/features/points/domain/usecase/get_points_budget_usecase.dart';
import 'package:opennutritracker/features/points/presentation/meal_type_label.dart';
import 'package:opennutritracker/features/points/presentation/points_format.dart';
import 'package:opennutritracker/features/sync/data/household_store.dart';
import 'package:opennutritracker/features/sync/presentation/member_avatar.dart';
import 'package:opennutritracker/features/sync/presentation/member_day_screen.dart';
import 'package:opennutritracker/generated/l10n.dart';

/// What a serving should fit: one meal of one person.
class MacroFitTarget {
  final MacroPoints points;

  /// "Comida", or "Comida · Leo" for another member.
  final String label;

  const MacroFitTarget(this.points, this.label);
}

/// EatPoint: asks whose meal a recipe's serving should fit (the user's
/// own, or a household member's who shares their points) and which meal,
/// and answers that meal's carb, protein and fat points.
class MacroFitSheet extends StatefulWidget {
  /// Injected by tests: whose meals, with their budgets, by person.
  final List<MacroFitPerson>? people;

  const MacroFitSheet({super.key, this.people});

  /// Tests set this to answer every sheet with these people.
  @visibleForTesting
  static List<MacroFitPerson>? debugPeople;

  static Future<MacroFitTarget?> show(
    BuildContext context, {
    List<MacroFitPerson>? people,
  }) => showModalBottomSheet<MacroFitTarget>(
    context: context,
    showDragHandle: true,
    isScrollControlled: true,
    builder: (_) => MacroFitSheet(people: people ?? debugPeople),
  );

  @override
  State<MacroFitSheet> createState() => _MacroFitSheetState();
}

/// One person whose meals a serving can fit.
class MacroFitPerson {
  final String? memberId;
  final String name;
  final List<MealSlot> slots;
  final Map<String, MacroPoints> budgets;

  const MacroFitPerson({
    this.memberId,
    required this.name,
    required this.slots,
    required this.budgets,
  });
}

class _MacroFitSheetState extends State<MacroFitSheet> {
  List<MacroFitPerson>? _people;
  int _person = 0;

  @override
  void initState() {
    super.initState();
    if (widget.people != null) {
      _people = widget.people;
    } else {
      _load();
    }
  }

  Future<void> _load() async {
    final people = <MacroFitPerson>[];
    if (locator.isRegistered<GetPointsBudgetUsecase>()) {
      try {
        final budget = await locator<GetPointsBudgetUsecase>().getBudget();
        people.add(
          MacroFitPerson(
            name: '',
            slots: budget.slots,
            budgets: budget.perSlot,
          ),
        );
      } catch (_) {}
    }
    if (locator.isRegistered<HouseholdStore>()) {
      for (final m in locator<HouseholdStore>().otherMembers()) {
        final budgets = m.profile?.budgets ?? const {};
        if (budgets.isEmpty) continue;
        people.add(
          MacroFitPerson(
            memberId: m.memberId,
            name: m.name.isEmpty ? m.memberId : m.name,
            slots: memberSlots(m, null),
            budgets: budgets,
          ),
        );
      }
    }
    if (mounted) setState(() => _people = people);
  }

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final theme = Theme.of(context);
    final format = PointsFormat.of(context);
    final people = _people;
    if (people == null) {
      return const SizedBox(
        height: 160,
        child: Center(child: CircularProgressIndicator()),
      );
    }
    if (people.isEmpty) {
      return Padding(
        padding: const EdgeInsets.all(Dimens.spacing24),
        child: Text(s.recipeFitNoBudget),
      );
    }
    final person = people[_person.clamp(0, people.length - 1)];
    return SafeArea(
      child: ListView(
        shrinkWrap: true,
        padding: const EdgeInsets.fromLTRB(
          Dimens.spacing16,
          0,
          Dimens.spacing16,
          Dimens.spacing16,
        ),
        children: [
          Text(s.recipeFitTitle, style: theme.textTheme.titleMedium),
          const SizedBox(height: Dimens.spacing4),
          Text(
            s.recipeFitHelp,
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          if (people.length > 1) ...[
            const SizedBox(height: Dimens.spacing12),
            Wrap(
              spacing: Dimens.spacing8,
              children: [
                for (var i = 0; i < people.length; i++)
                  Semantics(
                    identifier: 'fit-person-$i',
                    child: ChoiceChip(
                      avatar: MemberAvatar(
                        name: people[i].name.isEmpty
                            ? s.recipeFitMe
                            : people[i].name,
                        colourKey: people[i].memberId ?? 'me',
                        radius: 10,
                      ),
                      label: Text(
                        people[i].name.isEmpty ? s.recipeFitMe : people[i].name,
                      ),
                      selected: i == _person,
                      onSelected: (_) => setState(() => _person = i),
                    ),
                  ),
              ],
            ),
          ],
          const SizedBox(height: Dimens.spacing8),
          for (final slot in person.slots)
            if (person.budgets[slot.id] case final b? when b.total > 0)
              Semantics(
                identifier: 'fit-slot-${slot.id}',
                child: ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(mealSlotLabel(context, slot)),
                  subtitle: Text(
                    '${format.points(b.carbs)} · ${format.points(b.protein)} · '
                    '${format.points(b.fat)}',
                  ),
                  trailing: Text('${format.points(b.total)} ${s.pointsShort}'),
                  onTap: () => Navigator.pop(
                    context,
                    MacroFitTarget(
                      b,
                      person.name.isEmpty
                          ? mealSlotLabel(context, slot)
                          : '${mealSlotLabel(context, slot)} · ${person.name}',
                    ),
                  ),
                ),
              ),
        ],
      ),
    );
  }
}
