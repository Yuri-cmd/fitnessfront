import 'package:intl/intl.dart';

double _num(dynamic value) => double.tryParse(value?.toString() ?? '') ?? 0;

List<Map<String, dynamic>> _maps(dynamic value) =>
    (value as List<dynamic>? ?? []).cast<Map<String, dynamic>>();

List<String> _strings(dynamic value) =>
    (value as List<dynamic>? ?? []).map((e) => e.toString()).toList();

class Macros {
  final int calories;
  final double protein;
  final double carbs;
  final double fat;

  const Macros({this.calories = 0, this.protein = 0, this.carbs = 0, this.fat = 0});

  factory Macros.fromJson(Map<String, dynamic> json) => Macros(
        calories: _num(json['calories']).round(),
        protein: _num(json['protein_g']),
        carbs: _num(json['carbs_g']),
        fat: _num(json['fat_g']),
      );
}

class MealItem {
  final String name;
  final String portion;
  final int calories;

  MealItem.fromJson(Map<String, dynamic> json)
      : name = json['name']?.toString() ?? '',
        portion = json['portion']?.toString() ?? '',
        calories = _num(json['calories']).round();
}

class Meal {
  final int id;
  final String type;
  final String name;
  final Macros macros;
  final List<MealItem> items;
  final int score;
  final String verdict; // good, regular, improve
  final String feedback;
  final bool hasPhoto;

  Meal.fromJson(Map<String, dynamic> json)
      : id = _num(json['id']).round(),
        type = json['meal_type']?.toString() ?? 'snack',
        name = json['name']?.toString() ?? 'Comida',
        macros = Macros.fromJson(json),
        items = _maps(json['items']).map(MealItem.fromJson).toList(),
        score = _num(json['score']).round(),
        verdict = json['verdict']?.toString() ?? 'regular',
        feedback = json['feedback']?.toString() ?? '',
        hasPhoto = json['has_photo'] == true;
}

class DayCalories {
  final DateTime date;
  final int calories;

  DayCalories.fromJson(Map<String, dynamic> json)
      : date = DateTime.parse(json['date'] as String),
        calories = _num(json['calories']).round();
}

class NutritionDay {
  final Macros? targets;
  final Macros totals;
  final List<Meal> meals;
  final List<DayCalories> week;

  NutritionDay.fromJson(Map<String, dynamic> json)
      : targets = json['targets'] == null
            ? null
            : Macros.fromJson(json['targets'] as Map<String, dynamic>),
        totals = Macros.fromJson(json['totals'] as Map<String, dynamic>),
        meals = _maps(json['meals']).map(Meal.fromJson).toList(),
        week = _maps(json['week']).map(DayCalories.fromJson).toList();
}

class RecipeIngredient {
  final String name;

  /// Para una persona; 0 si es al gusto.
  final double quantity;
  final String unit;

  const RecipeIngredient(this.name, this.quantity, this.unit);

  factory RecipeIngredient.fromJson(Map<String, dynamic> json) {
    final name = json['name']?.toString().trim() ?? '';
    return RecipeIngredient(
      name.isEmpty ? name : name[0].toUpperCase() + name.substring(1),
      _num(json['quantity']),
      json['unit']?.toString() ?? '',
    );
  }

  /// Lo que hace falta para [people] personas, como se mide al cocinar: «450 g», «1½ tazas».
  String amountFor(int people) {
    final total = quantity * people;
    if (total <= 0 || unit == 'al gusto') return 'Al gusto';

    if (unit == 'g' || unit == 'ml') {
      final rounded = total < 20 ? total.ceil() : (total / 5).round() * 5;
      return rounded < 1000
          ? '$rounded\u00A0$unit'
          : '${NumberFormat('0.##', 'es_ES').format(rounded / 1000)}\u00A0${unit == 'g' ? 'kg' : 'L'}';
    }

    // Menos de ¼ de taza se mide mejor en cucharadas (caben 16).
    if (unit == 'taza' && total < 0.22) {
      return RecipeIngredient(name, total * 16, 'cucharada').amountFor(1);
    }

    const fractions = [
      (0.0, ''), (0.25, '¼'), (1 / 3, '⅓'), (0.5, '½'), (2 / 3, '⅔'), (0.75, '¾'), (1.0, ''), //
    ];
    final rest = total - total.floor();
    var (nearest, fraction) =
        fractions.reduce((a, b) => (a.$1 - rest).abs() <= (b.$1 - rest).abs() ? a : b);
    final whole = total.floor() + (nearest == 1 ? 1 : 0);
    if (whole == 0 && fraction.isEmpty) fraction = '¼';
    final plural = whole > 1 || (whole == 1 && fraction.isNotEmpty);
    final units = !plural ? unit : (unit == 'unidad' ? 'unidades' : '${unit}s');
    return '${whole == 0 ? '' : whole}$fraction $units';
  }
}

/// Cómo preparar un plato de la dieta.
class Recipe {
  final int minutes;
  final String difficulty;
  final List<RecipeIngredient> ingredients;
  final List<String> steps;

  /// Qué cambia al cocinar para varias personas; vacío si no cambia nada.
  final String batchTip;
  final List<String> tips;

