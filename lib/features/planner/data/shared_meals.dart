import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:opennutritracker/core/utils/calc/points_calc.dart';
import 'package:opennutritracker/core/utils/id_generator.dart';
import 'package:opennutritracker/core/utils/locator.dart';
import 'package:opennutritracker/features/diet_profile/domain/diet_checker.dart';
import 'package:opennutritracker/features/food_knowledge/domain/food_knowledge.dart';
import 'package:opennutritracker/features/menu_generator/data/menu_generator_sources.dart';
import 'package:opennutritracker/features/menu_generator/domain/member_menu_adapter.dart';
import 'package:opennutritracker/features/menu_generator/domain/menu_generator.dart';
import 'package:opennutritracker/features/menu_import/domain/imported_menu.dart';
import 'package:opennutritracker/features/planner/domain/entity/planner_entities.dart';
import 'package:opennutritracker/features/points/domain/entity/meal_slot.dart';
import 'package:opennutritracker/features/points/domain/usecase/get_points_budget_usecase.dart';
import 'package:opennutritracker/features/sync/data/household_store.dart';
import 'package:opennutritracker/features/sync/domain/household.dart';
import 'package:opennutritracker/features/sync/domain/household_auto_sync.dart';
import 'package:opennutritracker/features/sync/domain/household_menu.dart';
import 'package:opennutritracker/features/sync/presentation/member_day_screen.dart';

/// EatPoint: "the same meals for the whole household". When it is on,
/// each meal the user plans for themselves is also planned for every
/// member who lets others edit their menu: the same dishes in their meal
/// of the same kind, in their portion (fitted to their points) and with
/// what their diet rules out swapped. A meal the user empties is emptied
/// for them too. It reaches their phones on the next sync.
///
/// Only the user's own changes are shared, never an edit that came from
/// another phone, so two phones with it on don't echo each other.
class SharedMeals {
  SharedMeals._();

  static HouseholdStore? get _store =>
      locator.isRegistered<HouseholdStore>() &&
          locator<HouseholdStore>().getHousehold() != null
      ? locator<HouseholdStore>()
      : null;

  /// Whether there is a household to share with.
  static bool get available => _store != null;

  static bool get enabled => _store?.sharedMeals ?? false;

  /// The members whose menus follow the user's.
  static List<MemberSnapshot> get members => [
    for (final m in _store?.otherMembers() ?? const <MemberSnapshot>[])
      if (m.allowsEdits && m.profile != null) m,
  ];

  /// Shares the meals that changed between [before] and [after] (one day
  /// of the user's menu). Returns how many members got them.
  static Future<int> share({
    required DayPlan before,
    required DayPlan after,
    required List<MealSlot> mySlots,
    required String languageCode,
    @visibleForTesting Map<String, MacroPoints>? myBudgetsOverride,
  }) async {
    final store = _store;
    if (store == null || !store.sharedMeals) return 0;
    final changed = [
      for (final slot in mySlots)
        if (!_same(before.itemsFor(slot.id), after.itemsFor(slot.id))) slot,
    ];
    final members = SharedMeals.members;
    if (changed.isEmpty || members.isEmpty) return 0;
    final by = store.getHousehold()?.memberName ?? '';
    final knowledge = FoodKnowledge.instance;
    if (knowledge == null) return 0;
    final pool = await MenuGeneratorPool.build(knowledge, languageCode);
    final foods = <String, GenFood>{
      for (final slot in changed)
        for (final item in after.itemsFor(slot.id))
          _name(item): GenFood.of(item.meal, knowledge: knowledge),
    };
    // The user's points per meal, to size each member's portion.
    final myBudgets =
        myBudgetsOverride ??
        (locator.isRegistered<GetPointsBudgetUsecase>()
            ? (await locator<GetPointsBudgetUsecase>().getBudget()).perSlot
            : const <String, MacroPoints>{});
    ImportedMenu menuFor(double Function(MealSlot) scale) => ImportedMenu([
      ImportedDay(
        date: after.date,
        meals: [
          for (final slot in changed)
            if (after.itemsFor(slot.id).isNotEmpty)
              ImportedMeal(
                label: _key(slot),
                foods: [
                  for (final item in after.itemsFor(slot.id))
                    ImportedFood(
                      name: _name(item),
                      amount: item.amount * scale(slot),
                      unit: item.unit,
                    ),
                ],
              ),
        ],
      ),
    ]);
    for (final member in members) {
      final theirSlots = memberSlots(member, null);
      final diet = member.profile?.diet;
      final theirBudgets = member.profile?.budgets ?? const {};
      // Their portion: the user's amounts times their meal's points over
      // the user's (the same when either is unknown).
      double scale(MealSlot slot) {
        final mine = myBudgets[slot.id]?.total ?? 0;
        final theirSlot = MemberMenuAdapter.matchingSlot(
          slot,
          mySlots,
          theirSlots,
        );
        final theirs = theirBudgets[theirSlot?.id]?.total ?? 0;
        return mine > 0 && theirs > 0 ? theirs / mine : 1;
      }

      final meals = MemberMenuAdapter.adapt(
        menu: menuFor(scale),
        foods: foods,
        mySlots: mySlots,
        myNameOf: _key,
        theirSlots: theirSlots,
        theirBudgets: theirBudgets,
        pool: pool,
        them: MenuCompanion(
          diet: diet?.diet ?? DietStyle.omnivore,
          checker: diet == null || diet.isEmpty ? null : DietChecker(diet),
        ),
        languageCode: languageCode,
        start: after.date,
      );
      final sent = <String>{};
      for (final meal in meals) {
        sent.add(meal.slotId);
        await store.editMemberMenu(
          MenuEdit(
            id: IdGenerator.getUniqueID(),
            memberId: member.memberId,
            date: meal.date,
            slotId: meal.slotId,
            items: meal.items,
            by: by,
            at: DateTime.now(),
          ),
        );
      }
      // Meals the user emptied: emptied for them too.
      for (final slot in changed) {
        if (after.itemsFor(slot.id).isNotEmpty) continue;
        final theirs = MemberMenuAdapter.matchingSlot(
          slot,
          mySlots,
          theirSlots,
        );
        if (theirs == null || sent.contains(theirs.id)) continue;
        if (member.dayFor(after.date)?.itemsFor(theirs.id).isEmpty ?? true) {
          continue;
        }
        await store.editMemberMenu(
          MenuEdit(
            id: IdGenerator.getUniqueID(),
            memberId: member.memberId,
            date: after.date,
            slotId: theirs.id,
            items: const [],
            by: by,
            at: DateTime.now(),
          ),
        );
      }
    }
    HouseholdAutoSync.instance.syncSoon(Duration.zero);
    return members.length;
  }

  static String _name(PlannedItem i) => i.meal.name ?? i.meal.code ?? '';

  static String _key(MealSlot slot) => 'eatpoint-shared:${slot.id}';

  static bool _same(List<PlannedItem> a, List<PlannedItem> b) =>
      jsonEncode([for (final i in a) _shape(i)]) ==
      jsonEncode([for (final i in b) _shape(i)]);

  /// What a planned food is, without its id (a copied meal is the same).
  static Map<String, Object?> _shape(PlannedItem i) => {
    'code': i.meal.code,
    'name': i.meal.name,
    'amount': i.amount,
    'unit': i.unit,
  };
}
