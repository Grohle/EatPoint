import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';
import 'package:opennutritracker/core/data/repository/recipe_repository.dart';
import 'package:opennutritracker/core/domain/entity/recipe_entity.dart';
import 'package:opennutritracker/core/domain/entity/recipe_ingredient_entity.dart';
import 'package:opennutritracker/core/domain/usecase/compute_recipe_nutrition_usecase.dart';
import 'package:opennutritracker/core/domain/usecase/save_recipe_usecase.dart';
import 'package:opennutritracker/core/utils/calc/points_calc.dart';
import 'package:opennutritracker/core/utils/energy_unit_provider.dart';
import 'package:opennutritracker/features/add_meal/domain/entity/meal_entity.dart';
import 'package:opennutritracker/features/add_meal/domain/entity/meal_nutriments_entity.dart';
import 'package:opennutritracker/features/points/domain/entity/meal_slot.dart';
import 'package:opennutritracker/features/points/domain/points_extensions.dart';
import 'package:opennutritracker/features/recipes/presentation/bloc/recipe_builder_bloc.dart';
import 'package:opennutritracker/features/recipes/presentation/screens/recipe_builder_screen.dart';
import 'package:opennutritracker/features/recipes/presentation/widgets/macro_fit_sheet.dart';
import 'package:opennutritracker/generated/l10n.dart';
import 'package:provider/provider.dart';

class _Repo extends Fake implements RecipeRepository {
  final saved = <RecipeEntity>[];

  @override
  Future<void> saveRecipe(RecipeEntity recipe) async => saved.add(recipe);
}

MealEntity _food(String name, double carbs, double protein, double fat) =>
    MealEntity(
      code: name,
      name: name,
      url: null,
      mealQuantity: null,
      mealUnit: 'g',
      servingQuantity: null,
      servingUnit: null,
      servingSize: null,
      nutriments: MealNutrimentsEntity(
        energyKcal100: carbs * 4 + protein * 4 + fat * 9,
        carbohydrates100: carbs,
        fat100: fat,
        proteins100: protein,
        sugars100: null,
        saturatedFat100: null,
        fiber100: null,
      ),
      source: MealSourceEntity.custom,
    );

RecipeIngredientEntity _ingredient(MealEntity meal, double grams) =>
    RecipeIngredientEntity(
      snapshotMeal: meal,
      amount: grams,
      unit: 'g',
      convertedAmountG: grams,
    );

/// EatPoint: the builder's "Fit to my macros".
void main() {
  late _Repo repo;

  setUp(() {
    repo = _Repo();
    final compute = ComputeRecipeNutritionUseCase();
    GetIt.instance.registerFactory<RecipeBuilderBloc>(
      () => RecipeBuilderBloc(compute, SaveRecipeUseCase(repo, compute)),
    );
  });

  tearDown(() async {
    MacroFitSheet.debugPeople = null;
    await GetIt.instance.reset();
  });

  MacroPoints serving(RecipeEntity r) {
    var total = MacroPoints.zero;
    for (final i in r.ingredients) {
      total += i.snapshotMeal.nutriments.macroPointsFor(i.convertedAmountG);
    }
    final n = r.servingsCount ?? 1;
    return MacroPoints(
      carbs: total.carbs / n,
      protein: total.protein / n,
      fat: total.fat / n,
    );
  }

  testWidgets('fits one serving to the chosen meal and saves it', (
    tester,
  ) async {
    const dinner = MacroPoints(carbs: 2, protein: 1.5, fat: 1);
    MacroFitSheet.debugPeople = [
      MacroFitPerson(
        name: '',
        slots: MealSlot.builtIn(),
        budgets: const {'dinner': dinner},
      ),
    ];
    final recipe = RecipeEntity(
      id: 'bowl-1',
      name: 'Rice bowl',
      description: null,
      ingredients: [
        _ingredient(_food('Rice', 28, 2.7, 0.3), 300),
        _ingredient(_food('Chicken', 0, 23, 2), 150),
        _ingredient(_food('Olive oil', 0, 0, 100), 20),
      ],
      totalWeightG: 470,
      aggregatedNutrimentsPer100: MealNutrimentsEntity.empty(),
      createdAt: DateTime.utc(2026, 9, 1),
      updatedAt: DateTime.utc(2026, 9, 1),
      servingsCount: 2,
    );
    double gap(MacroPoints a) =>
        (a.carbs - dinner.carbs).abs() +
        (a.protein - dinner.protein).abs() +
        (a.fat - dinner.fat).abs();

    tester.view.physicalSize = const Size(1080, 4000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      ChangeNotifierProvider<EnergyUnitProvider>(
        create: (_) => EnergyUnitProvider(),
        child: MaterialApp(
          localizationsDelegates: const [S.delegate],
          supportedLocales: S.supportedLocales,
          onGenerateRoute: (_) => MaterialPageRoute(
            settings: RouteSettings(
              arguments: RecipeBuilderArguments(existing: recipe),
            ),
            builder: (_) => const RecipeBuilderScreen(),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final fit = find.bySemanticsIdentifier('recipe-builder-fit');
    await tester.ensureVisible(fit);
    await tester.tap(fit);
    await tester.pumpAndSettle();
    await tester.tap(find.bySemanticsIdentifier('fit-slot-dinner'));
    await tester.pumpAndSettle();
    expect(find.text('Amounts fitted to Dinner'), findsOneWidget);

    await tester.tap(find.bySemanticsIdentifier('recipe-builder-save'));
    await tester.pumpAndSettle();
    final saved = repo.saved.single;
    expect(gap(serving(saved)), lessThan(gap(serving(recipe)) * 0.15));
    expect(saved.ingredients[1].amount, greaterThan(150)); // more chicken
    expect(saved.ingredients[2].amount, lessThan(20)); // less oil
    expect(saved.servingsCount, 2);
  });
}