  Recipe.fromJson(Map<String, dynamic> json)
      : minutes = _num(json['minutes']).round(),
        difficulty = json['difficulty']?.toString() ?? '',
        ingredients = _maps(json['ingredients']).map(RecipeIngredient.fromJson).toList(),
        steps = _strings(json['steps']),
        batchTip = json['batch_tip']?.toString() ?? '',
        tips = _strings(json['tips']);
}

class PlanMeal {
  final String meal;
  final String title;
  final String detail;
  final int calories;
  final int protein;

  /// Se escribe la primera vez que se pide.
  Recipe? recipe;

  PlanMeal.fromJson(Map<String, dynamic> json)
      : meal = json['meal']?.toString() ?? '',
        title = json['title']?.toString() ?? '',
        detail = json['detail']?.toString() ?? '',
        calories = _num(json['calories']).round(),
        protein = _num(json['protein_g']).round(),
        recipe = json['recipe'] is Map<String, dynamic>
            ? Recipe.fromJson(json['recipe'] as Map<String, dynamic>)
            : null;
}

class PlanDay {
  final String day;
  final List<PlanMeal> meals;

  PlanDay.fromJson(Map<String, dynamic> json)
      : day = json['day']?.toString() ?? '',
        meals = _maps(json['meals']).map(PlanMeal.fromJson).toList();
}

class DietPlan {
  final int id;
  final String goal;
  final Macros targets;
  final Map<String, dynamic> preferences;
  final String summary;
  final List<PlanDay> days;
  final List<String> tips;

  /// Calorías de la fórmula al crear el plan (antes de los ajustes).
  final int? baseCalories;

  /// Último ajuste automático; el menú se generó antes de esa fecha.
  final DateTime? adjustedAt;

  DietPlan._(this.id, this.goal, this.targets, this.preferences, Map<String, dynamic> plan,
      {this.baseCalories, this.adjustedAt})
      : summary = plan['summary']?.toString() ?? '',
        days = _maps(plan['days']).map(PlanDay.fromJson).toList(),
        tips = _strings(plan['tips']);

  factory DietPlan.fromJson(Map<String, dynamic> json) => DietPlan._(
        _num(json['id']).round(),
        json['goal']?.toString() ?? 'maintain',
        Macros.fromJson(json),
        // Laravel serializa un arreglo vacío como lista y no como objeto.
        json['preferences'] is Map<String, dynamic>
            ? json['preferences'] as Map<String, dynamic>
            : const {},
        json['plan'] as Map<String, dynamic>,
        baseCalories: (json['base_calories'] as num?)?.toInt(),
        adjustedAt: json['adjusted_at'] != null
            ? DateTime.tryParse(json['adjusted_at'].toString())?.toLocal()
            : null,
      );
}

/// Revisión quincenal de calorías según el ritmo real del peso.
class CalorieAdjustment {
  /// waiting, on_track, adjust, adherence o limit.
  final String status;
  final String title;
  final String message;
  final int calories;
  final int delta;
  final Macros? newTargets;
  final double? weeklyRate;
  final double? weeklyPercent;
  final int? avgIntake;
  final DateTime? nextCheckAt;

  CalorieAdjustment.fromJson(Map<String, dynamic> json)
      : status = json['status']?.toString() ?? 'waiting',
        title = json['title']?.toString() ?? '',
        message = json['message']?.toString() ?? '',
        calories = (json['calories'] as num?)?.toInt() ?? 0,
        delta = (json['delta'] as num?)?.toInt() ?? 0,
        newTargets = json['new_targets'] is Map<String, dynamic>
            ? Macros.fromJson(json['new_targets'] as Map<String, dynamic>)
            : null,
        weeklyRate = (json['weekly_rate'] as num?)?.toDouble(),
        weeklyPercent = (json['weekly_percent'] as num?)?.toDouble(),
        avgIntake = (json['avg_intake'] as num?)?.toInt(),
        nextCheckAt = json['next_check_at'] != null
            ? DateTime.tryParse(json['next_check_at'].toString())
            : null;

  /// Hay algo que la persona debería ver o decidir.
  bool get needsAttention => status == 'adjust' || status == 'adherence' || status == 'limit';

  /// Identifica esta propuesta para recordar si se descartó.
  String get signature => '$status:$calories:${nextCheckAt?.toIso8601String()}';
}

class CoachAnswer {
  final String answer;
  final List<String> tips;

  CoachAnswer.fromJson(Map<String, dynamic> json)
      : answer = json['answer']?.toString() ?? '',
        tips = _strings(json['tips']);
}

/// Comida favorita o frecuente que se registra con un toque.
class QuickMeal {
  final int id;
  final bool isFavorite;
  final String name;
  final int calories;
  final double protein;

  /// Veces registrada en los últimos 60 días (solo frecuentes).
  final int times;

  const QuickMeal({
    required this.id,
    required this.isFavorite,
    required this.name,
    required this.calories,
    required this.protein,
    this.times = 0,
  });

  factory QuickMeal.fromJson(Map<String, dynamic> json, {required bool favorite}) => QuickMeal(
        id: (json['id'] as num).toInt(),
        isFavorite: favorite,
        name: json['name'] as String,
        calories: (json['calories'] as num).toInt(),
        protein: (json['protein_g'] as num).toDouble(),
        times: (json['times'] as num?)?.toInt() ?? 0,
      );
}
