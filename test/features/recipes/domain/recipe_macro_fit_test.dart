import 'package:flutter_test/flutter_test.dart';
import 'package:opennutritracker/core/utils/calc/points_calc.dart';
import 'package:opennutritracker/features/recipes/domain/recipe_macro_fit.dart';

double _gap(MacroPoints a, MacroPoints b) =>
    (a.carbs - b.carbs).abs() +
    (a.protein - b.protein).abs() +
    (a.fat - b.fat).abs();

void main() {
  // Rice, chicken, olive oil and parsley, for 2.
  const per100 = [
    MacroPoints(carbs: 3.1, protein: 0.3, fat: 0.03), // rice, cooked
    MacroPoints(carbs: 0, protein: 0.9, fat: 0.3), // chicken breast
    MacroPoints(carbs: 0, protein: 0, fat: 9), // olive oil
    MacroPoints(carbs: 0.06, protein: 0.03, fat: 0.01), // parsley
  ];
  const grams = [300.0, 200.0, 20.0, 5.0];

  test('a serving comes much closer to the meal, within bounds', () {
    const target = MacroPoints(carbs: 3, protein: 2.5, fat: 1.5);
    final before = RecipeMacroFit.perServing(grams, per100, 2);
    final fitted = RecipeMacroFit.fit(
      grams: grams,
      per100: per100,
      servings: 2,
      target: target,
    );
    final after = RecipeMacroFit.perServing(fitted, per100, 2);
    expect(_gap(after, target), lessThan(_gap(before, target) * 0.3));
    expect(after.total, closeTo(target.total, target.total * 0.1));
    // More chicken, less rice: the same dish, reshaped.
    expect(fitted[1], greaterThan(grams[1]));
    expect(fitted[0] / fitted[1], lessThan(grams[0] / grams[1]));
    for (var i = 0; i < grams.length; i++) {
      expect(
        fitted[i],
        lessThanOrEqualTo(grams[i] * RecipeMacroFit.maxScale + 5),
      );
      expect(
        fitted[i],
        greaterThanOrEqualTo(grams[i] * RecipeMacroFit.minScale - 5),
      );
    }
    // Parsley brings almost nothing: it stays as written.
    expect(fitted[3], 5);
  });

  test('a smaller meal shrinks the whole dish', () {
    const target = MacroPoints(carbs: 1.5, protein: 0.8, fat: 0.5);
    final fitted = RecipeMacroFit.fit(
      grams: grams,
      per100: per100,
      servings: 2,
      target: target,
    );
    final after = RecipeMacroFit.perServing(fitted, per100, 2);
    expect(after.total, closeTo(target.total, target.total * 0.15));
    expect(fitted[0], lessThan(grams[0]));
    expect(fitted[1], lessThan(grams[1]));
  });

  test('nothing to fit leaves the amounts as they are', () {
    expect(
      RecipeMacroFit.fit(
        grams: grams,
        per100: per100,
        servings: 2,
        target: MacroPoints.zero,
      ),
      grams,
    );
    expect(
      RecipeMacroFit.fit(
        grams: const [],
        per100: const [],
        servings: 2,
        target: const MacroPoints(carbs: 1, protein: 1, fat: 1),
      ),
      isEmpty,
    );
  });
}
