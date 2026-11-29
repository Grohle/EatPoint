import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:opennutritracker/core/data/repository/intake_repository.dart';
import 'package:opennutritracker/core/domain/entity/intake_entity.dart';
import 'package:opennutritracker/core/domain/entity/intake_type_entity.dart';
import 'package:opennutritracker/core/utils/calc/points_calc.dart';
import 'package:opennutritracker/core/utils/energy_unit_provider.dart';
import 'package:opennutritracker/core/utils/locator.dart';
import 'package:opennutritracker/features/food_knowledge/domain/food_knowledge.dart';
import 'package:opennutritracker/features/home/presentation/bloc/home_bloc.dart';
import 'package:opennutritracker/features/meal_detail/presentation/bloc/meal_detail_bloc.dart';
import 'package:opennutritracker/features/menu_generator/data/fixed_foods_store.dart';
import 'package:opennutritracker/features/menu_generator/presentation/menu_generator_screen.dart';
import 'package:opennutritracker/features/planner/data/planner_data_source.dart';
import 'package:opennutritracker/features/planner/domain/entity/planner_entities.dart';
import 'package:opennutritracker/features/planner/presentation/planner_calendar_screen.dart';
import 'package:opennutritracker/features/planner/presentation/planner_screen.dart';
import 'package:opennutritracker/features/sync/data/household_store.dart';
import 'package:opennutritracker/features/sync/domain/household.dart';
import 'package:opennutritracker/features/sync/domain/household_menu.dart';
import 'package:opennutritracker/features/sync/domain/sync_backend.dart';
import 'package:opennutritracker/features/travel/data/travel_mode_store.dart';
import 'package:provider/provider.dart';

import '../features/points/points_test_support.dart';
import '../helpers/fake_hive_db_provider.dart';
import 'eatpoint_screens_test.dart'
    show
        demoSlots,
        seedMonth,
        item,
        oats,
        milk,
        toast,
        yogurt,
        banana,
        chicken,
        rice,
        salad,
        salmon,
        potato;
import 'screenshot_support.dart';

class _KeyedBox extends MemoryStringBox {
  @override
  Iterable<dynamic> get keys => data.keys;
}

class _NoSecrets extends Fake implements FlutterSecureStorage {}

class _Diary extends Fake implements IntakeRepository {
  final List<IntakeEntity> intakes;
  _Diary(this.intakes);

  @override
  Future<List<IntakeEntity>> getIntakeByDateAndType(
    IntakeTypeEntity type,
    DateTime date, {
    int dayStartOffsetHours = 0,
    int dayStartOffsetMinutes = 0,
  }) async => [for (final i in intakes) if (i.type == type) i];
}

class _NoMealDetail extends Fake implements MealDetailBloc {}

class _NoHome extends Fake implements HomeBloc {}

const _leo = 'bbbbbbbbbbbbbbbb';

