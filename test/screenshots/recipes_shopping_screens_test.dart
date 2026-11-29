import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:opennutritracker/core/data/data_source/recipe_data_source.dart';
import 'package:opennutritracker/core/data/dbo/recipe_dbo.dart';
import 'package:opennutritracker/core/data/repository/recipe_repository.dart';
import 'package:opennutritracker/core/domain/entity/recipe_entity.dart';
import 'package:opennutritracker/core/domain/usecase/compute_recipe_nutrition_usecase.dart';
import 'package:opennutritracker/core/domain/usecase/save_recipe_usecase.dart';
import 'package:opennutritracker/core/utils/energy_unit_provider.dart';
import 'package:opennutritracker/core/utils/locator.dart';
import 'package:opennutritracker/features/food_db/domain/food_database.dart';
import 'package:opennutritracker/features/food_knowledge/domain/food_knowledge.dart';
import 'package:opennutritracker/features/planner/data/planner_data_source.dart';
import 'package:opennutritracker/features/planner/domain/entity/planner_entities.dart';
import 'package:opennutritracker/features/planner/presentation/shopping_list_screen.dart';
import 'package:opennutritracker/features/recipes/domain/catalogue_recipe.dart';
import 'package:opennutritracker/features/recipes/presentation/bloc/recipe_builder_bloc.dart';
import 'package:opennutritracker/features/recipes/presentation/screens/recipe_builder_screen.dart';
import 'package:opennutritracker/features/recipes/presentation/screens/recipe_catalogue_screen.dart';
import 'package:opennutritracker/features/recipes/presentation/screens/ai_recipe_screen.dart';
import 'package:opennutritracker/features/recipes/presentation/widgets/macro_fit_sheet.dart';
import 'package:opennutritracker/features/points/domain/entity/meal_slot.dart';
import 'package:opennutritracker/core/utils/calc/points_calc.dart';
import 'package:opennutritracker/features/menu_import/data/menu_food_matcher.dart';
import 'package:opennutritracker/features/menu_generator/data/menu_generator_sources.dart';
import 'package:opennutritracker/features/menu_generator/domain/menu_generator.dart';
import 'package:opennutritracker/features/menu_import/presentation/menu_import_review_screen.dart';
import 'package:opennutritracker/features/menu_import/data/remote_menu_extractor.dart';
import 'package:opennutritracker/features/menu_import/domain/imported_recipe.dart';
import 'package:opennutritracker/core/utils/ai_credential_storage.dart';
import 'package:http/http.dart' as http;
import 'package:opennutritracker/features/sync/data/household_store.dart';
import 'package:opennutritracker/features/sync/domain/household.dart';
import 'package:opennutritracker/features/sync/domain/sync_backend.dart';
import 'package:opennutritracker/features/travel/data/travel_mode_store.dart';
import 'package:provider/provider.dart';

import '../features/points/points_test_support.dart';
import '../helpers/fake_hive_db_provider.dart';
import 'eatpoint_screens_test.dart' show demoSlots, seedMonth;
import 'screenshot_support.dart';

class _KeyedBox extends MemoryStringBox {
  @override
  Iterable<dynamic> get keys => data.keys;
}

class _NoSecrets extends Fake implements FlutterSecureStorage {}

class _Repo extends Fake implements RecipeRepository {
  final saved = <RecipeEntity>[];

  @override
  Future<void> saveRecipe(RecipeEntity recipe) async => saved.add(recipe);

  @override
  List<RecipeEntity> getAllRecipes() => saved;
}

class _NoRecipes extends Fake implements RecipeDataSource {
  @override
  RecipeDBO? getRecipeById(String id) => null;
}

class _NoCredentials extends Fake implements AiCredentialStorage {}

