"""EatPoint's recipes, for the food database.

recipes.json holds the recipes (names, servings, times, ingredients by
key, steps in Spanish and English); recipe_ingredients.json says which
food of the database each ingredient key is weighed as. This module
checks both against the database's foods and writes the rows the app
reads from the database's "recipes" list:

    {"i": "r:<id>", "es", "en", "sv": servings, "pt": prep minutes,
     "ct": cooking minutes, "rt": resting minutes (optional),
     "m": meals, "w": total grams,
     "k", "c", "p", "f", "fi": energy and macros per 100 g of the dish,
     "a": allergens and traits, "lb": ["vegan"] / ["vegetarian"],
     "ing": [{"f": food id or null, "g": grams, "es", "en"}],
     "st": {"es": [...], "en": [...]}}

An ingredient whose food is null (salt, spices) is "to taste": listed,
not weighed.

    python3 tool/food_db/recipes.py      # checks and prints a summary
"""
import gzip
import json
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))

MEALS = {"breakfast", "lunch", "dinner", "snack", "dessert"}
NOT_VEGETARIAN = {"meat", "pork", "beef", "fish", "crustacean", "mollusc",
                  "gelatin"}
NOT_VEGAN = NOT_VEGETARIAN | {"egg", "milk", "lactose", "lowLactose", "honey"}


def _load(name):
    return json.load(open(os.path.join(HERE, name), encoding="utf-8"))


def build(foods):
    """The recipe rows, checked against [foods] (the database's rows)."""
    by_id = {f["i"]: f for f in foods}
    ingredients = {k: v for k, v in _load("recipe_ingredients.json").items()
                   if not k.startswith("_")}
    for key, item in ingredients.items():
        food = item.get("food")
        if food is not None and food not in by_id:
            raise SystemExit(f"ingredient {key}: food {food} is not in the database")
    rows = []
    seen = set()
    for recipe in _load("recipes.json"):
        rid = recipe["id"]
        if rid in seen:
            raise SystemExit(f"recipe {rid} appears twice")
        seen.add(rid)
        meals = recipe.get("meal") or []
        if not meals or set(meals) - MEALS:
            raise SystemExit(f"recipe {rid}: meals must be some of {sorted(MEALS)}")
        steps = recipe["steps"]
        if not steps.get("es") or len(steps["es"]) != len(steps.get("en") or []):
            raise SystemExit(f"recipe {rid}: steps need the same count in es and en")
        totals = {"k": 0.0, "c": 0.0, "p": 0.0, "f": 0.0, "fi": 0.0}
        weight = 0.0
        traits = set()
        lines = []
        for key, grams in recipe["ingredients"]:
            item = ingredients.get(key)
            if item is None:
                raise SystemExit(f"recipe {rid}: unknown ingredient {key}")
            food_id = item.get("food")
            traits.update(item.get("a") or [])
            if food_id is None:
                if grams:
                    raise SystemExit(f"recipe {rid}: {key} is to taste, give it 0 g")
                lines.append({"f": None, "g": 0, "es": item["es"], "en": item["en"]})
                continue
            if grams <= 0:
                raise SystemExit(f"recipe {rid}: {key} needs its grams")
            food = by_id[food_id]
            traits.update(food.get("a") or [])
            weight += grams
            for field in totals:
                totals[field] += (food.get(field) or 0) * grams / 100
            lines.append({"f": food_id, "g": grams, "es": item["es"], "en": item["en"]})
        if weight <= 0:
            raise SystemExit(f"recipe {rid}: nothing weighed")
        labels = []
        if not traits & NOT_VEGAN:
            labels.append("vegan")
        elif not traits & NOT_VEGETARIAN:
            labels.append("vegetarian")
        row = {
            "i": f"r:{rid}",
            "es": recipe["es"],
            "en": recipe["en"],
            "sv": recipe["servings"],
            "pt": recipe["prep"],
            "ct": recipe["cook"],
            "m": meals,
            "w": round(weight),
            **{k: round(v * 100 / weight, 1) for k, v in totals.items()},
            "a": sorted(traits),
            "lb": labels,
            "ing": lines,
            "st": {"es": steps["es"], "en": steps["en"]},
        }
        if recipe.get("rest"):
            row["rt"] = recipe["rest"]
        rows.append(row)
    return rows


def main():
    manifest = json.load(open(os.path.join(HERE, "..", "..", "data", "food_db",
                                           "manifest.json"), encoding="utf-8"))
    path = os.path.join(HERE, "..", "..", "data", "food_db", manifest["file"])
    foods = json.loads(gzip.decompress(open(path, "rb").read()))["foods"]
    rows = build(foods)
    for r in rows:
        per_serving = r["k"] * r["w"] / 100 / r["sv"]
        print(f'{r["i"]:42} {r["pt"] + r["ct"]:3} min  {per_serving:5.0f} kcal/serving  '
              f'{",".join(r["lb"]) or "-":10} {",".join(r["m"])}')
    print(f"{len(rows)} recipes")


if __name__ == "__main__":
    sys.exit(main())
