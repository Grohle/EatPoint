import 'dart:math' as math;

import 'package:opennutritracker/core/utils/calc/points_calc.dart';

/// EatPoint: new amounts for a recipe's ingredients so that one serving
/// comes as close as it can to a meal's carb, protein and fat points,
/// while staying near the recipe as written.
///
/// Each ingredient's amount is scaled by its own factor, kept within
/// [minScale] and [maxScale] of the original, so the dish stays the same
/// dish: more chicken and less rice, not a different recipe. Ingredients
/// that bring almost no points (herbs, a squeeze of lemon) keep their
/// amount.
class RecipeMacroFit {
  RecipeMacroFit._();

  static const minScale = 0.35;
  static const maxScale = 2.5;

  /// [grams] for the whole recipe and [per100] points per 100 g of each
  /// ingredient, in the same order; [servings] the recipe makes; [target]
  /// the points one serving should bring. Returns the new grams.
  static List<double> fit({
    required List<double> grams,
    required List<MacroPoints> per100,
    required int servings,
    required MacroPoints target,
    int iterations = 3000,
  }) {
    final n = grams.length;
    if (n == 0 || n != per100.length) return List.of(grams);
    final perServing = servings <= 0 ? 1 : servings;
    final t = [target.carbs, target.protein, target.fat];
    final total = t.fold(0.0, (a, b) => a + math.max(0, b));
    if (total <= 0) return List.of(grams);
    // Points each ingredient brings to one serving as written.
    final a = [
      for (var i = 0; i < n; i++)
        [
          per100[i].carbs * grams[i] / 100 / perServing,
          per100[i].protein * grams[i] / 100 / perServing,
          per100[i].fat * grams[i] / 100 / perServing,
        ],
    ];
    final points = [for (final row in a) row.fold(0.0, (x, y) => x + y)];
    final dishTotal = points.fold(0.0, (x, y) => x + y);
    if (dishTotal <= 0) return List.of(grams);
    // Herbs, spices, a splash of something: left as they are.
    final free = [for (final p in points) p >= dishTotal * 0.02];
    // Start from the dish scaled as a whole to the target's size.
    final whole = (total / dishTotal).clamp(minScale, maxScale);
    final s = [for (var i = 0; i < n; i++) free[i] ? whole : 1.0];

    // Gradient descent on the squared gap to each macro (relative to the
    // target's size), with a light pull towards the whole-dish scale so
    // the proportions only move as much as the macros need.
    const lambda = 0.002;
    var lipschitz = 0.0;
    for (final row in a) {
      lipschitz += row.fold<double>(0, (x, v) => x + v * v);
    }
    lipschitz = 2 * lipschitz / (total * total) + 2 * lambda;
    final step = 1 / lipschitz;
    for (var it = 0; it < iterations; it++) {
      final residual = List<double>.filled(3, 0);
      for (var m = 0; m < 3; m++) {
        var sum = 0.0;
        for (var i = 0; i < n; i++) {
          sum += a[i][m] * s[i];
        }
        residual[m] = (sum - t[m]) / total;
      }
      for (var i = 0; i < n; i++) {
        if (!free[i]) continue;
        var grad = 0.0;
        for (var m = 0; m < 3; m++) {
          grad += 2 * a[i][m] * residual[m] / total;
        }
        grad += 2 * lambda * (s[i] - whole);
        s[i] = (s[i] - step * grad).clamp(minScale, maxScale);
      }
    }
    return [
      for (var i = 0; i < n; i++)
        free[i] ? PointsCalc.roundPracticalGrams(grams[i] * s[i]) : grams[i],
    ];
  }

  /// The points one serving of [grams] brings.
  static MacroPoints perServing(
    List<double> grams,
    List<MacroPoints> per100,
    int servings,
  ) {
    final n = servings <= 0 ? 1 : servings;
    var c = 0.0, p = 0.0, f = 0.0;
    for (var i = 0; i < grams.length && i < per100.length; i++) {
      c += per100[i].carbs * grams[i] / 100 / n;
      p += per100[i].protein * grams[i] / 100 / n;
      f += per100[i].fat * grams[i] / 100 / n;
    }
    return MacroPoints(carbs: c, protein: p, fat: f);
  }
}