/// EatPoint 0.6: the Menu tab (plan and diary in each meal), whose menu,
/// planning, the calendar's day and the generator.
void main() {
  final now = DateTime.now();
  final today = DateTime(now.year, now.month, now.day);
  late FakeHiveDBProvider db;

  setUp(() async {
    FoodKnowledge.setInstance(
      FoodKnowledge.parse(File(FoodKnowledge.assetPath).readAsStringSync()),
    );
    await locator.reset();
    final box = _KeyedBox();
    final source = registerPointsLocator(box: box);
    await source.saveSettings(
      (await source.getSettings()).copyWith(
        mealSlots: () => demoSlots,
        budgetGuideAcknowledged: true,
      ),
    );
    db = FakeHiveDBProvider(pointsSettingsBox: box);
    final planner = PlannerDataSource(db);
    locator.registerSingleton<PlannerDataSource>(planner);
    locator.registerSingleton<TravelModeStore>(TravelModeStore(db));
    await seedMonth(planner, today);
    // Breakfast logged from the menu, and a coffee logged by hand.
    final day = planner.getDay(today);
    await planner.saveDay(
      day.withMeal('breakfast', [item(oats, 50), item(milk, 250)]).withLogged(
        'breakfast',
        true,
      ),
    );
    IntakeEntity logged(String id, PlannedItem p) => IntakeEntity(
      id: id,
      unit: p.unit,
      amount: p.amount,
      type: IntakeTypeEntity.breakfast,
      meal: p.meal,
      dateTime: today,
    );
    locator.registerSingleton<IntakeRepository>(
      _Diary([
        logged('i1', item(oats, 50)),
        logged('i2', item(milk, 250)),
        logged('i3', item(banana, 120)),
      ]),
    );
    locator.registerSingleton<MealDetailBloc>(_NoMealDetail());
    locator.registerSingleton<HomeBloc>(_NoHome());

    final household = HouseholdStore(db, _NoSecrets());
    await household.saveHousehold(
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
    await household.saveMember(
      MemberSnapshot(
        memberId: _leo,
        name: 'Leo',
        updatedAt: today,
        profile: MemberProfile(
          allowEdits: true,
          slots: [
            for (final s in demoSlots)
              if (s.id != 'm-midmorning')
                MemberSlot(id: s.id, baseType: s.baseType),
          ],
          budgets: {
            for (final s in demoSlots)
              s.id: const MacroPoints(carbs: 2.5, protein: 1.5, fat: 1),
          },
        ),
        days: [
          DayPlan(date: today, meals: {
            'breakfast': [item(toast, 60), item(yogurt, 125)],
            'lunch': [item(chicken, 160), item(rice, 200), item(salad, 100)],
            'snack': [item(banana, 120)],
            'dinner': [item(salmon, 150), item(potato, 220)],
          }),
        ],
      ),
    );
    locator.registerSingleton<HouseholdStore>(household);
  });

  tearDown(() => locator.reset());

  Widget app(Locale locale, Widget home) => screenshotApp(
    locale: locale,
    home: ChangeNotifierProvider<EnergyUnitProvider>(
      create: (_) => EnergyUnitProvider(),
      child: home,
    ),
  );

  Future<void> settle(WidgetTester tester) async {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 80)),
    );
    await tester.pumpAndSettle();
  }

  Finder id(String identifier) => find.byWidgetPredicate(
    (w) => w is Semantics && w.properties.identifier == identifier,
  );

  for (final locale in screenshotLocales) {
    final tag = locale.languageCode;

    testWidgets('menu tab ($tag)', (tester) async {
      await loadAppFonts();
      usePhone(tester);
      await tester.pumpWidget(
        app(locale, PlannerScreen(initialDay: today, embedded: true)),
      );
      await settle(tester);
      await capture(tester, '$tag/menu_tab');

      await tester.tap(id('planner-plan-menu'));
      await tester.pumpAndSettle();
      await capture(tester, '$tag/plan_menu');
      await tester.tapAt(const Offset(200, 40));
      await tester.pumpAndSettle();

      await tester.tap(id('planner-viewing'));
      await tester.pumpAndSettle();
      await tester.tap(id('planner-shared-meals'));
      await tester.pumpAndSettle();
      await capture(tester, '$tag/whose_menu');
      await tester.tap(id('planner-view-$_leo'));
      await settle(tester);
      await capture(tester, '$tag/member_menu');
    }, skip: !screenshotsEnabled);

    testWidgets('calendar day ($tag)', (tester) async {
      await loadAppFonts();
      usePhone(tester);
      await tester.pumpWidget(
        app(locale, PlannerCalendarScreen(initialDay: today)),
      );
      await settle(tester);
      await tester.tap(id('planner-calendar-${DayPlan.dateKey(today)}'));
      await tester.pumpAndSettle();
      await capture(tester, '$tag/calendar_day');
    }, skip: !screenshotsEnabled);

    testWidgets('generator ($tag)', (tester) async {
      await loadAppFonts();
      usePhone(tester);
      final store = FixedFoodsStore(db);
      await store.save({
        'breakfast': [item(milk, 250), item(toast, 60)],
      });
      locator.registerSingleton<FixedFoodsStore>(store);
      await tester.pumpWidget(
        app(locale, MenuGeneratorScreen(initialDay: today)),
      );
      await settle(tester);
      await tester.drag(find.byType(Scrollable).first, const Offset(0, -620));
      await tester.pumpAndSettle();
      await capture(tester, '$tag/generator');
      await tester.scrollUntilVisible(
        id('generator-source'),
        -200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();
      await tester.tap(id('generator-source-recipes'));
      await tester.pumpAndSettle();
      await tester.drag(find.byType(Scrollable).first, const Offset(0, 200));
      await tester.pumpAndSettle();
      await capture(tester, '$tag/generator_source');
      await tester.scrollUntilVisible(
        id('generator-with-$_leo'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.ensureVisible(id('generator-with-$_leo'));
      await tester.pumpAndSettle();
      await tester.tap(id('generator-with-$_leo'));
      await tester.pumpAndSettle();
      await tester.drag(find.byType(Scrollable).first, const Offset(0, -200));
      await tester.pumpAndSettle();
      await capture(tester, '$tag/generator_people');
    }, skip: !screenshotsEnabled);
  }
}