/// A Spanish recipe Gemini wrote to "cena vegana rápida con garbanzos y
/// espinacas", kept to render the screen without the network.
const _geminiAnswer = r'''{
  "name": "Garbanzos salteados con espinacas",
  "description": "Una cena vegana rápida, nutritiva y llena de sabor lista en pocos minutos.",
  "servings": 2,
  "prep_minutes": 5,
  "cook_minutes": 10,
  "rest_minutes": 0,
  "tags": [
    "Cena",
    "Vegana",
    "Rápida",
    "Saludable"
  ],
  "ingredients": [
    {
      "name": "Garbanzos cocidos de bote",
      "grams": 400,
      "kcal100": 90,
      "carbs100": 13.0,
      "protein100": 6.0,
      "fat100": 2.2
    },
    {
      "name": "Espinacas frescas",
      "grams": 150,
      "kcal100": 23,
      "carbs100": 3.6,
      "protein100": 2.9,
      "fat100": 0.4
    },
    {
      "name": "Cebolla",
      "grams": 80,
      "kcal100": 40,
      "carbs100": 9.0,
      "protein100": 1.1,
      "fat100": 0.1
    },
    {
      "name": "Ajo",
      "grams": 10,
      "kcal100": 149,
      "carbs100": 33.0,
      "protein100": 6.4,
      "fat100": 0.5
    },
    {
      "name": "Aceite de oliva virgen extra",
      "grams": 20,
      "kcal100": 884,
      "carbs100": 0.0,
      "protein100": 0.0,
      "fat100": 100.0
    },
    {
      "name": "Tomate triturado",
      "grams": 100,
      "kcal100": 32,
      "carbs100": 5.0,
      "protein100": 1.5,
      "fat100": 0.2
    }
  ],
  "to_taste": [
    "Sal",
    "Pimienta negra molida",
    "Comino en polvo",
    "Pimentón dulce"
  ],
  "steps": [
    "Pica finamente la cebolla y el ajo.",
    "Calienta el aceite de oliva en una sartén grande a fuego medio y sofríe la cebolla y el ajo durante 3 minutos hasta que estén tiernos.",
    "Añade el tomate triturado, el comino y el pimentón dulce, y cocina el sofrito durante 2 minutos.",
    "Incorpora los garbanzos enjuagados y escurridos, y remueve bien para que absorban los sabores.",
    "Agrega las espinacas frescas poco a poco y saltea durante 3 o 4 minutos hasta que reduzcan su volumen.",
    "Salpimienta al gusto y sirve caliente."
  ]
}''';

class _CannedExtractor extends RemoteMenuExtractor {
  _CannedExtractor() : super(http.Client(), _NoCredentials());

  @override
  Future<ImportedRecipe> recipeFromIdea(String idea, String language) async =>
      RemoteMenuExtractor.parseRecipe(_geminiAnswer);
}

