import 'dart:io';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:opennutritracker/core/utils/calc/points_calc.dart';
import 'package:opennutritracker/core/utils/locator.dart';
import 'package:opennutritracker/features/diet_profile/domain/diet_profile.dart';
import 'package:opennutritracker/features/menu_generator/domain/menu_generator.dart';
import 'package:opennutritracker/features/food_knowledge/domain/food_knowledge.dart';
import 'package:opennutritracker/features/planner/data/shared_meals.dart';
import 'package:opennutritracker/features/planner/domain/entity/planner_entities.dart';
import 'package:opennutritracker/features/points/domain/entity/meal_slot.dart';
import 'package:opennutritracker/features/sync/data/household_store.dart';
import 'package:opennutritracker/features/sync/domain/household.dart';
import 'package:opennutritracker/features/sync/domain/household_menu.dart';
import 'package:opennutritracker/features/sync/domain/sync_backend.dart';

import '../../helpers/fake_hive_db_provider.dart';
import '../points/points_test_support.dart';

class _KeyedBox extends MemoryStringBox {
  @override
  Iterable<dynamic> get keys => data.keys;
}

class _NoSecrets extends Fake implements FlutterSecureStorage {}

/// EatPoint: "the same meals for the whole household".
void main() {
  late FoodKnowledge knowledge;
  late HouseholdStore store;
  final day = DateTime(2026, 12, 1);
  final slots = MealSlot.builtIn();

  MemberProfile profile({
    bool allowEdits = true,
    DietStyle diet = DietStyle.omnivore,
    double scale = 1,
  }) => MemberProfile(
    allowEdits: allowEdits,
    diet: DietProfile(diet: diet),
    slots: [
      for (final slot in slots)
        MemberSlot(id: slot.id, baseType: slot.baseType),
    ],
    budgets: {
      for (final slot in slots)
        slot.id: MacroPoints(
          carbs: 4 * scale,
          protein: 3 * scale,
          fat: 2 * scale,
        ),
    },
  );

  PlannedItem item(String concept, double grams) {
    final food = knowledge.foods.firstWhere((f) => f.conceptId == concept);
    return PlannedItem(
      id: '$concept-$grams',
      meal: food.toMealEntity('es'),
      amount: grams,
      unit: 'g',
    );
  }

  setUp(() async {
    await locator.reset();
    knowledge = FoodKnowledge.parse(
      File(FoodKnowledge.assetPath).readAsStringSync(),
    );
    FoodKnowledge.setInstance(knowledge);
    store = HouseholdStore(
      FakeHiveDBProvider(pointsSettingsBox: _KeyedBox()),
      _NoSecrets(),
    );
    await store.saveHousehold(
      const Household(
        householdId: '0123456789abcdef0123456789abcdef',
        memberId: 'aaaaaaaaaaaaaaaa',
        memberName: 'Ann',
        backend: SyncBackendConfig(
          kind: SyncBackendKind.webdav,
          url: 'https://example.org/dav',
        ),
      ),
    );
    for (final m in [
      MemberSnapshot(
        memberId: 'bbbbbbbbbbbbbbbb',
        name: 'Bo',
        updatedAt: day,
        profile: profile(diet: DietStyle.vegetarian, scale: 1.5),
      ),
      MemberSnapshot(
        memberId: 'cccccccccccccccc',
        name: 'Cy',
        updatedAt: day,
        profile: profile(allowEdits: false),
      ),
    ]) {
      await store.saveMember(m);
    }
    locator.registerSingleton<HouseholdStore>(store);
  });

  tearDown(() => locator.reset());

  Future<int> share(DayPlan before, DayPlan after) => SharedMeals.share(
    before: before,
    after: after,
    mySlots: slots,
    languageCode: 'es',
    myBudgetsOverride: {
      for (final slot in slots)
        slot.id: const MacroPoints(carbs: 4, protein: 3, fat: 2),
    },
  );

  test('off by default: nothing is shared', () async {
    expect(store.sharedMeals, isFalse);
    final after = DayPlan.empty(day).withMeal('lunch', [item('rice', 80)]);
    expect(await share(DayPlan.empty(day), after), 0);
    expect(store.pendingEdits(), isEmpty);
  });

  test('a changed meal goes to whoever allows edits, in their portion and '
      'diet', () async {
    await store.setSharedMeals(true);
    expect(SharedMeals.members.map((m) => m.name), ['Bo']);
    final lunch = [item('chicken_breast', 150), item('rice', 80)];
    final after = DayPlan.empty(
      day,
    ).withMeal('lunch', lunch).withMeal('breakfast', [item('oats', 50)]);
    final before = DayPlan.empty(day).withMeal('breakfast', [item('oats', 50)]);
    expect(await share(before, after), 1);

    final edits = store.pendingEdits();
    // Only the meal that changed, only for Bo.
    expect(edits, hasLength(1));
    final edit = edits.single;
    expect(edit.memberId, 'bbbbbbbbbbbbbbbb');
    expect(edit.slotId, 'lunch');
    expect(edit.date, day);
    expect(edit.by, 'Ann');
    final names = edit.items.map((i) => i.meal.name).toList();
    // Rice as it is; chicken swapped for something a vegetarian eats.
    expect(names, contains(after.itemsFor('lunch')[1].meal.name));
    expect(names, isNot(contains(after.itemsFor('lunch')[0].meal.name)));
    // Bo's lunch budget is half as big again: so is the rice.
    final rice = edit.items.firstWhere(
      (i) => i.meal.name == after.itemsFor('lunch')[1].meal.name,
    );
    expect(rice.amount, greaterThan(80));
    // Shown in Bo's cached menu here at once.
    final bo = store.otherMembers().firstWhere((m) => m.name == 'Bo');
    expect(bo.dayFor(day)!.itemsFor('lunch'), isNotEmpty);
  });

  test('a meal emptied is emptied for them too', () async {
    await store.setSharedMeals(true);
    final lunch = DayPlan.empty(day).withMeal('lunch', [item('rice', 80)]);
    await share(DayPlan.empty(day), lunch);
    expect(
      store
          .otherMembers()
          .firstWhere((m) => m.name == 'Bo')
          .dayFor(day)!
          .itemsFor('lunch'),
      isNotEmpty,
    );
    await share(lunch, lunch.withMeal('lunch', const []));
    expect(
      store
          .otherMembers()
          .firstWhere((m) => m.name == 'Bo')
          .dayFor(day)!
          .itemsFor('lunch'),
      isEmpty,
    );
  });
}