/// EatPoint 0.7: the cookbook, a recipe, a copy in the editor, and the
/// shopping list of any week, shared with the household.
void main() {
  final now = DateTime.now();
  final today = DateTime(now.year, now.month, now.day);
  late FoodDatabase foods;
  late PlannerDataSource planner;
  late _Repo repo;

  setUpAll(() {
    final manifest =
        jsonDecode(File('data/food_db/manifest.json').readAsStringSync())
            as Map<String, dynamic>;
    foods = FoodDatabase.parseGzip(
      File('data/food_db/${manifest['file']}').readAsBytesSync(),
    );
  });

  setUp(() async {
    FoodKnowledge.setInstance(
      FoodKnowledge.parse(File(FoodKnowledge.assetPath).readAsStringSync()),
    );
    FoodDatabase.setInstance(foods);
    await locator.reset();
    final box = _KeyedBox();
    final source = registerPointsLocator(box: box);
    await source.saveSettings(
      (await source.getSettings()).copyWith(
        mealSlots: () => demoSlots,
        budgetGuideAcknowledged: true,
      ),
    );
    final db = FakeHiveDBProvider(pointsSettingsBox: box);
    planner = PlannerDataSource(db);
    locator.registerSingleton<PlannerDataSource>(planner);
    locator.registerSingleton<TravelModeStore>(TravelModeStore(db));
    locator.registerSingleton<RecipeDataSource>(_NoRecipes());
    repo = _Repo();
    locator.registerSingleton<RecipeRepository>(repo);
    final compute = ComputeRecipeNutritionUseCase();
    final save = SaveRecipeUseCase(repo, compute);
    locator.registerSingleton<SaveRecipeUseCase>(save);
    locator.registerFactory<RecipeBuilderBloc>(
      () => RecipeBuilderBloc(compute, save),
    );
    final household = HouseholdStore(db, _NoSecrets());
    await household.saveHousehold(
      Household(
        householdId: '0123456789abcdef0123456789abcdef',
        memberId: 'aaaaaaaaaaaaaaaa',
        memberName: 'Ann',
        backend: const SyncBackendConfig(
          kind: SyncBackendKind.webdav,
          url: 'https://example.org/dav',
        ),
        lastSyncAt: now.subtract(const Duration(minutes: 2)),
      ),
    );
    locator.registerSingleton<HouseholdStore>(household);
  });

  tearDown(() async {
    FoodDatabase.setInstance(null);
    await locator.reset();
  });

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

    testWidgets('cookbook ($tag)', (tester) async {
      await loadAppFonts();
      usePhone(tester);
      await tester.pumpWidget(app(locale, const RecipeCatalogueScreen()));
      await settle(tester);
      await capture(tester, '$tag/cookbook');
    }, skip: !screenshotsEnabled);

    testWidgets('recipe ($tag)', (tester) async {
      await loadAppFonts();
      usePhone(tester);
      final tacos = foods.recipeByCode(
        'eatpoint-recipe:tacos-pollo-pico-gallo',
      )!;
      await tester.pumpWidget(
        app(locale, CatalogueRecipeScreen(recipe: tacos)),
      );
      await settle(tester);
      await capture(tester, '$tag/recipe');
      await tester.drag(find.byType(Scrollable).first, const Offset(0, -700));
      await tester.pumpAndSettle();
      await capture(tester, '$tag/recipe_method');
    }, skip: !screenshotsEnabled);

    testWidgets('swap ingredients ($tag)', (tester) async {
      await loadAppFonts();
      usePhone(tester);
      final tacos = foods.recipeByCode(
        'eatpoint-recipe:tacos-pollo-pico-gallo',
      )!;
      await tester.pumpWidget(
        app(locale, CatalogueRecipeScreen(recipe: tacos)),
      );
      await settle(tester);
      await tester.ensureVisible(id('catalogue-ingredient-1'));
      await tester.pumpAndSettle();
      await tester.tap(id('catalogue-ingredient-1'));
      await tester.pumpAndSettle();
      await capture(tester, '$tag/recipe_swap_sheet');
      await tester.tap(id('swap-option-e:235'));
      await tester.pumpAndSettle();
      await tester.ensureVisible(id('catalogue-ingredient-3'));
      await tester.pumpAndSettle();
      await tester.tap(id('catalogue-ingredient-3'));
      await tester.pumpAndSettle();
      await tester.tap(id('swap-remove'));
      await tester.pumpAndSettle();
      await tester.drag(find.byType(Scrollable).first, const Offset(0, 3000));
      await tester.pumpAndSettle();
      await tester.drag(find.byType(Scrollable).first, const Offset(0, -330));
      await tester.pumpAndSettle();
      await capture(tester, '$tag/recipe_swapped');
    }, skip: !screenshotsEnabled);

    testWidgets('fit a recipe to my macros ($tag)', (tester) async {
      await loadAppFonts();
      usePhone(tester);
      final slots = MealSlot.builtIn();
      MacroFitSheet.debugPeople = [
        MacroFitPerson(
          name: '',
          slots: slots,
          budgets: const {
            'breakfast': MacroPoints(carbs: 2.4, protein: 1.2, fat: 0.9),
            'lunch': MacroPoints(carbs: 3.2, protein: 2.4, fat: 1.4),
            'dinner': MacroPoints(carbs: 2.2, protein: 2, fat: 1.2),
            'snack': MacroPoints(carbs: 1, protein: 0.6, fat: 0.4),
          },
        ),
        MacroFitPerson(
          memberId: 'bbbbbbbbbbbbbbbb',
          name: 'Leo',
          slots: slots,
          budgets: const {
            'breakfast': MacroPoints(carbs: 3, protein: 1.6, fat: 1.1),
            'lunch': MacroPoints(carbs: 4.4, protein: 3.2, fat: 1.8),
            'dinner': MacroPoints(carbs: 3, protein: 2.8, fat: 1.5),
          },
        ),
      ];
      addTearDown(() => MacroFitSheet.debugPeople = null);
      final pasta = foods.recipeByCode('eatpoint-recipe:pasta-pesto-pollo')!;
      await tester.pumpWidget(
        app(locale, CatalogueRecipeScreen(recipe: pasta)),
      );
      await settle(tester);
      await tester.ensureVisible(id('catalogue-fit'));
      await tester.pumpAndSettle();
      await tester.tap(id('catalogue-fit'));
      await tester.pumpAndSettle();
      await tester.tap(id('fit-person-1'));
      await tester.pumpAndSettle();
      await capture(tester, '$tag/recipe_fit_sheet');
      await tester.tap(id('fit-slot-lunch'));
      await tester.pumpAndSettle();
      await tester.drag(find.byType(Scrollable).first, const Offset(0, 3000));
      await tester.pumpAndSettle();
      await tester.drag(find.byType(Scrollable).first, const Offset(0, -300));
      await tester.pumpAndSettle();
      await capture(tester, '$tag/recipe_fitted');
    }, skip: !screenshotsEnabled);

    testWidgets('recipe copy in the editor ($tag)', (tester) async {
      await loadAppFonts();
      usePhone(tester);
      final tacos = foods.recipeByCode(
        'eatpoint-recipe:tacos-pollo-pico-gallo',
      )!;
      final draft = CatalogueRecipe.toRecipeEntity(
        tacos,
        foods,
        tag,
        toTasteLabel: (items) =>
            tag == 'es' ? 'Al gusto: $items.' : 'To taste: $items.',
      );
      await tester.pumpWidget(
        app(
          locale,
          Builder(
            builder: (context) => Scaffold(
              body: Center(
                child: FilledButton(
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute(
                      settings: RouteSettings(
                        arguments: RecipeBuilderArguments(existing: draft),
                      ),
                      builder: (_) =>
                          ChangeNotifierProvider<EnergyUnitProvider>(
                            create: (_) => EnergyUnitProvider(),
                            child: const RecipeBuilderScreen(),
                          ),
                    ),
                  ),
                  child: const Text('open'),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('open'));
      await settle(tester);
      await tester.drag(find.byType(Scrollable).first, const Offset(0, -260));
      await tester.pumpAndSettle();
      await capture(tester, '$tag/recipe_editor_times');
      await tester.scrollUntilVisible(
        id('recipe-builder-steps'),
        400,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.drag(find.byType(Scrollable).first, const Offset(0, -300));
      await tester.pumpAndSettle();
      await capture(tester, '$tag/recipe_editor_steps');
    }, skip: !screenshotsEnabled);

    testWidgets('recipe with AI ($tag)', (tester) async {
      await loadAppFonts();
      usePhone(tester);
      await tester.pumpWidget(
        app(
          locale,
          AiRecipeScreen(
            extractor: _CannedExtractor(),
            matcher: MenuFoodMatcher(searchDatabases: false, languageCode: tag),
          ),
        ),
      );
      await settle(tester);
      await tester.tap(id('ai-recipe-source'));
      await tester.tap(find.byIcon(Icons.lightbulb_outline));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.descendant(
          of: id('ai-recipe-idea'),
          matching: find.byType(TextField),
        ),
        tag == 'es'
            ? 'Cena vegana rápida con garbanzos y espinacas'
            : 'Quick vegan dinner with chickpeas and spinach',
      );
      await tester.tap(id('ai-recipe-wish-quick'));
      await tester.pumpAndSettle();
      await capture(tester, '$tag/ai_recipe_idea');
      await tester.tap(id('ai-recipe-create'));
      await tester.pumpAndSettle();
      await tester.tap(find.byType(FilledButton).last);
      await settle(tester);
      await tester.drag(find.byType(Scrollable).first, const Offset(0, -520));
      await tester.pumpAndSettle();
      await capture(tester, '$tag/ai_recipe_result');
    }, skip: !screenshotsEnabled);

    testWidgets('generated menu with recipes ($tag)', (tester) async {
      await loadAppFonts();
      usePhone(tester);
      final knowledge = FoodKnowledge.instance!;
      final generated = MenuGenerator.generate(
        slots: demoSlots,
        nameOf: (slot) => slot.name ?? slot.baseType.name,
        pool: [
          for (final f in knowledge.foods)
            GenFood.of(f.toMealEntity(tag), knowledge: knowledge),
        ],
        recipes: MenuGeneratorPool.recipes(
          knowledge,
          tag,
          database: foods,
          own: const [],
        ),
        options: MenuGeneratorOptions(
          days: [for (var i = 0; i < 7; i++) today.add(Duration(days: i))],
          seed: 4,
          efficient: true,
          languageCode: tag,
        ),
      );
      await tester.pumpWidget(
        app(
          locale,
          MenuImportReviewScreen(
            menu: generated.menu,
            slots: demoSlots,
            initialWeek: today,
            matcher: GeneratedFoodMatcher(
              generated.foods,
              languageCode: tag,
              searchDatabases: false,
            ),
          ),
        ),
      );
      await settle(tester);
      await settle(tester);
      await tester.drag(find.byType(Scrollable).first, const Offset(0, -1250));
      await tester.pumpAndSettle();
      await capture(tester, '$tag/generated_recipes');
    }, skip: !screenshotsEnabled);

    testWidgets('shopping list of any week ($tag)', (tester) async {
      await loadAppFonts();
      usePhone(tester);
      await seedMonth(planner, today);
      final week = DayPlan.weekStart(today);
      await planner.saveShopping(
        week,
        const ShoppingListState()
            .addManual(
              ShoppingItem(
                key: 'manual|${tag == 'es' ? 'cafe' : 'coffee'}',
                name: tag == 'es' ? 'Café' : 'Coffee',
                amount: 250,
                unit: 'g',
                aisle: ShoppingAisle.drinks,
                manual: true,
              ),
            )
            .toggle('manual|${tag == 'es' ? 'cafe' : 'coffee'}', by: 'Ann'),
      );
      await tester.pumpWidget(app(locale, ShoppingListScreen(weekOf: today)));
      await settle(tester);
      await capture(tester, '$tag/shopping_week');

      await tester.tap(id('shopping-other-weeks'));
      await tester.pumpAndSettle();
      await capture(tester, '$tag/shopping_other_weeks');
    }, skip: !screenshotsEnabled);
  }
}
